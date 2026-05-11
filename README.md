# 🎫 EventNest - An EventBrite-Like Event Management Platform

> CMPE 202 - Spring 2026 | Section 48/49

## Team Name
**cmpe202-4849-spring2026-ScrumSpartans**

## Team Members & Areas of Contribution

| Member | Component Ownership | Key Contributions |
|--------|-------------------|-------------------|
| Jaya Vyas - 019144463 | **Auth, Admin, Ticketing & Deployment** | Signup/login APIs and UI, JWT authentication, RBAC for Attendee/Organizer/Admin, protected routes by role, admin event approval/rejection workflow, ticket registration flow, secure API validation, AWS deployment (ALB + ASG + RDS), CI/CD pipeline, deployment diagram, README deployment section |
| Abhishek Darji - 019113471| **Event Management, Discovery, Maps** | Organizer event creation/edit/delete, public event browsing, event search/filter/category APIs and UI, event detail pages, location fields, map integration, component diagram contribution |
| Aniket Naik - 019107114 | **RSVP, Attendee Management, Notifications, Calendar & Scrum Artifacts** | RSVP tracking, organizer attendee management, My Tickets support, confirmation/reminder notifications, Google Calendar integration, project journal, XP values, sprint backlog, task board, burndown chart |

Each team member owns both the backend APIs and frontend UI for their assigned feature area, plus related mock data, validation, README updates, and demo preparation.

---

## Project Links

| Resource | Link |
|----------|------|
| Live Link of the Project | [Project Link](https://d2yuk09xclbb3s.cloudfront.net/) |
| Project Journal (Scrum Reports) | [docs/journal/](docs/journal/scrum_reports.md) |
| Sprint Backlog & Product Backlog | [Google Sheet Link ](https://docs.google.com/spreadsheets/d/1--UOkCGf3oWUXiCzVE89ovbK6SvnJWKM/edit?usp=sharing&ouid=112596860923378988724&rtpof=true&sd=true) |
| Burndown Chart | [Google Sheet Link](https://docs.google.com/spreadsheets/d/1K8uz5CmcHyHCxDsper3Is13CrSwZvooA/edit?usp=sharing&ouid=112596860923378988724&rtpof=true&sd=true) |
| UI Wireframes | [docs/wireframes/](docs/wireframes/) |
| Architecture Diagrams | [docs/diagrams/](docs/diagrams/) |
| Task Board | [Link to Taskboard ](https://www.notion.so/35c1f4585d728019924fd3d79510e7ff?v=35c1f4585d72808c8f02000c44cfc307&source=copy_link) |


---

## Tech Stack

| Layer | Technology |
|-------|-----------|
| Frontend | Vue.js 3 (Composition API) + Vite + Pinia |
| Backend | Python Flask + Flask-CORS + Flask-JWT-Extended |
| Database | PostgreSQL 15 (AWS RDS) |
| ORM | Prisma (via prisma-client-py) |
| Deployment | AWS EC2 Auto Scaling Group + ALB + RDS |
| CI/CD | GitHub Actions |

---

## Feature Set

### Core Features
- ✅ User authentication (signup/login/logout) with JWT tokens
- ✅ Role-based access control: **Attendee**, **Organizer**, **Admin**
- ✅ Event CRUD — create, read, update, delete with date/time/location/capacity
- ✅ Event discovery — search, category filters, date range filters
- ✅ Event detail pages — description, schedule, organizer info
- ✅ Ticketing & registration — free events + mock payment flow
- ✅ Google Calendar integration for saving events
- ✅ Map integration (Google Maps / Leaflet) for venue location
- ✅ RSVP tracking & attendee management (organizer dashboard)
- ✅ Email notifications — confirmations, reminders (via SendGrid / AWS SES)
- ✅ Admin moderation — event approval/rejection workflow
- ✅ Secure APIs — input validation, error handling, JSON in/out
- ✅ Responsive, accessible UI (WCAG 2.1 AA)

### API Design Principles
- All input/output in **JSON** format
- Standardized error responses with proper HTTP status codes
- Request validation via Marshmallow / Pydantic
- JWT-based auth with role middleware
- Rate limiting on sensitive endpoints

---

## Architecture Overview

### AWS Architecure Diagram
See [docs/diagrams/AWS_Architecure.png](docs/diagrams/AWS_Architecture.png)

### CICD Pipeline Diagram
See [docs/diagrams/CICD_Pipeline.png](docs/diagrams/CICD_Pipeline.png)

### Component Diagram
See [docs/diagrams/Component-Diagram.png](docs/diagrams/Component-Diagram.png)

### Deployment Diagram
See [docs/diagrams/Deployment-Diagram.png](docs/diagrams/Deployment-Diagram.png)


---

## Local Development Setup

### Prerequisites
- Python 3.11+
- Node.js 18+ & npm
- PostgreSQL 15 (or Docker)
- Git

### 1. Clone & Install

```bash
git clone <repo-url>
cd eventbrite-clone
```

### 2. Backend Setup

```bash
cd backend
python -m venv venv
source venv/bin/activate        # Windows: venv\Scripts\activate
pip install -r requirements.txt

# Set up Prisma
prisma db push
prisma generate

# Seed mock data
python seed.py

# Run Flask
flask run --debug
```

### 3. Frontend Setup

```bash
cd frontend
npm install
npm run dev
```

### 4. Docker (full stack)

```bash
docker-compose up --build
```

Backend runs on `http://localhost:5000`, Frontend on `http://localhost:5173`.

---

## Sprint Schedule

| Sprint | Dates | Focus |
|--------|-------|-------|
| Sprint 1 | Feb 9 – Feb 22 | Project setup, Auth APIs, DB schema, basic UI scaffold |
| Sprint 2 | Feb 23 – Mar 8 | Event CRUD, Event listing/detail pages |
| Sprint 3 | Mar 9 – Mar 22 | Ticketing, Registration, Search & Filters |
| Sprint 4 | Mar 23 – Apr 5 | Calendar, Maps, Notifications |
| Sprint 5 | Apr 6 – Apr 19 | Admin dashboard, Moderation workflow, Polish |
| Sprint 6 | Apr 20 – May 3 | AWS deployment, Auto Scaling, Load testing, Bug fixes |

**Demo Day: Monday, May 11, 2026 at 6 PM PST**

---

## XP Core Values

We follow **Communication** and **Feedback** as our two selected XP core values.

See detailed summary: [docs/journal/xp_core_values.md](docs/journal/xp_core_values.md)

---

## Design Decisions

1. **Prisma ORM over SQLAlchemy** — Type-safe schema-first approach; auto-generated client with excellent DX.
2. **Pinia over Vuex** — Lightweight, Composition API-native state management for Vue 3.
3. **JWT (access + refresh tokens)** — Stateless auth suitable for auto-scaled deployment.
4. **Flask Blueprints** — Modular route organization; each team member owns a blueprint.
5. **AWS ALB + Auto Scaling** — Meets the requirement for load-balanced, auto-scaled EC2 cluster.

### Cloud deployment

One-command AWS bootstrap (ALB, ASG, RDS, ECR, S3), CloudFront (Option B), CI/CD, and teardown are documented here: [**deploy/aws/DEPLOYMENT.md**](deploy/aws/DEPLOYMENT.md). Planned resource teardown: **May 14, 2026** (see that doc).

---

## Mock Data

The `backend/seed.py` script generates:
- 3 user roles (admin, organizer, attendee) with sample accounts
- 20+ events across 5 categories
- Sample registrations and RSVP data
