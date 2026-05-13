#!/usr/bin/env bash
# ============================================================
#   EventNest — AWS Teardown
#
#   Reverses everything setup.sh creates. Team plan: run on **May 14, 2026**
#   (or earlier if finished); avoids surprise charges after the free-tier window.
#
#   Usage: ./deploy/aws/teardown.sh [--yes]
# ============================================================

set -uo pipefail  # no -e: tolerate missing resources

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STATE_FILE="$SCRIPT_DIR/.deployment-state"

G='\033[0;32m'; Y='\033[1;33m'; R='\033[0;31m'; N='\033[0m'
banner() { echo -e "\n${Y}━━━ $1 ━━━${N}"; }
ok()     { echo -e "  ${G}✓${N} $1"; }
skip()   { echo -e "    skip — $1"; }

if [ ! -f "$STATE_FILE" ]; then
  echo -e "${R}No state file at $STATE_FILE — falling back to project defaults${N}"
  PROJECT="${PROJECT:-eventnest}"
  AWS_REGION="${AWS_REGION:-us-west-2}"
else
  # shellcheck disable=SC1090
  source "$STATE_FILE"
fi

export AWS_REGION="${AWS_REGION:-us-west-2}"
PROJECT="${PROJECT:-eventnest}"
if [ -z "${ACCOUNT_ID:-}" ]; then
  ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text 2>/dev/null || echo "")
fi

echo -e "Teardown context: ${Y}account=${ACCOUNT_ID:-?} region=$AWS_REGION project=$PROJECT${N}"
if [ -z "$ACCOUNT_ID" ]; then
  echo -e "${R}AWS credentials missing or invalid. Run: aws configure  (then retry)${N}"
  exit 1
fi

if [ "${1:-}" != "--yes" ]; then
  echo -e "${R}This will DELETE all EventNest AWS resources.${N}"
  echo -n "Type 'destroy' to continue: "
  read -r confirm
  [ "$confirm" = "destroy" ] || { echo "Aborted."; exit 0; }
fi

# ─── Delete ASG ──────────────────────────────────────────
banner "Auto Scaling Group"
ASG_NAME="${ASG_NAME:-$PROJECT-asg}"
if aws autoscaling describe-auto-scaling-groups --region "$AWS_REGION" --auto-scaling-group-names "$ASG_NAME" \
  --query 'AutoScalingGroups[0].AutoScalingGroupName' --output text 2>/dev/null | grep -q "$ASG_NAME"; then
  aws autoscaling update-auto-scaling-group --region "$AWS_REGION" --auto-scaling-group-name "$ASG_NAME" \
    --min-size 0 --max-size 0 --desired-capacity 0 >/dev/null
  ok "ASG drained"
  sleep 5
  aws autoscaling delete-auto-scaling-group --region "$AWS_REGION" --auto-scaling-group-name "$ASG_NAME" --force-delete >/dev/null
  ok "ASG deletion requested (instances will terminate)"
else
  skip "ASG missing"
fi

# ─── Delete launch template ──────────────────────────────
banner "Launch template"
aws ec2 delete-launch-template --region "$AWS_REGION" --launch-template-name "$PROJECT-lt" >/dev/null 2>&1 \
  && ok "Deleted $PROJECT-lt" || skip "missing"

# ─── Delete ALB, listeners, target group ─────────────────
banner "Load balancer"
ALB_ARN="${ALB_ARN:-$(aws elbv2 describe-load-balancers --region "$AWS_REGION" --names "$PROJECT-alb" \
  --query 'LoadBalancers[0].LoadBalancerArn' --output text 2>/dev/null || echo)}"
if [ -n "$ALB_ARN" ] && [ "$ALB_ARN" != "None" ]; then
  aws elbv2 delete-load-balancer --region "$AWS_REGION" --load-balancer-arn "$ALB_ARN" >/dev/null
  ok "ALB delete requested"
  sleep 15
fi

