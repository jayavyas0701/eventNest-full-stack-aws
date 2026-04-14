# Sprint Backlog — EventNest

> Maintain the full backlog in [Google Sheet (link TBD)](#).
> This file provides a snapshot for reference.

---

## Product Backlog (Prioritized)

| ID | User Story | Priority | Story Points | Sprint |
|----|-----------|----------|-------------|--------|
| US-01 | As a user, I can sign up with email/password and select my role | High | 5 | Sprint 1 |
| US-02 | As a user, I can log in and receive a JWT token | High | 3 | Sprint 1 |
| US-03 | As an organizer, I can create an event with all required fields | High | 8 | Sprint 1-2 |
| US-04 | As a visitor, I can browse approved events with pagination | High | 5 | Sprint 2 |
| US-05 | As a visitor, I can view event details with organizer info | High | 5 | Sprint 2 |
| US-06 | As a visitor, I can search events by keyword | High | 3 | Sprint 3 |
| US-07 | As a visitor, I can filter events by category, type, date | Medium | 5 | Sprint 3 |
| US-08 | As an attendee, I can register for a free event | High | 5 | Sprint 3 |
| US-09 | As an attendee, I can register for a paid event (mock payment) | Medium | 5 | Sprint 3 |
| US-10 | As an attendee, I can view and cancel my registrations | Medium | 3 | Sprint 3 |
| US-11 | As an attendee, I can add an event to Google Calendar | Medium | 3 | Sprint 4 |
| US-12 | As a visitor, I can see event location on a map | Medium | 5 | Sprint 4 |
| US-13 | As a user, I receive email confirmation after registration | Medium | 5 | Sprint 4 |
| US-14 | As an organizer, I can view my event's attendee list | Medium | 3 | Sprint 4 |
| US-15 | As an organizer, I can edit or cancel my events | Medium | 5 | Sprint 4 |
| US-16 | As an admin, I can approve or reject pending events | High | 5 | Sprint 5 |
| US-17 | As an admin, I can view and manage all users | Medium | 3 | Sprint 5 |
| US-18 | As an admin, I can deactivate user accounts | Low | 2 | Sprint 5 |
| US-19 | As a user, I can view notifications in-app | Low | 5 | Sprint 5 |
| US-20 | As a team, we deploy to AWS with auto-scaling | High | 13 | Sprint 6 |
| US-21 | As a team, the UI is responsive and accessible | Medium | 8 | Sprint 5-6 |

---

## Sprint 1 Backlog (Feb 9 – Feb 22)

| Task | Story | Owner | Status | Points |
|------|-------|-------|--------|--------|
| Set up GitHub repo, Docker, CI | — | Member 4 | To Do | 3 |
| Design Prisma schema, seed script | US-03 | Member 2 | To Do | 5 |
| Auth API: signup, login, refresh, me | US-01, US-02 | Member 1 | To Do | 5 |
| Auth middleware + role guards | US-01 | Member 1 | To Do | 3 |
| Vue scaffold: router, stores, layout | — | Member 3 | To Do | 3 |
| Login + Signup UI pages | US-02 | Member 3 | To Do | 3 |
| Validation schemas (Marshmallow) | — | Member 1 | To Do | 2 |
| Event create API (basic) | US-03 | Member 2 | To Do | 5 |

> **Sprint Goal**: Users can sign up, log in, and organizers can create events via API.

---

_Copy this template for each sprint and update statuses weekly._
