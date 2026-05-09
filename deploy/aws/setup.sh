#!/usr/bin/env bash
# ============================================================
#   EventNest — AWS Deployment Bootstrap
#
#   Stands up the entire stack:
#     - 3 security groups (default VPC)
#     - RDS PostgreSQL 15 (db.t3.micro, free-tier)
#     - SSM SecureString parameters
#     - ECR repo + first Docker image push
#     - IAM role + instance profile for EC2
#     - Launch template
#     - ALB + target group + listener
#     - Auto Scaling Group (min 2, max 4, t3.micro, free-tier)
#     - S3 bucket for frontend
#
#   Idempotent: re-running picks up existing resources.
#   State file: deploy/aws/.deployment-state (gitignored, do NOT commit)
#
#   Usage: ./deploy/aws/setup.sh
# ============================================================

set -euo pipefail

# ─── Config ──────────────────────────────────────────────
PROJECT="${PROJECT:-eventnest}"
export AWS_REGION="${AWS_REGION:-us-west-2}"
# Credentials: use the active CLI chain (env vars, instance role) or AWS_PROFILE if you set it.
# Example: export AWS_PROFILE=jaya && ./deploy/aws/setup.sh

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
STATE_FILE="$SCRIPT_DIR/.deployment-state"

# Color helpers
G='\033[0;32m'; Y='\033[1;33m'; R='\033[0;31m'; C='\033[0;36m'; N='\033[0m'
# All UI messages must go to stderr so "$(capture)" only gets command data — never ANSI/color (0x1B),
# which AWS APIs reject as "control characters" (this broke RDS VpcSecurityGroupIds).
banner() { echo -e "\n${C}━━━ $1 ━━━${N}" >&2; }
ok()     { echo -e "  ${G}✓${N} $1" >&2; }
warn()   { echo -e "  ${Y}⚠${N} $1" >&2; }
fail()   { echo -e "  ${R}✗${N} $1" >&2; exit 1; }
save()   { echo "$1=\"$2\"" >> "$STATE_FILE"; }

# ─── Pre-flight ──────────────────────────────────────────
banner "Pre-flight"

command -v aws    >/dev/null || fail "aws CLI not installed"
command -v docker >/dev/null || fail "docker not installed"
docker info >/dev/null 2>&1 || fail "Docker daemon is not running. On macOS: open Docker Desktop and wait until it says Engine running, then retry."
command -v jq     >/dev/null || warn "jq not installed (recommended: brew install jq)"

aws sts get-caller-identity >/dev/null || fail "AWS credentials not configured. Run: aws configure"

ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
WHOAMI=$(aws sts get-caller-identity --query Arn --output text)
ok "AWS account: $ACCOUNT_ID"
ok "Identity:    $WHOAMI"
if [ -n "${AWS_PROFILE:-}" ]; then ok "Profile:     $AWS_PROFILE"; fi
ok "Region:      $AWS_REGION"
ok "Project:     $PROJECT"

# Preserve secrets from last run — we reset state below; without this, "RDS already exists"
# would always prompt for a password you can no longer see in AWS.
PRESERVE_DB_PASSWORD=""
if [ -f "$STATE_FILE" ]; then
  PRESERVE_DB_PASSWORD=$(grep '^DB_PASSWORD=' "$STATE_FILE" 2>/dev/null | cut -d'"' -f2) || true
  PRESERVE_DB_PASSWORD=$(printf '%s' "$PRESERVE_DB_PASSWORD" | tr -d '\r\n\t ')
fi

# Reset state file at the top of every run
> "$STATE_FILE"
save "PROJECT" "$PROJECT"
save "AWS_REGION" "$AWS_REGION"
save "ACCOUNT_ID" "$ACCOUNT_ID"
if [ -n "$PRESERVE_DB_PASSWORD" ]; then
  save "DB_PASSWORD" "$PRESERVE_DB_PASSWORD"
  ok "Restored DB_PASSWORD from previous .deployment-state"
fi

# ─── Phase 1: Networking ─────────────────────────────────
banner "Phase 1 — Security groups (VPC)"

