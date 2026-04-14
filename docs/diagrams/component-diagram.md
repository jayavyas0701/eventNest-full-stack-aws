# Component Diagram

## Overview

This diagram follows UML Component Diagram notation showing the major components
of the EventNest platform and their interfaces.

```
┌─────────────────────────────────────────────────────────────────────┐
│                        «Client Tier»                                │
│                                                                     │
│  ┌─────────────────────────────────────────────────────────────┐   │
│  │                   Vue.js SPA (Frontend)                      │   │
│  │                                                               │   │
│  │  ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────────┐   │   │
│  │  │  Auth    │ │  Event   │ │ Tickets  │ │  Admin       │   │   │
│  │  │  Module  │ │ Discovery│ │  Module  │ │  Dashboard   │   │   │
│  │  └────┬─────┘ └────┬─────┘ └────┬─────┘ └──────┬───────┘   │   │
│  │       │             │            │               │           │   │
│  │  ┌────▼─────────────▼────────────▼───────────────▼───────┐  │   │
│  │  │              Pinia State Management                     │  │   │
│  │  │   (auth store, events store, notifications store)       │  │   │
│  │  └──────────────────────┬──────────────────────────────────┘  │   │
│  │                         │                                      │   │
│  │  ┌──────────────────────▼──────────────────────────────────┐  │   │
│  │  │           Axios API Service (HTTP Client)                │  │   │
│  │  │       JWT interceptor, token refresh, error handling     │  │   │
│  │  └──────────────────────┬──────────────────────────────────┘  │   │
│  └─────────────────────────┼─────────────────────────────────────┘   │
└─────────────────────────────┼───────────────────────────────────────┘
                              │  REST/JSON over HTTPS
                              ▼
┌─────────────────────────────────────────────────────────────────────┐
│                      «Application Tier»                             │
│                                                                     │
│  ┌─────────────────────────────────────────────────────────────┐   │
│  │              Flask Application (Backend API)                  │   │
│  │                                                               │   │
│  │  ┌──────────────────────────────────────────────────┐        │   │
│  │  │            Middleware Layer                        │        │   │
│  │  │  JWT Auth │ CORS │ Role Guard │ Validation        │        │   │
│  │  └──────────────────────────────────────────────────┘        │   │
│  │                                                               │   │
│  │  ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────────┐   │   │
│  │  │  Auth    │ │  Events  │ │ Tickets  │ │  Admin       │   │   │
│  │  │  Routes  │ │  Routes  │ │  Routes  │ │  Routes      │   │   │
│  │  │ (Blueprint)│(Blueprint)│(Blueprint)│ │ (Blueprint)  │   │   │
│  │  └────┬─────┘ └────┬─────┘ └────┬─────┘ └──────┬───────┘   │   │
│  │       │             │            │               │           │   │
│  │  ┌────▼─────────────▼────────────▼───────────────▼───────┐  │   │
│  │  │              Service Layer                              │  │   │
│  │  │   Email Service │ Notification Service                  │  │   │
│  │  └──────────────────────┬──────────────────────────────────┘  │   │
│  │                         │                                      │   │
│  │  ┌──────────────────────▼──────────────────────────────────┐  │   │
│  │  │              Prisma ORM Client                           │  │   │
│  │  │       Type-safe queries, migrations, schema              │  │   │
│  │  └──────────────────────┬──────────────────────────────────┘  │   │
│  └─────────────────────────┼─────────────────────────────────────┘   │
└─────────────────────────────┼───────────────────────────────────────┘
                              │  SQL over TCP/5432
                              ▼
┌─────────────────────────────────────────────────────────────────────┐
│                        «Data Tier»                                  │
│                                                                     │
│  ┌─────────────────────────────────────────────────────────────┐   │
│  │                  PostgreSQL 15 (AWS RDS)                      │   │
│  │                                                               │   │
│  │  Tables: users, events, categories, registrations,           │   │
│  │          notifications                                        │   │
│  └─────────────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────────────┘

External Services:
  ┌───────────────┐  ┌───────────────┐  ┌───────────────┐
  │  SendGrid     │  │ Google        │  │  Leaflet /    │
  │  (Email)      │  │ Calendar API  │  │  Google Maps  │
  └───────────────┘  └───────────────┘  └───────────────┘
```

## Component Responsibilities

| Component | Owner | Description |
|-----------|-------|-------------|
| Auth Module (FE + BE) | Member 1 | Login, signup, JWT management, role guards |
| Event Module (FE + BE) | Member 2 | Event CRUD, search, filters, detail pages |
| Tickets Module (FE + BE) | Member 3 | Registration, cancellation, attendee tracking |
| Admin Module (FE + BE) | Member 4 | Event approval, user management, notifications |
| Prisma ORM | Shared | Database schema, migrations, query interface |
| Email Service | Member 4 | SendGrid integration, email templates |
