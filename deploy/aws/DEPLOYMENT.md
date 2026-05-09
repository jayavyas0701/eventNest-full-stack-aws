# EventNest — AWS Deployment Runbook

This is the single source of truth for deploying EventNest to AWS. Every command and config below is rubric-compliant (Auto-Scaled EC2 cluster behind a Load Balancer with managed PostgreSQL) and free-tier friendly.

---

## Architecture

```
                                  Route 53 (optional)
                                         │
                ┌────────────────────────┴────────────────────────┐
                │                                                 │
                ▼                                                 ▼
      ┌──────────────────────┐                  ┌────────────────────────────┐
      │  CloudFront (CDN)    │                  │  Application Load Balancer │
      │   ↓                  │   /api/*  →      │  (HTTPS via CF, HTTP to    │
      │  S3: eventnest-web   │   forwards to    │   ALB internally)          │
      │  (Vue dist/)         │   ALB origin     │  health: /api/health       │
      └──────────────────────┘                  └─────────────┬──────────────┘
                                                              │
                                          ┌───────────────────┴──────────────────┐
                                          ▼                                      ▼
                                ┌──────────────────┐                  ┌──────────────────┐
                                │ EC2 t3.micro     │                  │ EC2 t3.micro     │
                                │ Docker container │                  │ Docker container │
                                │ Gunicorn :5000   │                  │ Gunicorn :5000   │
                                └────────┬─────────┘                  └────────┬─────────┘
                                         └────────────────┬────────────────────┘
                                                          ▼
                                            ┌────────────────────────┐
                                            │ RDS PostgreSQL 15      │
                                            │ db.t3.micro (Single AZ)│
                                            └────────────────────────┘

      Auto Scaling Group  min=2 / max=4 / scale on CPU > 70%
      Image registry: Amazon ECR (eventnest-backend)
      Secrets: SSM Parameter Store (SecureString)
```

---

## Prerequisites (one-time)

1. **AWS account** (root: `jayajha0701@gmail.com`, account ID **240378375517**).
2. **IAM user with admin access** for CLI work — you already have `arn:aws:iam::240378375517:user/jayavyas71`. Create access keys for it (IAM → Users → jayavyas71 → Security credentials → Create access key) and save them to `~/.aws/credentials`:
   ```bash
   aws configure
   # AWS Access Key ID:     <from console>
   # AWS Secret Access Key: <from console>
   # Default region:        us-west-2
   # Default output:        json
   ```
3. **Local tools** — `docker`, `aws` CLI, `jq` (recommended), Node 18, Python 3.11.
4. **AWS Budget alert** — turn on a $1 alert so you're notified the moment anything starts charging:
   ```bash
   aws budgets create-budget --account-id 240378375517 --budget '{
     "BudgetName":"AnyCharge","BudgetLimit":{"Amount":"1","Unit":"USD"},
     "TimeUnit":"MONTHLY","BudgetType":"COST"}' \
     --notifications-with-subscribers '[{"Notification":{"NotificationType":"ACTUAL","ComparisonOperator":"GREATER_THAN","Threshold":1,"ThresholdType":"PERCENTAGE"},"Subscribers":[{"SubscriptionType":"EMAIL","Address":"jayajha0701@gmail.com"}]}]'
   ```

---

## Deploy in one command

From the repo root:

```bash
chmod +x deploy/aws/setup.sh deploy/aws/teardown.sh
./deploy/aws/setup.sh
```

Total time: **~12 minutes** (RDS provisioning is the slow part). The script is idempotent — re-running picks up existing resources, so it's safe to retry if any step fails.

When it finishes you'll see:

```
✅ Setup complete

  Backend (ALB):  http://eventnest-alb-XXXX.us-west-2.elb.amazonaws.com
  Health check:   http://eventnest-alb-XXXX.us-west-2.elb.amazonaws.com/api/health
  S3 frontend:    s3://eventnest-web-240378375517
  ECR image:      240378375517.dkr.ecr.us-west-2.amazonaws.com/eventnest-backend:latest
  RDS endpoint:   eventnest-db.XXXX.us-west-2.rds.amazonaws.com
```

Wait ~3 minutes for ASG instances to register healthy with the ALB, then verify:

```bash
ALB_DNS=$(aws elbv2 describe-load-balancers --names eventnest-alb \
  --query 'LoadBalancers[0].DNSName' --output text)
curl http://$ALB_DNS/api/health
# {"service":"eventnest-api","status":"healthy"}
```