# Default VPC (many accounts have none in a region — AWS stopped creating them by default)
VPC_ID=$(aws ec2 describe-vpcs \
  --filters Name=isDefault,Values=true \
  --query 'Vpcs[0].VpcId' --output text 2>/dev/null || true)
if [ "$VPC_ID" = "None" ] || [ -z "$VPC_ID" ]; then
  warn "No default VPC in $AWS_REGION — creating one (safe, one-time per account/region)..."
  NEW_VPC=$(aws ec2 create-default-vpc --query 'Vpc.VpcId' --output text 2>/dev/null || true)
  if [ -n "$NEW_VPC" ] && [ "$NEW_VPC" != "None" ]; then
    VPC_ID="$NEW_VPC"
    ok "Created default VPC: $VPC_ID"
  else
    VPC_ID=$(aws ec2 describe-vpcs --filters Name=isDefault,Values=true \
      --query 'Vpcs[0].VpcId' --output text 2>/dev/null || true)
  fi
fi
# Still nothing? use any VPC in the region (must have subnets in 2+ AZs for the ALB)
if [ "$VPC_ID" = "None" ] || [ -z "$VPC_ID" ]; then
  VPC_ID=$(aws ec2 describe-vpcs --query 'Vpcs[0].VpcId' --output text 2>/dev/null || true)
fi
if [ "$VPC_ID" = "None" ] || [ -z "$VPC_ID" ]; then
  fail "No VPC in $AWS_REGION. In console: VPC → Create default VPC, then re-run this script."
fi
ok "Using VPC: $VPC_ID"
save "VPC_ID" "$VPC_ID"

ensure_sg() {
  local name="$1" desc="$2"
  local id
  id=$(aws ec2 describe-security-groups \
    --filters "Name=group-name,Values=$name" "Name=vpc-id,Values=$VPC_ID" \
    --query 'SecurityGroups[0].GroupId' --output text 2>/dev/null || echo "None")
  if [ "$id" = "None" ] || [ -z "$id" ]; then
    id=$(aws ec2 create-security-group \
      --group-name "$name" --description "$desc" --vpc-id "$VPC_ID" \
      --query GroupId --output text)
    ok "Created $name → $id"
  else
    ok "Reusing $name → $id"
  fi
  echo "$id"
}

ALB_SG=$(ensure_sg "$PROJECT-alb-sg" "EventNest ALB")
EC2_SG=$(ensure_sg "$PROJECT-ec2-sg" "EventNest backend")
RDS_SG=$(ensure_sg "$PROJECT-rds-sg" "EventNest database")
# Belt-and-suspenders: strip whitespace (CLI output); ensure_sg output must be only sg-*
ALB_SG=$(printf '%s' "$ALB_SG" | tr -d '\r\n\t ')
EC2_SG=$(printf '%s' "$EC2_SG" | tr -d '\r\n\t ')
RDS_SG=$(printf '%s' "$RDS_SG" | tr -d '\r\n\t ')
save "ALB_SG" "$ALB_SG"; save "EC2_SG" "$EC2_SG"; save "RDS_SG" "$RDS_SG"

# Helper: add SG rule, ignore "rule already exists"
allow() {
  aws ec2 authorize-security-group-ingress "$@" 2>&1 | grep -v "InvalidPermission.Duplicate" >&2 || true
}

# ALB: 80 from world
allow --group-id "$ALB_SG" --protocol tcp --port 80 --cidr 0.0.0.0/0 >/dev/null 2>&1 || true
# EC2: 5000 from ALB only
allow --group-id "$EC2_SG" --protocol tcp --port 5000 --source-group "$ALB_SG" >/dev/null 2>&1 || true
# RDS: 5432 from EC2 only
allow --group-id "$RDS_SG" --protocol tcp --port 5432 --source-group "$EC2_SG" >/dev/null 2>&1 || true
ok "Ingress rules ensured"

# ─── Phase 2: RDS ────────────────────────────────────────
banner "Phase 2 — RDS PostgreSQL 15 (db.t3.micro, free-tier)"

