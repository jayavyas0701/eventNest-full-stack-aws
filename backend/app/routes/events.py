"""Event routes — CRUD, search, and discovery."""
import re
from flask import Blueprint, jsonify, request
from flask_jwt_extended import jwt_required, get_jwt_identity, get_jwt

from app.utils.async_helper import get_db, run_async
from app.utils.validators import (
    validate_request,
    EventCreateSchema,
    EventUpdateSchema,
    EventSearchSchema,
)
from app.middleware.auth import organizer_or_admin_required
from app.services import email_service

events_bp = Blueprint("events", __name__)


def slugify(text: str) -> str:
    """Generate a URL-safe slug from text."""
    slug = text.lower().strip()
    slug = re.sub(r"[^\w\s-]", "", slug)
    slug = re.sub(r"[\s_]+", "-", slug)
    return slug[:100]


def serialize_event(event, include_organizer=False):
    """Convert a Prisma Event model to a JSON-serializable dict."""
    result = {
        "id": event.id,
        "title": event.title,
        "slug": event.slug,
        "description": event.description,
        "short_description": event.shortDescription,
        "image_url": event.imageUrl,
        "start_date": event.startDate.isoformat(),
        "end_date": event.endDate.isoformat(),
        "timezone": event.timezone,
        "venue_name": event.venueName,
        "venue_address": event.venueAddress,
        "city": event.city,
        "state": event.state,
        "latitude": event.latitude,
        "longitude": event.longitude,
        "is_online": event.isOnline,
        "online_url": event.onlineUrl,
        "capacity": event.capacity,
        "status": event.status,
        "ticket_type": event.ticketType,
        "ticket_price": event.ticketPrice,
        "category_id": event.categoryId,
        "organizer_id": event.organizerId,
        "created_at": event.createdAt.isoformat(),
    }
    if include_organizer and event.organizer:
        result["organizer"] = {
            "id": event.organizer.id,
            "first_name": event.organizer.firstName,
            "last_name": event.organizer.lastName,
            "avatar_url": event.organizer.avatarUrl,
        }
    if event.category:
        result["category"] = {
            "id": event.category.id,
            "name": event.category.name,
            "slug": event.category.slug,
        }
    return result


# ─── Public Endpoints ─────────────────────────────────────

@events_bp.route("", methods=["GET"])
def list_events():
    """Search and list approved events with filters and pagination."""
    schema = EventSearchSchema()
    params = schema.load(request.args.to_dict())

    db = get_db()
    page = params["page"]
    per_page = params["per_page"]
    skip = (page - 1) * per_page

    # Build where clause
    where = {"status": "APPROVED"}

    if params.get("q"):
        where["OR"] = [
            {"title": {"contains": params["q"], "mode": "insensitive"}},
            {"description": {"contains": params["q"], "mode": "insensitive"}},
        ]
    if params.get("category"):
        where["category"] = {"slug": params["category"]}
    if params.get("city"):
        where["city"] = {"contains": params["city"], "mode": "insensitive"}
    if params.get("is_online") is not None:
        where["isOnline"] = params["is_online"]
    if params.get("ticket_type"):
        where["ticketType"] = params["ticket_type"]

    # Date range
    date_filter = {}
    if params.get("start_after"):
        date_filter["gte"] = params["start_after"]
    if params.get("start_before"):
        date_filter["lte"] = params["start_before"]
    if date_filter:
        where["startDate"] = date_filter

    # Sort
    order = {params["sort_by"].replace("start_date", "startDate").replace("created_at", "createdAt"): "asc"}

    events = run_async(db.event.find_many(
        where=where,
        include={"organizer": True, "category": True},
        order=order,
        skip=skip,
        take=per_page,
    ))
    total = run_async(db.event.count(where=where))

    return jsonify({
        "events": [serialize_event(e, include_organizer=True) for e in events],
        "total": total,
        "page": page,
        "per_page": per_page,
        "total_pages": (total + per_page - 1) // per_page,
    }), 200


@events_bp.route("/<event_id>", methods=["GET"])
def get_event(event_id):
    """Get a single event by ID or slug."""
    db = get_db()

    # Try ID first, then slug
    event = run_async(db.event.find_first(
        where={"OR": [{"id": event_id}, {"slug": event_id}]},
        include={"organizer": True, "category": True},
    ))

    if not event:
        return jsonify({"error": "Not Found", "message": "Event not found"}), 404

    # Count registrations
    reg_count = run_async(db.registration.count(where={
        "eventId": event.id,
        "status": "CONFIRMED",
    }))

    result = serialize_event(event, include_organizer=True)
    result["registered_count"] = reg_count
    result["spots_remaining"] = event.capacity - reg_count

    return jsonify(result), 200


