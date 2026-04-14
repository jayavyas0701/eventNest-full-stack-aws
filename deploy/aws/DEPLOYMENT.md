# AWS Deployment Guide

## Architecture

```
Internet
   │
   ▼
┌──────────────────────────┐
│  Route 53 (DNS)          │
└──────────┬───────────────┘
           ▼
┌──────────────────────────┐
│  CloudFront (CDN)        │  ← Serves Vue.js static files from S3
└──────────┬───────────────┘
           │
           │  /api/* requests
           ▼
┌──────────────────────────┐
│  Application Load        │
│  Balancer (ALB)          │  ← HTTPS termination, health checks
│  Port 443 → Port 5000   │
└──────────┬───────────────┘
           ▼
┌──────────────────────────┐
│  EC2 Auto Scaling Group  │
│  ┌────────┐ ┌────────┐   │
│  │ EC2-1  │ │ EC2-2  │   │  ← Flask + Gunicorn on each instance
│  │ Flask  │ │ Flask  │   │
│  └────────┘ └────────┘   │
│  Min: 2  Max: 6          │
│  Scale on CPU > 70%      │
└──────────┬───────────────┘
           ▼
┌──────────────────────────┐
│  AWS RDS                 │
│  PostgreSQL 15           │  ← Multi-AZ for high availability
│  db.t3.medium            │
└──────────────────────────┘
```

## Step-by-Step Deployment

### 1. RDS (PostgreSQL)

```bash
aws rds create-db-instance \
  --db-instance-identifier eventnest-db \
  --db-instance-class db.t3.micro \
  --engine postgres \
  --engine-version 15 \
  --master-username postgres \
  --master-user-password <STRONG_PASSWORD> \
  --allocated-storage 20 \
  --vpc-security-group-ids <SG_ID> \
  --db-name eventnest \
  --publicly-accessible \
  --backup-retention-period 7
```

After creation, note the endpoint and update `DATABASE_URL`.

### 2. EC2 Launch Template

Create a launch template with the following user data:

```bash
#!/bin/bash
yum update -y
yum install -y python3.11 python3.11-pip git

cd /home/ec2-user
git clone <REPO_URL> app
cd app/backend

pip3.11 install -r requirements.txt
prisma generate

# Set environment variables
export DATABASE_URL="postgresql://postgres:<PASSWORD>@<RDS_ENDPOINT>:5432/eventnest"
export SECRET_KEY="<PRODUCTION_SECRET>"
export JWT_SECRET_KEY="<PRODUCTION_JWT_SECRET>"
export FLASK_ENV=production
export FRONTEND_URL="https://yourdomain.com"

# Run with Gunicorn
gunicorn --bind 0.0.0.0:5000 --workers 4 run:app &
```

### 3. Auto Scaling Group + ALB

```bash
# Create target group
aws elbv2 create-target-group \
  --name eventnest-tg \
  --protocol HTTP \
  --port 5000 \
  --vpc-id <VPC_ID> \
  --health-check-path /api/health \
  --target-type instance

# Create ALB
aws elbv2 create-load-balancer \
  --name eventnest-alb \
  --subnets <SUBNET_1> <SUBNET_2> \
  --security-groups <ALB_SG>

# Create Auto Scaling Group
aws autoscaling create-auto-scaling-group \
  --auto-scaling-group-name eventnest-asg \
  --launch-template LaunchTemplateName=eventnest-lt,Version='$Latest' \
  --min-size 2 \
  --max-size 6 \
  --desired-capacity 2 \
  --target-group-arns <TARGET_GROUP_ARN> \
  --vpc-zone-identifier "<SUBNET_1>,<SUBNET_2>"

# Scaling policy — scale out at 70% CPU
aws autoscaling put-scaling-policy \
  --auto-scaling-group-name eventnest-asg \
  --policy-name cpu-scale-out \
  --policy-type TargetTrackingScaling \
  --target-tracking-configuration '{
    "PredefinedMetricSpecification": {
      "PredefinedMetricType": "ASGAverageCPUUtilization"
    },
    "TargetValue": 70.0
  }'
```

### 4. Frontend (S3 + CloudFront)

```bash
# Build Vue app
cd frontend
npm run build

# Create S3 bucket
aws s3 mb s3://eventnest-frontend

# Upload build
aws s3 sync dist/ s3://eventnest-frontend --delete

# Create CloudFront distribution pointing to S3
# Configure origin to proxy /api/* to ALB
```

### 5. Security Groups

| Resource | Inbound | Source |
|----------|---------|--------|
| ALB SG | 80, 443 | 0.0.0.0/0 |
| EC2 SG | 5000 | ALB SG |
| RDS SG | 5432 | EC2 SG |

### 6. Seed Production Database

```bash
ssh ec2-user@<EC2_IP>
cd app/backend
export DATABASE_URL="postgresql://..."
prisma db push
python seed.py
```