DB_ID="$PROJECT-db"
DB_STATUS=$(aws rds describe-db-instances --db-instance-identifier "$DB_ID" \
  --query 'DBInstances[0].DBInstanceStatus' --output text 2>/dev/null || echo "MISSING")

if [ "$DB_STATUS" = "MISSING" ]; then
  # New default VPCs often lack a usable account "default" DB subnet group. Create one for THIS vpc.
  DB_SUBNET_NAME="${PROJECT}-db-subnets"
  if ! aws rds describe-db-subnet-groups --db-subnet-group-name "$DB_SUBNET_NAME" >/dev/null 2>&1; then
    set -- $(aws ec2 describe-subnets --filters "Name=vpc-id,Values=$VPC_ID" \
      --query 'Subnets[*].[SubnetId,AvailabilityZone]' --output text \
      | awk '!az[$2]++ {print $1}' | head -2 | xargs)
    [ $# -eq 2 ] || fail "Need at least 2 subnets in 2 AZs in VPC $VPC_ID for RDS"
    aws rds create-db-subnet-group \
      --db-subnet-group-name "$DB_SUBNET_NAME" \
      --db-subnet-group-description "EventNest postgres" \
      --subnet-ids "$1" "$2" >/dev/null
    ok "Created RDS subnet group: $DB_SUBNET_NAME"
  else
    ok "Reusing RDS subnet group: $DB_SUBNET_NAME"
  fi

  # RDS MasterUserPassword: 8–128 hex chars (safe for URLs). Sent in --cli-input-json from Python (no CLI file:// quirks).
  if command -v python3 >/dev/null 2>&1; then
    DB_PASSWORD=$(python3 -c "import secrets; print(secrets.token_hex(16), end='')")
  else
    DB_PASSWORD=$(openssl rand -hex 16)
  fi
  DB_PASSWORD=$(printf '%s' "$DB_PASSWORD" | tr -d '\r\n\t' | tr -cd '0-9a-fA-F' | cut -c1-32)
  if [ "${#DB_PASSWORD}" -lt 32 ]; then
    fail "Could not generate a 32-char hex RDS password (check python3/openssl)"
  fi
  save "DB_PASSWORD" "$DB_PASSWORD"
  warn "DB password generated — saved to state file"

  PWFILE=$(mktemp "/tmp/${PROJECT}-rds-pw.XXXXXX") || fail "mktemp failed"
  chmod 600 "$PWFILE"
  printf '%s' "$DB_PASSWORD" > "$PWFILE"

  # Latest PostgreSQL 15.x offered in this region (plain text filter — works on all AWS CLI versions)
  ENGINE_VER=$(aws rds describe-db-engine-versions --engine postgres \
    --query 'DBEngineVersions[].EngineVersion' --output text 2>/dev/null \
    | tr '\t' '\n' | grep -E '^15\.' | sort -V | tail -1)
  ENGINE_VER=$(printf '%s' "$ENGINE_VER" | tr -d '\r\n\t ')
  [ -n "$ENGINE_VER" ] || ENGINE_VER="15"

  # Build request as JSON (avoids CLI "control characters" bugs with file:// on some Mac/AWS CLI combos).
  # Master user cannot be a PostgreSQL reserved name in some RDS builds — avoid "postgres".
  MASTER_USER="evtadmin"
  RDS_JSON=$(mktemp "/tmp/${PROJECT}-rds-cli.XXXXXX") || fail "mktemp failed"
  python3 - "$RDS_JSON" "$DB_ID" "db.t3.micro" "$ENGINE_VER" "$MASTER_USER" "$PWFILE" \
    "$DB_SUBNET_NAME" "$RDS_SG" <<'PY'
import json, re, sys

def clean(s):
    s = s.strip()
    # Drop C0/C1 controls and ASCII DEL (AWS flags these as "control characters")
    return "".join(c for c in s if 32 <= ord(c) < 127)

out, db_id, cls, eng, user, pw_path, subnet, sg = sys.argv[1:9]
db_id, cls, eng, user, subnet, sg = map(clean, (db_id, cls, eng, user, subnet, sg))
if not re.fullmatch(r"(?i)sg-[0-9a-f]{8,32}", sg):
    print("invalid security group id (sanitized):", repr(sg), file=sys.stderr)
    sys.exit(1)
pw = open(pw_path).read().strip()
if not pw.isalnum() or not (8 <= len(pw) <= 128):
    print("bad password shape", file=sys.stderr)
    sys.exit(1)
payload = {
    "DBInstanceIdentifier": db_id,
    "DBInstanceClass": cls,
    "Engine": "postgres",
    "EngineVersion": eng,
    "MasterUsername": user,
    "MasterUserPassword": pw,
    "AllocatedStorage": 20,
    "DBSubnetGroupName": subnet,
    "VpcSecurityGroupIds": [sg],
    "DBName": "eventnest",
    "BackupRetentionPeriod": 1,
    "MultiAZ": False,
    "PubliclyAccessible": True,
    "StorageEncrypted": False,
}
with open(out, "w") as f:
    json.dump(payload, f)
PY
  rm -f "$PWFILE"

  # mktemp replaces trailing X's (e.g. ...k8mN2q). Do not paste "XXXXXX" from docs into aws by hand.
  [ -s "$RDS_JSON" ] || fail "RDS JSON not written at $RDS_JSON (python step failed?)"
  aws rds create-db-instance --cli-input-json "file://${RDS_JSON}" >/dev/null
  rm -f "$RDS_JSON"
  ok "RDS create requested — waiting for 'available' (~6-10 min)"
  aws rds wait db-instance-available --db-instance-identifier "$DB_ID"
  ok "RDS available"
else
  ok "RDS already exists ($DB_STATUS)"
  if ! grep -q "^DB_PASSWORD=" "$STATE_FILE"; then
    DB_FROM_SSM=""
    if command -v python3 >/dev/null 2>&1; then
      DBURL=$(aws ssm get-parameter --name "/$PROJECT/DATABASE_URL" --with-decryption \
        --region "$AWS_REGION" --query Parameter.Value --output text 2>/dev/null) || DBURL=""
      if [ -n "$DBURL" ] && [ "$DBURL" != "None" ]; then
        DB_FROM_SSM=$(python3 -c "from urllib.parse import urlparse; import sys; p=urlparse(sys.argv[1]); print(p.password or '')" "$DBURL") || DB_FROM_SSM=""
        DB_FROM_SSM=$(printf '%s' "$DB_FROM_SSM" | tr -d '\r\n')
      fi
    fi
    if [ -n "$DB_FROM_SSM" ]; then
      DB_PASSWORD="$DB_FROM_SSM"
      save "DB_PASSWORD" "$DB_PASSWORD"
      ok "Loaded DB_PASSWORD from SSM /$PROJECT/DATABASE_URL"
    else
      warn "DB_PASSWORD not in state (or SSM) — paste the RDS master password for $(aws rds describe-db-instances --db-instance-identifier \"$DB_ID\" --query 'DBInstances[0].MasterUsername' --output text 2>/dev/null || echo evtadmin) (input hidden):"
      read -rs DB_PASSWORD
      save "DB_PASSWORD" "$DB_PASSWORD"
    fi
  else
    DB_PASSWORD=$(grep "^DB_PASSWORD=" "$STATE_FILE" | cut -d'"' -f2)
  fi
fi

DB_ENDPOINT=$(aws rds describe-db-instances --db-instance-identifier "$DB_ID" \
  --query 'DBInstances[0].Endpoint.Address' --output text)
DB_MASTER=$(aws rds describe-db-instances --db-instance-identifier "$DB_ID" \
  --query 'DBInstances[0].MasterUsername' --output text | tr -d '\r\n\t ')
DATABASE_URL="postgresql://${DB_MASTER}:$DB_PASSWORD@$DB_ENDPOINT:5432/eventnest"
save "DB_ENDPOINT" "$DB_ENDPOINT"
save "DATABASE_URL" "$DATABASE_URL"
ok "DB endpoint: $DB_ENDPOINT"

# ─── Phase 2b: Push schema + seed (laptop → RDS) ─────────
banner "Phase 2b — Push schema and seed mock data"

MY_IP=$(curl -s https://checkip.amazonaws.com)
warn "Temporarily allowing your IP ($MY_IP) into RDS SG for migration"
allow --group-id "$RDS_SG" --protocol tcp --port 5432 --cidr "${MY_IP}/32" >/dev/null 2>&1 || true

(
  cd "$REPO_ROOT/backend"
  DATABASE_URL="$DATABASE_URL" venv/bin/prisma db push --skip-generate
  USER_COUNT=$(DATABASE_URL="$DATABASE_URL" venv/bin/python -c "
import asyncio
from prisma import Prisma
async def c():
    db=Prisma(); await db.connect()
    n=await db.user.count(); await db.disconnect(); print(n)
asyncio.run(c())
" 2>/dev/null || echo "0")

  if [ "$USER_COUNT" = "0" ]; then
    DATABASE_URL="$DATABASE_URL" venv/bin/python seed.py
  else
    ok "DB already has $USER_COUNT users — skipping seed"
  fi
)

aws ec2 revoke-security-group-ingress \
  --group-id "$RDS_SG" --protocol tcp --port 5432 --cidr "${MY_IP}/32" \
  >/dev/null 2>&1 || true
ok "Revoked your IP from RDS SG (back to EC2-only)"

# ─── Phase 3: SSM ────────────────────────────────────────
banner "Phase 3 — Secrets in SSM Parameter Store"

JWT_SECRET=$(openssl rand -hex 32)
SECRET_KEY=$(openssl rand -hex 32)

put_param() {
  aws ssm put-parameter --name "$1" --type "$2" --value "$3" --overwrite >/dev/null
  ok "/$1"
}

put_param "/$PROJECT/DATABASE_URL"   "SecureString" "$DATABASE_URL"
put_param "/$PROJECT/JWT_SECRET_KEY" "SecureString" "$JWT_SECRET"
put_param "/$PROJECT/SECRET_KEY"     "SecureString" "$SECRET_KEY"
put_param "/$PROJECT/FRONTEND_URL"   "String"       "*"

# ─── Phase 4: ECR ────────────────────────────────────────
banner "Phase 4 — ECR repo + push first image"

ECR_REPO="$PROJECT-backend"
ECR_URL="$ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/$ECR_REPO"

aws ecr describe-repositories --repository-names "$ECR_REPO" >/dev/null 2>&1 \
  || aws ecr create-repository --repository-name "$ECR_REPO" --image-scanning-configuration scanOnPush=true >/dev/null
ok "ECR repo: $ECR_REPO"
save "ECR_URL" "$ECR_URL"

aws ecr get-login-password --region "$AWS_REGION" \
  | docker login --username AWS --password-stdin "$ECR_URL" >/dev/null
ok "Docker logged into ECR"

(
  cd "$REPO_ROOT/backend"
  docker build --platform linux/amd64 -t "$ECR_REPO":latest .
  docker tag "$ECR_REPO":latest "$ECR_URL":latest
  docker push "$ECR_URL":latest
)
ok "Image pushed: $ECR_URL:latest"

# ─── Phase 5a: IAM role for EC2 ──────────────────────────
banner "Phase 5a — IAM role + instance profile for EC2"

ROLE_NAME="$PROJECT-ec2-role"
PROFILE_NAME="$PROJECT-ec2-profile"

if ! aws iam get-role --role-name "$ROLE_NAME" >/dev/null 2>&1; then
  aws iam create-role --role-name "$ROLE_NAME" \
    --assume-role-policy-document '{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":"ec2.amazonaws.com"},"Action":"sts:AssumeRole"}]}' \
    >/dev/null
  ok "Created role $ROLE_NAME"
else
  ok "Reusing role $ROLE_NAME"
fi
aws iam attach-role-policy --role-name "$ROLE_NAME" \
  --policy-arn arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly 2>/dev/null || true
aws iam attach-role-policy --role-name "$ROLE_NAME" \
  --policy-arn arn:aws:iam::aws:policy/AmazonSSMReadOnlyAccess 2>/dev/null || true

if ! aws iam get-instance-profile --instance-profile-name "$PROFILE_NAME" >/dev/null 2>&1; then
  aws iam create-instance-profile --instance-profile-name "$PROFILE_NAME" >/dev/null
  aws iam add-role-to-instance-profile --instance-profile-name "$PROFILE_NAME" --role-name "$ROLE_NAME"
  ok "Created instance profile $PROFILE_NAME"
  sleep 10  # IAM eventual consistency
else
  ok "Reusing instance profile $PROFILE_NAME"
fi

# ─── Phase 5b: Launch template ───────────────────────────
banner "Phase 5b — Launch template"

LT_NAME="$PROJECT-lt"
AMI=$(aws ssm get-parameter \
  --name /aws/service/ami-amazon-linux-latest/al2023-ami-kernel-6.1-x86_64 \
  --query Parameter.Value --output text)
ok "Latest Amazon Linux 2023 AMI: $AMI"

# User-data: pull image, fetch SSM secrets, run container
USER_DATA=$(cat <<EOF | base64
#!/bin/bash
set -e
yum update -y
yum install -y docker
systemctl start docker
systemctl enable docker

REGION=$AWS_REGION
PROJECT=$PROJECT
ECR_URL=$ECR_URL

aws ecr get-login-password --region \$REGION | docker login --username AWS --password-stdin \$ECR_URL

DATABASE_URL=\$(aws ssm get-parameter --name /\$PROJECT/DATABASE_URL   --with-decryption --region \$REGION --query Parameter.Value --output text)
JWT_SECRET_KEY=\$(aws ssm get-parameter --name /\$PROJECT/JWT_SECRET_KEY --with-decryption --region \$REGION --query Parameter.Value --output text)
SECRET_KEY=\$(aws ssm get-parameter --name /\$PROJECT/SECRET_KEY        --with-decryption --region \$REGION --query Parameter.Value --output text)
FRONTEND_URL=\$(aws ssm get-parameter --name /\$PROJECT/FRONTEND_URL    --region \$REGION --query Parameter.Value --output text)

docker pull \$ECR_URL:latest
docker run -d --name backend --restart unless-stopped \\
  -p 5000:5000 \\
  -e FLASK_ENV=production \\
  -e DATABASE_URL="\$DATABASE_URL" \\
  -e JWT_SECRET_KEY="\$JWT_SECRET_KEY" \\
  -e SECRET_KEY="\$SECRET_KEY" \\
  -e FRONTEND_URL="\$FRONTEND_URL" \\
  \$ECR_URL:latest
EOF
)

LT_DATA=$(cat <<EOF
{
  "ImageId": "$AMI",
  "InstanceType": "t3.micro",
  "IamInstanceProfile": {"Name": "$PROFILE_NAME"},
  "SecurityGroupIds": ["$EC2_SG"],
  "UserData": "$USER_DATA",
  "TagSpecifications": [{"ResourceType":"instance","Tags":[{"Key":"Name","Value":"$PROJECT-backend"}]}]
}
EOF
)

if aws ec2 describe-launch-templates --launch-template-names "$LT_NAME" >/dev/null 2>&1; then
  aws ec2 create-launch-template-version --launch-template-name "$LT_NAME" \
    --launch-template-data "$LT_DATA" --version-description "auto" >/dev/null
  aws ec2 modify-launch-template --launch-template-name "$LT_NAME" --default-version '$Latest' >/dev/null
  ok "Launch template updated to new version"
else
  aws ec2 create-launch-template --launch-template-name "$LT_NAME" \
    --version-description v1 --launch-template-data "$LT_DATA" >/dev/null
  ok "Launch template created"
fi

# ─── Phase 5c: ALB + Target Group + Listener ─────────────
banner "Phase 5c — ALB + target group + listener"

# ALB needs ≥2 subnets in different AZs. Prefer default-VPC-style subnets, else pick one per AZ.
SUBNET_IDS=$(aws ec2 describe-subnets \
  --filters "Name=vpc-id,Values=$VPC_ID" "Name=default-for-az,Values=true" \
  --query 'Subnets[].SubnetId' --output text 2>/dev/null || true)
if [ -z "$(echo "$SUBNET_IDS" | tr -d '[:space:]')" ]; then
  warn "No default-for-AZ subnets — picking one subnet per AZ in this VPC"
  SUBNET_IDS=$(aws ec2 describe-subnets --filters "Name=vpc-id,Values=$VPC_ID" \
    --query 'Subnets[*].[SubnetId,AvailabilityZone]' --output text \
    | awk '!az[$2]++ {print $1}' | head -2 | xargs)
fi
SUBNET_IDS=$(echo "$SUBNET_IDS" | xargs)
SUBNETS_CSV=$(echo "$SUBNET_IDS" | tr ' ' ',')
if [ -z "$(echo "$SUBNET_IDS" | tr -d '[:space:]')" ]; then
  fail "No subnets in VPC $VPC_ID. Add subnets or use a different VPC (export VPC_ID=...)"
fi
ok "Subnets: $SUBNETS_CSV"

TG_ARN=$(aws elbv2 describe-target-groups --names "$PROJECT-tg" \
  --query 'TargetGroups[0].TargetGroupArn' --output text 2>/dev/null || echo "")
if [ -z "$TG_ARN" ] || [ "$TG_ARN" = "None" ]; then
  TG_ARN=$(aws elbv2 create-target-group \
    --name "$PROJECT-tg" --protocol HTTP --port 5000 --vpc-id "$VPC_ID" \
    --target-type instance --health-check-path /api/health \
    --health-check-interval-seconds 30 --healthy-threshold-count 2 \
    --query 'TargetGroups[0].TargetGroupArn' --output text)
  ok "Target group created"
else
  ok "Target group reused"
fi
save "TG_ARN" "$TG_ARN"

ALB_ARN=$(aws elbv2 describe-load-balancers --names "$PROJECT-alb" \
  --query 'LoadBalancers[0].LoadBalancerArn' --output text 2>/dev/null || echo "")
if [ -z "$ALB_ARN" ] || [ "$ALB_ARN" = "None" ]; then
  ALB_ARN=$(aws elbv2 create-load-balancer \
    --name "$PROJECT-alb" --subnets $SUBNET_IDS --security-groups "$ALB_SG" \
    --query 'LoadBalancers[0].LoadBalancerArn' --output text)
  ok "ALB created"
else
  ok "ALB reused"
fi
save "ALB_ARN" "$ALB_ARN"

ALB_DNS=$(aws elbv2 describe-load-balancers --load-balancer-arns "$ALB_ARN" \
  --query 'LoadBalancers[0].DNSName' --output text)
save "ALB_DNS" "$ALB_DNS"
ok "ALB DNS: $ALB_DNS"

# Listener (idempotent: skip if exists)
if ! aws elbv2 describe-listeners --load-balancer-arn "$ALB_ARN" \
  --query 'Listeners[?Port==`80`].ListenerArn' --output text | grep -q .; then
  aws elbv2 create-listener \
    --load-balancer-arn "$ALB_ARN" --protocol HTTP --port 80 \
    --default-actions Type=forward,TargetGroupArn="$TG_ARN" >/dev/null
  ok "Listener created on port 80"
else
  ok "Listener already exists"
fi

# Service-linked role for Auto Scaling can lag after the first ASG in an account — retry PutScalingPolicy.
ensure_cpu_scaling_policy() {
  local name="$1"
  local existing
  existing=$(aws autoscaling describe-policies --auto-scaling-group-name "$name" \
    --policy-names cpu-target --query 'ScalingPolicies[0].PolicyName' --output text 2>/dev/null || echo "")
  existing=$(printf '%s' "$existing" | tr -d '\r\n\t ')
  if [ -n "$existing" ] && [ "$existing" != "None" ]; then
    ok "Scaling policy cpu-target already on $name"
    return 0
  fi
  local attempt=1
  while [ "$attempt" -le 15 ]; do
    if aws autoscaling put-scaling-policy \
      --auto-scaling-group-name "$name" \
      --policy-name cpu-target --policy-type TargetTrackingScaling \
      --target-tracking-configuration '{"PredefinedMetricSpecification":{"PredefinedMetricType":"ASGAverageCPUUtilization"},"TargetValue":70.0}' \
      >/dev/null 2>&1; then
      ok "Scaling policy set (target 70% CPU)"
      return 0
    fi
    warn "Auto Scaling service-linked role not ready yet — retry $attempt/15 in 10s (common on new accounts)"
    sleep 10
    attempt=$((attempt + 1))
  done
  fail "put-scaling-policy failed after 15 tries. In IAM → Roles, confirm AWSServiceRoleForAutoScaling exists, then re-run this script."
}

# ─── Phase 5d: Auto Scaling Group ────────────────────────
banner "Phase 5d — Auto Scaling Group (min 2, max 4, t3.micro)"

ASG_NAME="$PROJECT-asg"
if ! aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names "$ASG_NAME" \
  --query 'AutoScalingGroups[0].AutoScalingGroupName' --output text 2>/dev/null | grep -q "$ASG_NAME"; then
  aws autoscaling create-auto-scaling-group \
    --auto-scaling-group-name "$ASG_NAME" \
    --launch-template "LaunchTemplateName=$LT_NAME,Version=\$Latest" \
    --min-size 2 --max-size 4 --desired-capacity 2 \
    --target-group-arns "$TG_ARN" \
    --vpc-zone-identifier "$SUBNETS_CSV" \
    --health-check-type ELB --health-check-grace-period 180 \
    --tags "Key=Name,Value=$PROJECT-backend,PropagateAtLaunch=true"
  ok "ASG created"
else
  ok "ASG already exists"
fi
ensure_cpu_scaling_policy "$ASG_NAME"
save "ASG_NAME" "$ASG_NAME"

# ─── Phase 6: S3 bucket for frontend ─────────────────────
banner "Phase 6 — S3 bucket for frontend"

S3_BUCKET="$PROJECT-web-$ACCOUNT_ID"
if ! aws s3api head-bucket --bucket "$S3_BUCKET" 2>/dev/null; then
  aws s3 mb "s3://$S3_BUCKET" --region "$AWS_REGION"
  # block all public access — CloudFront OAC will be the only reader
  aws s3api put-public-access-block --bucket "$S3_BUCKET" \
    --public-access-block-configuration '{"BlockPublicAcls":true,"IgnorePublicAcls":true,"BlockPublicPolicy":true,"RestrictPublicBuckets":true}'
  ok "Bucket created: $S3_BUCKET"
else
  ok "Bucket reused: $S3_BUCKET"
fi
save "S3_BUCKET" "$S3_BUCKET"

# Build + sync frontend
banner "Phase 6b — Build & sync frontend"
(
  cd "$REPO_ROOT/frontend"
  if [ ! -d node_modules ]; then npm ci; fi
  npm run build
  aws s3 sync dist/ "s3://$S3_BUCKET" --delete
)
ok "Frontend uploaded to s3://$S3_BUCKET"

# ─── Done ────────────────────────────────────────────────
banner "✅ Setup complete"
echo
echo "  Backend (ALB):  http://$ALB_DNS"
echo "  Health check:   http://$ALB_DNS/api/health"
echo
echo "  S3 frontend:    s3://$S3_BUCKET (private — front with CloudFront)"
echo "  ECR image:      $ECR_URL:latest"
echo "  RDS endpoint:   $DB_ENDPOINT"
echo
echo "  State saved to: $STATE_FILE"
echo
echo -e "${Y}Next steps:${N}"
echo "  1. Wait ~3 min for ASG instances to be healthy:"
echo "       curl http://$ALB_DNS/api/health"
echo "  2. Set up CloudFront (Option B) — see deploy/aws/DEPLOYMENT.md"
echo "  3. After CloudFront is up (copy Domain name from console):"
echo "       ./deploy/aws/set-cloudfront-url.sh 'https://dXXXXXXXX.cloudfront.net'"
echo "       # optional: CF_DISTRIBUTION_ID=E123... ./deploy/aws/set-cloudfront-url.sh 'https://...'"
echo "  4. Configure GitHub Actions secrets and push to main"
echo