@events_bp.route("/categories", methods=["GET"])
def list_categories():
    """List all event categories."""
    db = get_db()
    categories = run_async(db.category.find_many(order={"name": "asc"}))
    return jsonify([{
        "id": c.id,
        "name": c.name,
        "slug": c.slug,
        "description": c.description,
    } for c in categories]), 200


# ─── Protected Endpoints (Organizer) ─────────────────────

@events_bp.route("", methods=["POST"])
@jwt_required()
@organizer_or_admin_required
@validate_request(EventCreateSchema)
def create_event(data):
    """Create a new event (organizer or admin)."""
    user_id = get_jwt_identity()
    db = get_db()

    # Generate unique slug
    base_slug = slugify(data["title"])
    slug = base_slug
    counter = 1
    while run_async(db.event.find_unique(where={"slug": slug})):
        slug = f"{base_slug}-{counter}"
        counter += 1

    event = run_async(db.event.create(
        data={
            "title": data["title"],
            "slug": slug,
            "description": data["description"],
            "shortDescription": data.get("short_description"),
            "imageUrl": data.get("image_url"),
            "startDate": data["start_date"],
            "endDate": data["end_date"],
            "timezone": data.get("timezone", "America/Los_Angeles"),
            "venueName": data.get("venue_name"),
            "venueAddress": data.get("venue_address"),
            "city": data.get("city"),
            "state": data.get("state"),
            "zipCode": data.get("zip_code"),
            "latitude": data.get("latitude"),
            "longitude": data.get("longitude"),
            "isOnline": data.get("is_online", False),
            "onlineUrl": data.get("online_url"),
            "capacity": data["capacity"],
            "ticketType": data.get("ticket_type", "FREE"),
            "ticketPrice": data.get("ticket_price", 0),
            "categoryId": data["category_id"],
            "organizerId": user_id,
            "status": "PENDING_APPROVAL",
        },
        include={"category": True},
    ))

    # Notify all admins about new pending event
    try:
        admins = run_async(db.user.find_many(where={"role": "ADMIN"}))
        organizer = run_async(db.user.find_unique(where={"id": user_id}))
        location = f"{event.venueName}, {event.city}" if not event.isOnline else "Online Event"
        for admin in admins:
            email_service.send_admin_new_event_notification(
                admin_email=admin.email,
                admin_name=admin.firstName,
                event_title=event.title,
                organizer_name=f"{organizer.firstName} {organizer.lastName}",
                organizer_email=organizer.email,
                event_date=event.startDate.strftime('%B %d, %Y at %I:%M %p'),
                event_location=location
            )
    except Exception:
        pass

    return jsonify({
        "message": "Event created and pending approval",
        "event": serialize_event(event),
    }), 201


@events_bp.route("/<event_id>", methods=["PUT"])
@jwt_required()
@validate_request(EventUpdateSchema)
def update_event(event_id, data):
    """Update an event (owner or admin only)."""
    user_id = get_jwt_identity()
    claims = get_jwt()
    db = get_db()

    event = run_async(db.event.find_unique(where={"id": event_id}))
    if not event:
        return jsonify({"error": "Not Found", "message": "Event not found"}), 404

    if event.organizerId != user_id and claims.get("role") != "ADMIN":
        return jsonify({"error": "Forbidden", "message": "Not your event"}), 403

    # Map snake_case input to camelCase Prisma fields
    field_map = {
        "title": "title", "description": "description",
        "short_description": "shortDescription", "image_url": "imageUrl",
        "start_date": "startDate", "end_date": "endDate",
        "timezone": "timezone", "venue_name": "venueName",
        "venue_address": "venueAddress", "city": "city",
        "state": "state", "zip_code": "zipCode",
        "latitude": "latitude", "longitude": "longitude",
        "is_online": "isOnline", "online_url": "onlineUrl",
        "capacity": "capacity", "category_id": "categoryId",
        "ticket_type": "ticketType", "ticket_price": "ticketPrice",
    }
    update_data = {}
    for snake, camel in field_map.items():
        if snake in data and data[snake] is not None:
            update_data[camel] = data[snake]

    updated = run_async(db.event.update(
        where={"id": event_id},
        data=update_data,
        include={"category": True},
    ))

    # Notify confirmed attendees about event update
    try:
        registrations = run_async(db.registration.find_many(
            where={"eventId": event_id, "status": "CONFIRMED"},
            include={"user": True}
        ))
        if registrations:
            location = f"{updated.venueName}, {updated.city}" if not updated.isOnline else "Online Event"
            email_service.send_event_update_to_attendees(
                attendees=[{"email": r.user.email, "first_name": r.user.firstName} for r in registrations],
                event_title=updated.title,
                event_date=updated.startDate.strftime('%B %d, %Y at %I:%M %p'),
                event_location=location,
                changes_summary="Event details have been updated by the organizer. Please check the latest information."
            )
            for r in registrations:
                run_async(db.notification.create(data={
                    "userId": r.userId,
                    "eventId": event_id,
                    "type": "REMINDER",
                    "subject": f"Event updated: {updated.title}",
                    "body": "The event details have been updated. Please check the latest information.",
                }))
    except Exception:
        pass

    return jsonify({"message": "Event updated", "event": serialize_event(updated)}), 200


