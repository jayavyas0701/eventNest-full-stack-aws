#!/usr/bin/env bash
# Find why the "public URL" might not load when S3 already has index.html.
# Run from repo root: ./deploy/aws/diagnose-cloudfront.sh

set -euo pipefail

PROJECT="${PROJECT:-eventnest}"
export AWS_REGION="${AWS_REGION:-us-west-2}"
export AWS_PAGER=""

# Use one AWS CLI binary for the whole script. A second install under /usr/local/bin
# sometimes shadows Homebrew and can break CloudFront with exit 0 + empty stdout.
if [ -x /opt/homebrew/bin/aws ]; then
  AWS_BIN=/opt/homebrew/bin/aws
elif [ -x /usr/local/bin/aws ]; then
  AWS_BIN=/usr/local/bin/aws
else
  AWS_BIN=$(command -v aws || true)
fi
if [ -z "${AWS_BIN:-}" ] || [ ! -x "$AWS_BIN" ]; then
  echo "aws CLI not found. Install with: brew install awscli" >&2
  exit 1
fi

ACCOUNT=$("$AWS_BIN" sts get-caller-identity --query Account --output text)
BUCKET="${PROJECT}-web-${ACCOUNT}"
ORIGIN_DOMAIN="${BUCKET}.s3.${AWS_REGION}.amazonaws.com"
export BUCKET

echo "=== Account / bucket ==="
echo "  Account:  $ACCOUNT"
echo "  Bucket:   $BUCKET"
echo "  Expected S3 origin domain (REST): $ORIGIN_DOMAIN"

if ! "$AWS_BIN" s3api head-bucket --bucket "$BUCKET" 2>/dev/null; then
  echo "  ✗ Bucket missing or no access."
  exit 1
fi
echo "  ✓ Bucket exists"
if "$AWS_BIN" s3api head-object --bucket "$BUCKET" --key index.html >/dev/null 2>&1; then
  echo "  ✓ s3://$BUCKET/index.html exists"
else
  echo "  ✗ No index.html at bucket root — run setup.sh Phase 6 or: aws s3 sync frontend/dist/ s3://$BUCKET"
  exit 1
fi

echo "  Using AWS CLI: $AWS_BIN ($("$AWS_BIN" --version 2>&1))"

echo ""
echo "=== CloudFront distributions (API is global — not tied to \$AWS_REGION) ==="
CF_OUT=$(mktemp) || exit 1
CF_ERR=$(mktemp) || exit 1
ec=0
"$AWS_BIN" cloudfront list-distributions --output json --no-cli-pager >"$CF_OUT" 2>"$CF_ERR" || ec=$?
if [ "$ec" -ne 0 ]; then
  echo "  ✗ list-distributions failed (exit $ec):"
  sed 's/^/     /' "$CF_ERR" >&2
  sed 's/^/     /' "$CF_OUT" >&2
  rm -f "$CF_OUT" "$CF_ERR"
  exit 1
