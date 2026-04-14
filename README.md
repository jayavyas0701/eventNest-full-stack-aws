# 🎫 EventNest — An EventBrite-Like Event Management Platform

> CMPE 202 - Spring 2026 | Section 48/49

## Team Name
**cmpe202-4849-spring2026-[YOUR_TEAM_NAME]**

## Team Members & Areas of Contribution

| Member | Component Ownership | Key Contributions |
|--------|-------------------|-------------------|
| Member 1 | **User Auth & Admin Module** | Authentication APIs, Role-based access, Admin dashboard UI |
| Member 2 | **Event Management** | Event CRUD APIs, Event creation/edit UI, Image uploads |
| Member 3 | **Ticketing & Registration** | Ticket booking APIs, Checkout flow, RSVP tracking UI |
| Member 4 | **Discovery & Notifications** | Search/Filter APIs, Event discovery UI, Email notifications, Calendar integration |

> _Update the table above with actual names and responsibilities._

---

## Project Links

| Resource | Link |
|----------|------|
| 📓 Project Journal | [docs/journal/](docs/journal/) |
| 📋 Sprint Backlog & Product Backlog | [Google Sheet Link — TBD](#) |
| 📊 Burndown Chart | [Google Sheet Link — TBD](#) |
| 🎨 UI Wireframes | [docs/wireframes/](docs/wireframes/) |
| 🏗️ Architecture Diagrams | [docs/diagrams/](docs/diagrams/) |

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

### Component Diagram
See [docs/diagrams/component-diagram.md](docs/diagrams/component-diagram.md)

### Deployment Diagram
See [docs/diagrams/deployment-diagram.md](docs/diagrams/deployment-diagram.md)

```
┌─────────────┐     ┌──────────────┐     ┌──────────────────┐
│   Vue.js    │────▶│  AWS ALB     │────▶│  EC2 Auto Scale  │
│   (S3/CF)   │     │  (HTTPS)     │     │  Flask API       │
└─────────────┘     └──────────────┘     └───────┬──────────┘
                                                  │
                                          ┌───────▼──────────┐
                                          │  AWS RDS         │
                                          │  PostgreSQL 15   │
                                          └──────────────────┘
```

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

See detailed summary: [docs/journal/xp-values.md](docs/journal/xp-values.md)

---

## Design Decisions

1. **Prisma ORM over SQLAlchemy** — Type-safe schema-first approach; auto-generated client with excellent DX.
2. **Pinia over Vuex** — Lightweight, Composition API-native state management for Vue 3.
3. **JWT (access + refresh tokens)** — Stateless auth suitable for auto-scaled deployment.
4. **Flask Blueprints** — Modular route organization; each team member owns a blueprint.
5. **AWS ALB + Auto Scaling** — Meets the requirement for load-balanced, auto-scaled EC2 cluster.

---

## Mock Data

The `backend/seed.py` script generates:
- 3 user roles (admin, organizer, attendee) with sample accounts
- 20+ events across 5 categories
- Sample registrations and RSVP data
