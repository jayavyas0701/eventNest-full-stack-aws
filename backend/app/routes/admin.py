"""Admin routes — event moderation and user management."""
from flask import Blueprint, jsonify
from flask_jwt_extended import jwt_required, get_jwt_identity

from app.utils.async_helper import get_db, run_async
from app.middleware.auth import admin_required
from app.utils.validators import (
    AdminUserQuerySchema,
    RejectEventSchema,
    validate_query,
    validate_request,
)
from app.services import email_service

admin_bp = Blueprint("admin", __name__)


@admin_bp.route("/events/pending", methods=["GET"])
@jwt_required()
@admin_required
def pending_events():
    """List all events awaiting approval."""
    db = get_db()
    events = run_async(db.event.find_many(
        where={"status": "PENDING_APPROVAL"},
        include={"organizer": True, "category": True},
        order={"createdAt": "asc"},
    ))
    return jsonify({
        "events": [{
            "id": e.id,
            "title": e.title,
            "status": e.status,
            "organizer": {
                "id": e.organizer.id,
                "email": e.organizer.email,
                "first_name": e.organizer.firstName,
                "last_name": e.organizer.lastName,
            },
            "category": {"name": e.category.name} if e.category else None,
            "start_date": e.startDate.isoformat(),
            "created_at": e.createdAt.isoformat(),
        } for e in events],
        "total": len(events),
    }), 200


@admin_bp.route("/events/<event_id>/approve", methods=["POST"])
@jwt_required()
@admin_required
def approve_event(event_id):
    """Approve a pending event."""
    db = get_db()
    event = run_async(db.event.find_unique(where={"id": event_id}))
    if not event:
        return jsonify({"error": "Not Found", "message": "Event not found"}), 404
    if event.status != "PENDING_APPROVAL":
        return jsonify({"error": "Bad Request", "message": f"Event status is '{event.status}', not PENDING_APPROVAL"}), 400

    updated = run_async(db.event.update(where={"id": event_id}, data={"status": "APPROVED"}))

    organizer = run_async(db.user.find_unique(where={"id": event.organizerId}))
    if organizer:
        try:
            email_service.send_event_approval_notification(
                organizer_email=organizer.email,
                organizer_name=organizer.firstName,
                event_title=event.title,
                approved=True
            )
        except Exception:
            pass
    run_async(db.notification.create(data={
        "userId": event.organizerId,
        "eventId": event_id,
        "type": "APPROVAL",
        "subject": f"Your event was approved: {event.title}",
        "body": "Congratulations! Your event is now live and accepting registrations.",
    }))

    return jsonify({
        "message": "Event approved",
        "event": {"id": updated.id, "title": updated.title, "status": updated.status},
    }), 200


@admin_bp.route("/events/<event_id>/reject", methods=["POST"])
@jwt_required()
@admin_required
@validate_request(RejectEventSchema)
def reject_event(event_id, data):
    """Reject a pending event."""
    db = get_db()
    reason = data["reason"].strip() or "No reason provided"

    event = run_async(db.event.find_unique(where={"id": event_id}))
    if not event:
        return jsonify({"error": "Not Found", "message": "Event not found"}), 404
    if event.status not in ("PENDING_APPROVAL", "APPROVED"):
        return jsonify({"error": "Bad Request", "message": f"Event status is '{event.status}', cannot reject"}), 400

    updated = run_async(db.event.update(where={"id": event_id}, data={"status": "REJECTED"}))

    organizer = run_async(db.user.find_unique(where={"id": event.organizerId}))
    if organizer:
        try:
            email_service.send_event_approval_notification(
                organizer_email=organizer.email,
                organizer_name=organizer.firstName,
                event_title=event.title,
                approved=False,
                reason=reason
            )
        except Exception:
            pass
    run_async(db.notification.create(data={
        "userId": event.organizerId,
        "eventId": event_id,
        "type": "REJECTION",
        "subject": f"Your event was not approved: {event.title}",
        "body": f"Reason: {reason}",
    }))

    return jsonify({
        "message": "Event rejected",
        "reason": reason,
        "event": {"id": updated.id, "title": updated.title, "status": updated.status},
    }), 200


@admin_bp.route("/users", methods=["GET"])
@jwt_required()
@admin_required
@validate_query(AdminUserQuerySchema)
def list_users(params):
    """List all users (admin)."""
    db = get_db()
    page = params["page"]
    per_page = params["per_page"]
    skip = (page - 1) * per_page
    where = {}
    if params.get("role"):
        where["role"] = params["role"]
    if params.get("is_active") is not None:
        where["isActive"] = params["is_active"]

    users = run_async(db.user.find_many(
        where=where,
        order={"createdAt": "desc"},
        skip=skip,
        take=per_page,
    ))
    total = run_async(db.user.count(where=where))

    return jsonify({
        "users": [{
            "id": u.id,
            "email": u.email,
            "first_name": u.firstName,
            "last_name": u.lastName,
            "role": u.role,
            "is_active": u.isActive,
            "created_at": u.createdAt.isoformat(),
        } for u in users],
        "total": total,
        "page": page,
        "per_page": per_page,
    }), 200


@admin_bp.route("/users/<user_id>/deactivate", methods=["POST"])
@jwt_required()
@admin_required
def deactivate_user(user_id):
    """Deactivate a user account."""
    current_user_id = get_jwt_identity()
    db = get_db()
    user = run_async(db.user.find_unique(where={"id": user_id}))
    if not user:
        return jsonify({"error": "Not Found", "message": "User not found"}), 404
    if user.id == current_user_id:
        return jsonify({"error": "Bad Request", "message": "Admins cannot deactivate their own account"}), 400
    if user.role == "ADMIN":
        return jsonify({"error": "Forbidden", "message": "Admin accounts cannot be deactivated from this screen"}), 403
    if not user.isActive:
        return jsonify({"error": "Bad Request", "message": "User is already inactive"}), 400

    run_async(db.user.update(where={"id": user_id}, data={"isActive": False}))
    return jsonify({"message": "User deactivated"}), 200
