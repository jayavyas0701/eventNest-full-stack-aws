#!/usr/bin/env bash
# After CloudFront is deployed, point CORS + backend containers at the viewer URL.
#
# Usage:
#   ./deploy/aws/set-cloudfront-url.sh 'https://d1234abcd.cloudfront.net'
#   CLOUDFRONT_URL='https://...' ./deploy/aws/set-cloudfront-url.sh
#
# Then open the URL in a browser (API calls go to the same host via /api/*).

set -euo pipefail

PROJECT="${PROJECT:-eventnest}"
export AWS_REGION="${AWS_REGION:-us-west-2}"
ASG_NAME="${ASG_NAME:-${PROJECT}-asg}"

CF_RAW="${1:-${CLOUDFRONT_URL:-}}"
[ -n "$CF_RAW" ] || { echo "Usage: $0 'https://dxxxx.cloudfront.net'" >&2; exit 1; }

# Accept https://host or host — always store https://host (no trailing slash)
CF_RAW="${CF_RAW#https://}"
CF_RAW="${CF_RAW#http://}"
CF_RAW="${CF_RAW%/}"
[[ "$CF_RAW" =~ ^d[a-z0-9]+\.cloudfront\.net$ ]] || {
  echo "Warning: '$CF_RAW' is not a typical *.cloudfront.net hostname — continuing anyway." >&2
}
FRONTEND_BASE="https://${CF_RAW}"

ok() { echo "  ✓ $1" >&2; }
warn() { echo "  ⚠ $1" >&2; }
fail() { echo "  ✗ $1" >&2; exit 1; }

aws sts get-caller-identity >/dev/null || fail "AWS credentials not configured"

echo "Setting /$PROJECT/FRONTEND_URL → $FRONTEND_BASE" >&2
aws ssm put-parameter --name "/$PROJECT/FRONTEND_URL" --type String \
  --value "$FRONTEND_BASE" --overwrite --region "$AWS_REGION" >/dev/null
ok "SSM /$PROJECT/FRONTEND_URL updated"

# Running EC2 tasks read FRONTEND_URL at container start — roll instances to pick up SSM.
if aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names "$ASG_NAME" \
  --region "$AWS_REGION" --query 'AutoScalingGroups[0].AutoScalingGroupName' --output text 2>/dev/null | grep -q "$ASG_NAME"; then
  REFRESH=$(aws autoscaling describe-instance-refreshes --auto-scaling-group-name "$ASG_NAME" \
    --region "$AWS_REGION" --max-records 1 --query 'InstanceRefreshes[0].Status' --output text 2>/dev/null || echo "None")
  if [ "$REFRESH" = "InProgress" ] || [ "$REFRESH" = "Pending" ]; then
    warn "Instance refresh already $REFRESH on $ASG_NAME — skip start-instance-refresh"
  else
    aws autoscaling start-instance-refresh --auto-scaling-group-name "$ASG_NAME" \
      --region "$AWS_REGION" \
      --preferences '{"MinHealthyPercentage": 50, "InstanceWarmup": 120}' >/dev/null
    ok "Started instance refresh on $ASG_NAME (backends will reload FRONTEND_URL in ~3–8 min)"
  fi
else
  warn "No ASG named $ASG_NAME — SSM updated only. Start or fix ASG, then re-run this script to refresh."
fi

DIST="${CF_DISTRIBUTION_ID:-}"
if [ -n "$DIST" ]; then
  if aws cloudfront create-invalidation --distribution-id "$DIST" --paths "/*" \
    --query 'Invalidation.Id' --output text >/dev/null 2>&1; then
    ok "CloudFront invalidation queued for $DIST"
  else
    warn "Could not invalidate $DIST (set CF_DISTRIBUTION_ID / check IAM: cloudfront:CreateInvalidation)"
  fi
fi

echo "" >&2
echo "Public app URL: $FRONTEND_BASE" >&2
