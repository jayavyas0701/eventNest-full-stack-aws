# Deployment Diagram

## AWS Cloud Deployment (UML Deployment Diagram Notation)

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                              «AWS Cloud»                                     │
│                                                                             │
│  ┌───────────────────────────────────────────────────────────────────────┐  │
│  │                     «Availability Zone A»                              │  │
│  │                                                                       │  │
│  │  ┌──────────────────┐     ┌──────────────────┐                       │  │
│  │  │ «EC2 Instance»   │     │ «RDS Instance»   │                       │  │
│  │  │ eventnest-api-1  │     │ Primary           │                       │  │
│  │  │                  │     │ PostgreSQL 15      │                       │  │
│  │  │ ┌──────────────┐ │     │ db.t3.medium      │                       │  │
│  │  │ │  Gunicorn    │ │     │                    │                       │  │
│  │  │ │  + Flask     │─┼────▶│ eventnest DB      │                       │  │
│  │  │ │  (port 5000) │ │     │ (port 5432)       │                       │  │
│  │  │ └──────────────┘ │     └──────────────────┘                       │  │
│  │  │ t3.small         │                                                 │  │
│  │  └──────────────────┘                                                 │  │
│  └───────────────────────────────────────────────────────────────────────┘  │
│                                                                             │
│  ┌───────────────────────────────────────────────────────────────────────┐  │
│  │                     «Availability Zone B»                              │  │
│  │                                                                       │  │
│  │  ┌──────────────────┐     ┌──────────────────┐                       │  │
│  │  │ «EC2 Instance»   │     │ «RDS Instance»   │                       │  │
│  │  │ eventnest-api-2  │     │ Standby (Multi-AZ)│                       │  │
│  │  │                  │     │ PostgreSQL 15      │                       │  │
│  │  │ ┌──────────────┐ │     │                    │                       │  │
│  │  │ │  Gunicorn    │ │     └──────────────────┘                       │  │
│  │  │ │  + Flask     │ │                                                 │  │
│  │  │ │  (port 5000) │ │                                                 │  │
│  │  │ └──────────────┘ │                                                 │  │
│  │  │ t3.small         │                                                 │  │
│  │  └──────────────────┘                                                 │  │
│  └───────────────────────────────────────────────────────────────────────┘  │
│              ▲                                                               │
│              │  Auto Scaling Group (min:2, max:6)                            │
│              │  Scale policy: CPU > 70%                                      │
│              │                                                               │
│  ┌───────────┴──────────────────────────────────────────────┐              │
│  │       «Application Load Balancer»                         │              │
│  │       eventnest-alb                                       │              │
│  │       HTTPS:443 → HTTP:5000                               │              │
│  │       Health check: GET /api/health                       │              │
│  └───────────┬──────────────────────────────────────────────┘              │
│              │                                                               │
│  ┌───────────┴──────────────────────────────────────────────┐              │
│  │       «CloudFront Distribution»                           │              │
│  │       Origin 1: S3 bucket (static files)                  │              │
│  │       Origin 2: ALB (/api/*)                              │              │
│  └───────────┬──────────────────────────────────────────────┘              │
│              │                                                               │
│  ┌───────────┴──────────────────────────────────────────────┐              │
│  │       «S3 Bucket»                                         │              │
│  │       eventnest-frontend                                  │              │
│  │       Vue.js built static files (HTML/JS/CSS)             │              │
│  └──────────────────────────────────────────────────────────┘              │
│                                                                             │
└─────────────────────────────────────────────────────────────────────────────┘

                              ▲
                              │ HTTPS
                              │
                     ┌────────┴────────┐
                     │  «Browser»      │
                     │  End User       │
                     │  Web / Mobile   │
                     └─────────────────┘
```

## Node Specifications

| Node | Type | Spec | Purpose |
|------|------|------|---------|
| EC2 Instances | t3.small | 2 vCPU, 2GB RAM | Flask API servers |
| RDS | db.t3.medium | 2 vCPU, 4GB RAM, 20GB SSD | PostgreSQL 15 database |
| ALB | Application LB | — | HTTPS termination, routing |
| S3 | Standard | — | Vue.js static hosting |
| CloudFront | CDN | — | Global edge caching |
| Auto Scaling | — | Min:2, Max:6 | Horizontal scaling |

## Network Configuration

| Security Group | Port | Source | Purpose |
|----------------|------|--------|---------|
| ALB-SG | 443 | 0.0.0.0/0 | Public HTTPS access |
| EC2-SG | 5000 | ALB-SG | API traffic from ALB only |
| RDS-SG | 5432 | EC2-SG | DB access from API only |