---

## CloudFront (Option B — two origins, no frontend code change)

CloudFront sits in front of both S3 (the SPA) and the ALB (the API), so the frontend can keep using `/api/*` relative URLs.

### Console setup (~10 min, easier first time)

1. **CloudFront → Create distribution**
2. **Origin 1 — S3**:
   - Origin domain: `eventnest-web-240378375517.s3.us-west-2.amazonaws.com`
   - Origin access: **Origin access control settings (OAC)** → Create new OAC → leave defaults
   - Click **Create distribution**, then when prompted, **Copy policy** and apply it to the S3 bucket (S3 console → Permissions → Bucket policy → paste)
3. **Default cache behavior**:
   - Viewer protocol policy: **Redirect HTTP to HTTPS**
   - Allowed methods: GET, HEAD
   - Cache policy: `CachingOptimized`
4. **Settings**:
   - Default root object: `index.html`
   - Price class: **Use only North America and Europe** (cheapest)
5. After "Deployed" status (~5 min), open the distribution and:
   - **Origins** tab → **Create origin**
     - Origin domain: paste your ALB DNS (e.g. `eventnest-alb-XXXX.us-west-2.elb.amazonaws.com`)
     - Protocol: **HTTP only**, port 80
     - Origin name: `alb-backend`
   - **Behaviors** tab → **Create behavior**
     - Path pattern: `/api/*`
     - Origin: `alb-backend`
     - Viewer protocol policy: **HTTPS only**
     - Allowed HTTP methods: **GET, HEAD, OPTIONS, PUT, POST, PATCH, DELETE**
     - Cache policy: **CachingDisabled**
     - Origin request policy: **AllViewerExceptHostHeader**
   - **Custom error responses** tab — for SPA routing:
     - 403 → `/index.html`, response code 200
     - 404 → `/index.html`, response code 200
6. Wait ~10 min for changes to deploy. Your CloudFront URL is the **Domain name** in the General tab — looks like `https://d1abc234xyz.cloudfront.net`.
7. Point CORS + backends at the viewer URL (SSM + rolling instance refresh):

   ```bash
   chmod +x deploy/aws/set-cloudfront-url.sh
   ./deploy/aws/set-cloudfront-url.sh 'https://d1abc234xyz.cloudfront.net'
   ```

   Or manually:

   ```bash
   aws ssm put-parameter --name /eventnest/FRONTEND_URL \
     --value "https://d1abc234xyz.cloudfront.net" \
     --overwrite --type String
   aws autoscaling start-instance-refresh --auto-scaling-group-name eventnest-asg
   ```

---

## CI/CD — GitHub Actions

The workflow at `.github/workflows/deploy.yml` runs on every push to `main` and on manual dispatch.

### Pipeline at a glance

```
push to main
   │
   ├─ backend job (parallel)
   │   1. Checkout
   │   2. AWS auth
   │   3. ECR login
   │   4. docker buildx build --platform linux/amd64 (push :latest + :sha)
   │   5. aws autoscaling start-instance-refresh
   │
   └─ frontend job (parallel)
       1. Checkout + setup-node 18 + npm ci
       2. npm run build
       3. AWS auth → aws s3 sync dist/
       4. CloudFront create-invalidation /*
```

Total time: ~6–8 min, dominated by the rolling ASG refresh.

### One-time setup

1. **Create the deployer IAM user** (lower privilege than `jayavyas71`, scoped to deploy actions only):
   ```bash
   aws iam create-user --user-name eventnest-deployer
   aws iam put-user-policy --user-name eventnest-deployer \
     --policy-name EventNestDeploy \
     --policy-document file://deploy/aws/iam-deployer-policy.json
   aws iam create-access-key --user-name eventnest-deployer
   # → save AccessKeyId and SecretAccessKey
   ```
2. **Add GitHub Secrets** (repo → Settings → Secrets and variables → Actions):

   | Secret | Value |
   |---|---|
   | `AWS_ACCESS_KEY_ID` | from `eventnest-deployer` |
   | `AWS_SECRET_ACCESS_KEY` | from `eventnest-deployer` |
   | `AWS_ACCOUNT_ID` | `240378375517` |
   | `CF_DISTRIBUTION_ID` | from CloudFront (general tab); leave blank until CF is up — workflow will skip the invalidation step |