TG_ARN="${TG_ARN:-$(aws elbv2 describe-target-groups --region "$AWS_REGION" --names "$PROJECT-tg" \
  --query 'TargetGroups[0].TargetGroupArn' --output text 2>/dev/null || echo)}"
if [ -n "$TG_ARN" ] && [ "$TG_ARN" != "None" ]; then
  aws elbv2 delete-target-group --region "$AWS_REGION" --target-group-arn "$TG_ARN" >/dev/null 2>&1 \
    && ok "Target group deleted" || skip "in use; retry in a moment"
fi

# ─── Delete RDS ──────────────────────────────────────────
banner "RDS instance"
DB_ID="$PROJECT-db"
aws rds delete-db-instance --region "$AWS_REGION" --db-instance-identifier "$DB_ID" \
  --skip-final-snapshot --delete-automated-backups >/dev/null 2>&1 \
  && ok "RDS delete requested (~5-10 min)" || skip "missing"

# ─── Delete S3 bucket ────────────────────────────────────
banner "S3 bucket"
S3_BUCKET="${S3_BUCKET:-$PROJECT-web-$ACCOUNT_ID}"
if aws s3api head-bucket --region "$AWS_REGION" --bucket "$S3_BUCKET" 2>/dev/null; then
  aws s3 rm "s3://$S3_BUCKET" --recursive >/dev/null
  aws s3 rb "s3://$S3_BUCKET" --region "$AWS_REGION" >/dev/null
  ok "Bucket emptied + deleted"
else
  skip "bucket missing"
fi

# ─── Delete ECR ──────────────────────────────────────────
banner "ECR repository"
aws ecr delete-repository --region "$AWS_REGION" --repository-name "$PROJECT-backend" --force >/dev/null 2>&1 \
  && ok "ECR repo deleted" || skip "missing"

# ─── IAM role + instance profile ─────────────────────────
banner "IAM role + profile"
PROFILE="$PROJECT-ec2-profile"; ROLE="$PROJECT-ec2-role"
aws iam remove-role-from-instance-profile --instance-profile-name "$PROFILE" --role-name "$ROLE" 2>/dev/null && ok "Detached role from profile" || skip "already detached"
aws iam delete-instance-profile --instance-profile-name "$PROFILE" 2>/dev/null && ok "Profile deleted" || skip "missing"
aws iam detach-role-policy --role-name "$ROLE" --policy-arn arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly 2>/dev/null || true
aws iam detach-role-policy --role-name "$ROLE" --policy-arn arn:aws:iam::aws:policy/AmazonSSMReadOnlyAccess 2>/dev/null || true
aws iam delete-role --role-name "$ROLE" 2>/dev/null && ok "Role deleted" || skip "missing"

# ─── SSM parameters ──────────────────────────────────────
banner "SSM parameters"
for p in DATABASE_URL JWT_SECRET_KEY SECRET_KEY FRONTEND_URL; do
  aws ssm delete-parameter --region "$AWS_REGION" --name "/$PROJECT/$p" >/dev/null 2>&1 && ok "/$PROJECT/$p" || skip "/$PROJECT/$p"
done

# ─── Security groups (last; need ASG + RDS gone first) ───
banner "Security groups"
sleep 30  # give ASG/RDS time to fully release the SGs
for sg_var in EC2_SG ALB_SG RDS_SG; do
  sg="${!sg_var:-}"
  if [ -n "$sg" ]; then
    aws ec2 delete-security-group --region "$AWS_REGION" --group-id "$sg" 2>/dev/null && ok "$sg_var ($sg)" || skip "$sg_var still in use, retry later"
  fi
done

# ─── Done ────────────────────────────────────────────────
banner "Teardown complete"
echo
echo "Things to check manually:"
echo "  - CloudFront distribution (disable in console, then delete after ~15 min)"
echo "  - IAM users (eventnest-deployer, etc.) — delete in IAM console if no longer needed"
echo "  - Free Tier dashboard: https://console.aws.amazon.com/billing/home#/freetier"
echo
rm -f "$STATE_FILE"
