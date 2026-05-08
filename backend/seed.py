"""Seed the database with mock data for development."""
import asyncio
from datetime import datetime, timedelta
import bcrypt
from prisma import Prisma


async def seed():
    db = Prisma()
    await db.connect()

    print("🌱 Seeding database...")

    # ─── Categories ──────────────────────────────────────
    categories_data = [
        {"name": "Technology", "slug": "technology", "description": "Tech conferences, hackathons, and workshops"},
        {"name": "Music", "slug": "music", "description": "Concerts, festivals, and live performances"},
        {"name": "Business", "slug": "business", "description": "Networking, seminars, and professional development"},
        {"name": "Sports & Fitness", "slug": "sports-fitness", "description": "Sporting events, marathons, and fitness classes"},
        {"name": "Food & Drink", "slug": "food-drink", "description": "Food festivals, tastings, and cooking classes"},
        {"name": "Arts & Culture", "slug": "arts-culture", "description": "Art shows, theater, and cultural events"},
        {"name": "Education", "slug": "education", "description": "Workshops, lectures, and training sessions"},
        {"name": "Community", "slug": "community", "description": "Local meetups, volunteer events, and community gatherings"},
    ]

    categories = {}
    for cat in categories_data:
        c = await db.category.upsert(
            where={"slug": cat["slug"]},
            data={"create": cat, "update": cat},
        )
        categories[cat["slug"]] = c
        print(f"  ✓ Category: {c.name}")

    # ─── Users ───────────────────────────────────────────
    pw_hash = bcrypt.hashpw("password123".encode(), bcrypt.gensalt()).decode()

    users_data = [
        {"email": "admin@eventnest.com", "firstName": "Admin", "lastName": "User", "role": "ADMIN", "passwordHash": pw_hash},
        {"email": "organizer1@eventnest.com", "firstName": "Alice", "lastName": "Johnson", "role": "ORGANIZER", "passwordHash": pw_hash, "bio": "Event organizer specializing in tech conferences."},
        {"email": "organizer2@eventnest.com", "firstName": "Bob", "lastName": "Smith", "role": "ORGANIZER", "passwordHash": pw_hash, "bio": "Community event planner and food enthusiast."},
        {"email": "attendee1@eventnest.com", "firstName": "Charlie", "lastName": "Brown", "role": "ATTENDEE", "passwordHash": pw_hash},
        {"email": "attendee2@eventnest.com", "firstName": "Diana", "lastName": "Ross", "role": "ATTENDEE", "passwordHash": pw_hash},
        {"email": "attendee3@eventnest.com", "firstName": "Eve", "lastName": "Martinez", "role": "ATTENDEE", "passwordHash": pw_hash},
    ]

    users = {}
    for u in users_data:
        user = await db.user.upsert(
            where={"email": u["email"]},
            data={"create": u, "update": u},
        )
        users[u["email"]] = user
        print(f"  ✓ User: {user.email} ({user.role})")

    # ─── Events ──────────────────────────────────────────
    now = datetime.utcnow()
    organizer1 = users["organizer1@eventnest.com"]
    organizer2 = users["organizer2@eventnest.com"]

    events_data = [
        {
            "title": "AI & Machine Learning Summit 2026",
            "slug": "ai-ml-summit-2026",
            "description": "Join industry leaders for a deep dive into AI trends, LLM applications, and the future of machine learning. Features keynote speakers from top tech companies.",
            "shortDescription": "A premier AI/ML conference for developers and researchers.",
            "imageUrl": "https://images.unsplash.com/photo-1505373877841-8d25f7d46678?w=1200&q=80",
            "startDate": now + timedelta(days=30),
            "endDate": now + timedelta(days=30, hours=8),
            "venueName": "San Jose Convention Center",
            "venueAddress": "150 W San Carlos St",
            "city": "San Jose",
            "state": "CA",
            "zipCode": "95113",
            "latitude": 37.3302,
            "longitude": -121.8889,
            "capacity": 500,
            "status": "APPROVED",
            "ticketType": "FREE",
            "organizerId": organizer1.id,
            "categoryId": categories["technology"].id,
        },
        {
            "title": "Startup Pitch Night",
            "slug": "startup-pitch-night",
            "description": "Watch 10 hot startups pitch to a panel of VCs. Networking reception follows. Great opportunity to meet founders and investors.",
            "shortDescription": "10 startups. 5 minutes each. Real VC feedback.",
            "imageUrl": "https://images.unsplash.com/photo-1591115765373-5207764f72e7?w=1200&q=80",
            "startDate": now + timedelta(days=14),
            "endDate": now + timedelta(days=14, hours=3),
            "venueName": "WeWork Golden Gate",
            "venueAddress": "600 California St",
            "city": "San Francisco",
            "state": "CA",
            "zipCode": "94108",
            "latitude": 37.7924,
            "longitude": -122.4058,
            "capacity": 150,
            "status": "APPROVED",
            "ticketType": "FREE",
            "organizerId": organizer1.id,
            "categoryId": categories["business"].id,
        },
        {
            "title": "Bay Area Food & Wine Festival",
            "slug": "bay-area-food-wine-festival",
            "description": "Sample dishes from 30+ local restaurants, paired with wines from Napa and Sonoma. Live cooking demos throughout the day.",
            "shortDescription": "30+ restaurants, live cooking demos, wine tastings.",
            "imageUrl": "https://images.unsplash.com/photo-1414235077428-338989a2e8c0?w=1200&q=80",
            "startDate": now + timedelta(days=45),
            "endDate": now + timedelta(days=45, hours=6),
            "venueName": "Jack London Square",
            "venueAddress": "472 Water St",
            "city": "Oakland",
            "state": "CA",
            "zipCode": "94607",
            "latitude": 37.7955,
            "longitude": -122.2789,
            "capacity": 1000,
            "status": "APPROVED",
            "ticketType": "PAID",
            "ticketPrice": 45.0,
            "organizerId": organizer2.id,
            "categoryId": categories["food-drink"].id,
        },
        {
            "title": "Remote Work Best Practices Webinar",
            "slug": "remote-work-webinar",
            "description": "Learn strategies for productivity, team communication, and work-life balance in remote settings. Panel discussion with remote-first company leaders.",
            "shortDescription": "Productivity tips for distributed teams.",
            "imageUrl": "https://images.unsplash.com/photo-1593642632559-0c6d3fc62b89?w=1200&q=80",
            "startDate": now + timedelta(days=7),
            "endDate": now + timedelta(days=7, hours=2),
            "isOnline": True,
            "onlineUrl": "https://zoom.us/j/example",
            "capacity": 300,
            "status": "APPROVED",
            "ticketType": "FREE",
            "organizerId": organizer1.id,
            "categoryId": categories["business"].id,
        },
        {
            "title": "Community Park Cleanup Day",
            "slug": "park-cleanup-day",
            "description": "Help us beautify Central Park! Gloves and bags provided. Coffee and donuts for all volunteers. Great for families.",
            "shortDescription": "Volunteer to keep our parks beautiful.",
            "imageUrl": "https://images.unsplash.com/photo-1532635241-17e820acc59f?w=1200&q=80",
            "startDate": now + timedelta(days=10),
            "endDate": now + timedelta(days=10, hours=4),
            "venueName": "Central Park Fremont",
            "venueAddress": "40204 Paseo Padre Pkwy",
            "city": "Fremont",
            "state": "CA",
            "zipCode": "94538",
            "latitude": 37.5522,
            "longitude": -121.9811,
            "capacity": 100,
            "status": "APPROVED",
            "ticketType": "FREE",
            "organizerId": organizer2.id,
            "categoryId": categories["community"].id,
        },
        {
            "title": "Introduction to Watercolor Painting",
            "slug": "intro-watercolor-painting",
            "description": "A beginner-friendly watercolor workshop. All materials provided. Learn color mixing, brush techniques, and complete your first painting.",
            "shortDescription": "Beginner watercolor workshop — all materials included.",
            "imageUrl": "https://images.unsplash.com/photo-1513364776144-60967b0f800f?w=1200&q=80",
            "startDate": now + timedelta(days=20),
            "endDate": now + timedelta(days=20, hours=3),
            "venueName": "Fremont Art Studio",
            "venueAddress": "37453 Fremont Blvd",
            "city": "Fremont",
            "state": "CA",
            "zipCode": "94536",
            "latitude": 37.5485,
            "longitude": -121.9886,
            "capacity": 25,
            "status": "PENDING_APPROVAL",
            "ticketType": "PAID",
            "ticketPrice": 30.0,
            "organizerId": organizer2.id,
            "categoryId": categories["arts-culture"].id,
        },
    ]

    for e in events_data:
        event = await db.event.upsert(
            where={"slug": e["slug"]},
            data={"create": e, "update": e},
        )
        print(f"  ✓ Event: {event.title} [{event.status}]")

    # ─── Sample Registrations ────────────────────────────
    approved_events = await db.event.find_many(where={"status": "APPROVED"}, take=3)
    attendees = [users["attendee1@eventnest.com"], users["attendee2@eventnest.com"], users["attendee3@eventnest.com"]]

    for i, event in enumerate(approved_events):
        for j, attendee in enumerate(attendees[:i + 2]):  # vary the count
            try:
                await db.registration.create(data={
                    "userId": attendee.id,
                    "eventId": event.id,
                    "status": "CONFIRMED",
                    "ticketCount": 1,
                    "totalPrice": event.ticketPrice,
                })
                print(f"  ✓ Registration: {attendee.firstName} → {event.title}")
            except Exception:
                pass  # skip duplicates on re-run

    print("\n✅ Seed complete!")
    print("\n📋 Test accounts (password: password123):")
    print("   Admin:     admin@eventnest.com")
    print("   Organizer: organizer1@eventnest.com")
    print("   Attendee:  attendee1@eventnest.com")

    await db.disconnect()


if __name__ == "__main__":
    asyncio.run(seed())