@events_bp.route("/<event_id>", methods=["DELETE"])
@jwt_required()
def delete_event(event_id):
    """Cancel / delete an event (owner or admin only)."""
    user_id = get_jwt_identity()
    claims = get_jwt()
    db = get_db()

    event = run_async(db.event.find_unique(where={"id": event_id}))
    if not event:
        return jsonify({"error": "Not Found", "message": "Event not found"}), 404

    if event.organizerId != user_id and claims.get("role") != "ADMIN":
        return jsonify({"error": "Forbidden", "message": "Not your event"}), 403

    registrations = run_async(db.registration.find_many(
        where={
            "eventId": event_id,
            "status": "CONFIRMED"
        },
        include={"user": True},
    ))

    for reg in registrations:
        run_async(db.registration.update(
            where={"id": reg.id},
            data={"status": "CANCELLED"}
        ))
        try:
            organizer = run_async(db.user.find_unique(where={"id": event.organizerId}))
            email_service.send_event_cancellation(
                user_email=reg.user.email,
                user_name=reg.user.firstName,
                event_title=event.title,
                event_date=event.startDate.strftime('%B %d, %Y at %I:%M %p'),
                organizer_name=f"{organizer.firstName} {organizer.lastName}" if organizer else "The Organizer"
            )
        except Exception:
            pass
        run_async(db.notification.create(
            data={
                "userId": reg.userId,
                "eventId": event_id,
                "type": "CANCELLATION",
                "subject": f"Event cancelled: {event.title}",
                "body": f"We're sorry, {event.title} has been cancelled by the organizer.",
                "isRead": False
            }
        ))
    run_async(db.registration.delete_many(where={"eventId": event_id}))
    run_async(db.event.delete(where={"id": event_id}))

    return jsonify({"message": "Event deleted successfully"}), 200


# ─── Organizer Dashboard ─────────────────────────────────

@events_bp.route("/my-events", methods=["GET"])
@jwt_required()
@organizer_or_admin_required
def my_events():
    """List events created by the current organizer."""
    user_id = get_jwt_identity()
    db = get_db()

    events = run_async(db.event.find_many(
        where={"organizerId": user_id},
        include={"category": True},
        order={"createdAt": "desc"},
    ))

    return jsonify({
        "events": [serialize_event(e) for e in events],
        "total": len(events),
    }), 200


@events_bp.route("/<event_id>/attendees", methods=["GET"])
@jwt_required()
@organizer_or_admin_required
def get_attendees(event_id):
    """Get attendee list for an event (organizer/admin)."""
    user_id = get_jwt_identity()
    claims = get_jwt()
    db = get_db()

    event = run_async(db.event.find_unique(where={"id": event_id}))
    if not event:
        return jsonify({"error": "Not Found", "message": "Event not found"}), 404

    if event.organizerId != user_id and claims.get("role") != "ADMIN":
        return jsonify({"error": "Forbidden", "message": "Not your event"}), 403

    registrations = run_async(db.registration.find_many(
        where={"eventId": event_id},
        include={"user": True},
        order={"createdAt": "asc"},
    ))

    return jsonify({
        "attendees": [{
            "registration_id": r.id,
            "user_id": r.user.id,
            "email": r.user.email,
            "first_name": r.user.firstName,
            "last_name": r.user.lastName,
            "ticket_count": r.ticketCount,
            "status": r.status,
            "registered_at": r.createdAt.isoformat(),
        } for r in registrations],
        "total": len(registrations),
    }), 200
