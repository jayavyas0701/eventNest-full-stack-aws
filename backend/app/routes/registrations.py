"""Registration / Ticketing routes."""
from flask import Blueprint, jsonify
from flask_jwt_extended import jwt_required, get_jwt_identity

from app.utils.async_helper import get_db, run_async
from app.utils.validators import validate_request, RegistrationSchema
from app.services import email_service

registrations_bp = Blueprint("registrations", __name__)


def ticket_code(registration_id: str) -> str:
    """Create a short demo-friendly ticket code from the registration id."""
    return f"EVN-{registration_id[:8].upper()}"


@registrations_bp.route("", methods=["POST"])
@jwt_required()
@validate_request(RegistrationSchema)
def register_for_event(data):
    """Register / book tickets for an event."""
    user_id = get_jwt_identity()
    db = get_db()

    # Validate event
    event = run_async(db.event.find_unique(where={"id": data["event_id"]}))
    if not event:
        return jsonify({"error": "Not Found", "message": "Event not found"}), 404
    if event.status != "APPROVED":
        return jsonify({"error": "Bad Request", "message": "Event is not open for registration"}), 400

    # Check capacity
    confirmed_count = run_async(db.registration.count(where={
        "eventId": event.id,
        "status": "CONFIRMED",
    }))
    if confirmed_count + data["ticket_count"] > event.capacity:
        return jsonify({"error": "Bad Request", "message": "Not enough spots available"}), 400

    # Check for existing registration
    existing = run_async(db.registration.find_first(where={
        "userId": user_id,
        "eventId": event.id,
    }))
    if existing and existing.status == "CONFIRMED":
        return jsonify({"error": "Conflict", "message": "Already registered for this event"}), 409

    # Calculate price (mock payment)
    total_price = event.ticketPrice * data["ticket_count"]

    # Create or re-activate registration
    if existing:
        reg = run_async(db.registration.update(
            where={"id": existing.id},
            data={
                "status": "CONFIRMED",
                "ticketCount": data["ticket_count"],
                "totalPrice": total_price,
            },
        ))
    else:
        reg = run_async(db.registration.create(data={
            "userId": user_id,
            "eventId": event.id,
            "ticketCount": data["ticket_count"],
            "totalPrice": total_price,
            "status": "CONFIRMED",
        }))

    user_obj = run_async(db.user.find_unique(where={"id": user_id}))
    try:
        email_service.send_registration_confirmation(
            user_email=user_obj.email,
            user_name=user_obj.firstName,
            event_title=event.title,
            event_date=event.startDate.strftime('%B %d, %Y at %I:%M %p'),
            event_location=f"{event.venueName}, {event.city}" if not event.isOnline else "Online Event",
            ticket_code=ticket_code(reg.id),
            ticket_count=reg.ticketCount,
            total_price=reg.totalPrice
        )
    except Exception:
        pass  # Email failure must never break registration

    run_async(db.notification.create(data={
        "userId": user_id,
        "eventId": event.id,
        "type": "CONFIRMATION",
        "subject": f"Registration confirmed: {event.title}",
        "body": (
            f"You're registered! Ticket code: {ticket_code(reg.id)}. "
            f"Tickets: {reg.ticketCount}."
        ),
    }))

    return jsonify({
        "message": "Registration successful",
        "registration": {
            "id": reg.id,
            "ticket_code": ticket_code(reg.id),
            "event_id": reg.eventId,
            "ticket_count": reg.ticketCount,
            "total_price": reg.totalPrice,
            "status": reg.status,
        }
    }), 201


@registrations_bp.route("/<registration_id>", methods=["DELETE"])
@jwt_required()
def cancel_registration(registration_id):
    """Cancel a registration."""
    user_id = get_jwt_identity()
    db = get_db()

    reg = run_async(db.registration.find_unique(where={"id": registration_id}))
    if not reg:
        return jsonify({"error": "Not Found", "message": "Registration not found"}), 404
    if reg.userId != user_id:
        return jsonify({"error": "Forbidden", "message": "Not your registration"}), 403
    if reg.status == "CANCELLED":
        return jsonify({"error": "Bad Request", "message": "Already cancelled"}), 400

    run_async(db.registration.update(
        where={"id": registration_id},
        data={"status": "CANCELLED"},
    ))

    return jsonify({"message": "Registration cancelled"}), 200


@registrations_bp.route("/my-tickets", methods=["GET"])
@jwt_required()
def my_tickets():
    """List the current user's registrations / tickets."""
    user_id = get_jwt_identity()
    db = get_db()

    registrations = run_async(db.registration.find_many(
        where={"userId": user_id},
        include={"event": {"include": {"category": True}}},
        order={"createdAt": "desc"},
    ))

    return jsonify({
        "tickets": [{
            "registration_id": r.id,
            "ticket_code": ticket_code(r.id),
            "status": r.status,
            "ticket_count": r.ticketCount,
            "total_price": r.totalPrice,
            "registered_at": r.createdAt.isoformat(),
            "event": {
                "id": r.event.id,
                "title": r.event.title,
                "slug": r.event.slug,
                "start_date": r.event.startDate.isoformat(),
                "end_date": r.event.endDate.isoformat(),
                "venue_name": r.event.venueName,
                "city": r.event.city,
                "is_online": r.event.isOnline,
                "image_url": r.event.imageUrl,
                "category": {
                    "name": r.event.category.name if r.event.category else None,
                },
            },
        } for r in registrations],
    }), 200