3. **Push to `main`** — the pipeline runs automatically. Watch it under the **Actions** tab.

### Rolling back

The pipeline tags every image as both `:latest` and `:<git-sha>`. To roll back:

```bash
# Find the SHA of a known-good past commit
git log --oneline | head -5

# Re-tag that image as latest
aws ecr batch-get-image --repository-name eventnest-backend \
  --image-ids imageTag=<old-sha> --query 'images[0].imageManifest' --output text \
  | xargs -I {} aws ecr put-image --repository-name eventnest-backend \
    --image-tag latest --image-manifest "{}"

# Roll the ASG to pick up the retagged image
aws autoscaling start-instance-refresh --auto-scaling-group-name eventnest-asg
```

Or even simpler: in the GitHub Actions UI, find the previous green run and click **Re-run all jobs**.

---

## Verifying the demo is rubric-compliant

| Rubric requirement | How to demonstrate |
|---|---|
| API deployed on cloud | `curl https://<cf-domain>/api/health` returns 200 |
| Database deployed | `aws rds describe-db-instances --db-instance-identifier eventnest-db` shows `available` |
| Auto-scaled EC2 cluster | EC2 console → Auto Scaling Groups → `eventnest-asg` shows 2 healthy instances; min=2, max=4 |
| Load Balancer | EC2 console → Load Balancers → `eventnest-alb` shows 2/2 healthy targets |
| JSON in/out + validation | Show `curl -X POST https://<cf-domain>/api/auth/signup -d '{"email":"bad"}'` → 400 with structured error |
| 3 user roles | Log in as `admin@eventnest.com`, `organizer1@eventnest.com`, `attendee1@eventnest.com` |
| Mock data | Already seeded by `setup.sh` — 6 users, 8 categories, 6 events |

Take screenshots of:
1. ASG with 2 healthy instances
2. ALB target group health check showing 2/2 healthy
3. CloudFront distribution status: Deployed
4. RDS instance: Available
5. GitHub Actions: green workflow run

Stick those in your demo deck.

---

## Tear down (planned: **May 14, 2026**)

Run `./deploy/aws/teardown.sh` on that date (or earlier if you no longer need the stack). Doing it on May 14 aligns with your free-tier window while leaving the cluster up through showcase week.

```bash
./deploy/aws/teardown.sh
# Type 'destroy' to confirm
```

This deletes everything in reverse order. CloudFront isn't automated — disable + delete it manually in the console (~15 min). After teardown, double-check the **Billing → Free Tier** dashboard shows 0% usage starting the day after.

> **Important**: deleting the IAM user does *not* stop billing. You must run the teardown to terminate the actual EC2/RDS/ALB resources first.

---

## Cost expectations

| Phase | Estimated cost |
|---|---|
| May 8 (deploy + initial test) | $0 (free tier) |
| May 8 → May 13 (stack on through showcase Mon May 11) | $0 (free tier) |
| May 14 (planned teardown) | $0 |
| If you skip teardown past May 14 (free tier expiry edge) | Monitor Budgets; may see small charges as free tier resets |
| If left running indefinitely after free tier | ~$1.20/day (ALB + EC2 + RDS) |

A $1 budget alert (configured above) ensures any accidental charge pings your inbox.

---

## Troubleshooting

### `Default VPC: None` / `InvalidVpcId.Malformed`

Your account had **no default VPC** in the region (common). The current `setup.sh` calls **`aws ec2 create-default-vpc`** automatically, then falls back to any VPC with subnets.

If create fails, use the console: **VPC → Your VPCs → Actions → Create default VPC**, then rerun `./deploy/aws/setup.sh`.

### RDS: `Input can't contain control characters`

Common causes we handle in `setup.sh`:

1. **Master password** passed through the shell — we now write it to a temp file and use **`--master-user-password file:///...`** so nothing injects hidden characters.
2. **Security group IDs** with stray whitespace — IDs are **trimmed** before calling RDS.
3. **No DB subnet group for your new default VPC** — we now create **`eventnest-db-subnets`** with two subnets in different AZs and pass **`--db-subnet-group-name`**. Without this, RDS can behave badly in a freshly created default VPC.

If it still fails, run `aws rds create-db-instance ... --debug` and check the request body, or ask in the course Slack with the last 20 lines of output.

Also ensure no stale **`eventnest-db`** exists in the RDS console from an old run; delete it, `rm -f deploy/aws/.deployment-state`, and rerun.