fi
BYTES=$(wc -c <"$CF_OUT" | tr -d ' ')
if [ "${BYTES:-0}" -eq 0 ]; then
  # Some aws-cli builds (e.g. 2.34.x + Python 3.14) print nothing for --output json when Quantity=0,
  # even though the API returns 200 and a valid empty list (see --debug "Response body").
  COUNT=$("$AWS_BIN" cloudfront list-distributions --query 'DistributionList.Quantity' --output text --no-cli-pager 2>/dev/null | tr -d '\r\n\t ')
  COUNT=${COUNT//None/0}
  if ! [[ "${COUNT:-x}" =~ ^[0-9]+$ ]]; then
    echo "  ✗ list-distributions gave empty stdout and Quantity query failed (got '${COUNT:-empty}')."
    sed 's/^/     /' "$CF_ERR" >&2 || true
    rm -f "$CF_OUT" "$CF_ERR"
    exit 1
  fi
  echo "  ℹ No JSON on stdout, but API Quantity=$COUNT (normal for this CLI when the list is empty)."
  DIST_JSON=""
else
  DIST_JSON=$(cat "$CF_OUT")
  COUNT=$(printf '%s' "$DIST_JSON" | python3 -c "
import json, sys
data = json.load(sys.stdin)
dl = data.get('DistributionList') or {}
q = dl.get('Quantity')
if q is None:
    q = len(dl.get('Items') or [])
print(int(q))
" | tr -d '\r\n\t ')
fi
rm -f "$CF_OUT" "$CF_ERR"

if [ "${COUNT:-0}" -eq 0 ]; then
  echo "  ✗ No CloudFront distributions in this account (Quantity=0)."
  echo ""
  echo "  Your debug log confirms this: <Quantity>0</Quantity>."
  echo "  S3 alone is PRIVATE — create a distribution:"
  echo "    deploy/aws/DEPLOYMENT.md → \"CloudFront (Option B)\""
  exit 0
fi

# COUNT > 0: need full JSON for listing/match; re-fetch if CLI omitted JSON earlier
if [ -z "$DIST_JSON" ]; then
  DIST_JSON=$("$AWS_BIN" cloudfront list-distributions --output json --no-cli-pager 2>/dev/null) || DIST_JSON=""
fi
if [ -z "$DIST_JSON" ]; then
  echo "  ✗ Cannot load distribution details (COUNT=$COUNT but empty JSON)."
  exit 1
fi

echo "  Found $COUNT distribution(s). Relevant fields:"
printf '%s' "$DIST_JSON" | python3 -c "
import json, sys
data = json.load(sys.stdin)
for d in (data.get('DistributionList') or {}).get('Items') or []:
    print(f\"  Id: {d.get('Id')}  Domain: {d.get('DomainName')}  Status: {d.get('Status')}  Enabled: {d.get('Enabled', False)}\")
"

echo ""
echo "=== Match bucket in an origin? ==="
MATCH_ID=$(printf '%s' "$DIST_JSON" | python3 -c "
import json, sys, os
bucket = os.environ['BUCKET']
data = json.load(sys.stdin)
items = (data.get('DistributionList') or {}).get('Items') or []
want = f'{bucket}.s3.'
for d in items:
    for o in (d.get('Origins') or {}).get('Items') or []:
        dn = (o.get('DomainName') or '')
        if want in dn or dn.startswith(bucket):
            print(d['Id'])
            raise SystemExit(0)
" | tr -d '\r\n\t ')

if [ -z "$MATCH_ID" ]; then
  echo "  ⚠ No distribution found with origin matching s3://$BUCKET"
  echo "    Create or edit a distribution and set Origin domain to:"
  echo "      $ORIGIN_DOMAIN"
  echo "    (Use OAC + paste the suggested bucket policy into S3.)"
else
  echo "  ✓ Distribution using this bucket (first match): $MATCH_ID"
  DOMAIN=$("$AWS_BIN" cloudfront get-distribution --id "$MATCH_ID" --query 'Distribution.DomainName' --output text)
  STATUS=$("$AWS_BIN" cloudfront get-distribution --id "$MATCH_ID" --query 'Distribution.Status' --output text)
  ENABLED=$("$AWS_BIN" cloudfront get-distribution --id "$MATCH_ID" --query 'Distribution.DistributionConfig.Enabled' --output text)
  echo "  Domain:  https://$DOMAIN"
  echo "  Status:  $STATUS  Enabled: $ENABLED"
  echo ""
  echo "=== HTTP probe (root and index) ==="
  for path in / /index.html; do
    code=$(curl -sS -o /dev/null -w "%{http_code}" --max-time 15 "https://${DOMAIN}${path}" || echo "curl_fail")
    echo "  curl https://$DOMAIN$path → $code"
  done
  if [ "$code" = "403" ]; then
    echo ""
    echo "  403 → Almost always missing/wrong S3 bucket policy for Origin Access Control."
    echo "     CloudFront console → Origins → your S3 origin → copy policy → S3 bucket → Permissions."
  elif [ "$code" = "000" ] || [ "$code" = "curl_fail" ]; then
    echo ""
    echo "  curl failed → check VPN/firewall or wait until Status=Deployed."
  fi
fi

echo ""
echo "=== Done ==="
echo "Open ONLY the Domain name from CloudFront General (d########.cloudfront.net), not placeholder text."
