"""Admin routes — event moderation and user management."""
from flask import Blueprint, jsonify, request
from flask_jwt_extended import jwt_required

from app.utils.async_helper import get_db, run_async
from app.middleware.auth import admin_required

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

    run_async(db.event.update(where={"id": event_id}, data={"status": "APPROVED"}))

    # TODO: Send approval notification to organizer

    return jsonify({"message": "Event approved"}), 200


@admin_bp.route("/events/<event_id>/reject", methods=["POST"])
@jwt_required()
@admin_required
def reject_event(event_id):
    """Reject a pending event."""
    db = get_db()
    body = request.get_json(silent=True) or {}
    reason = body.get("reason", "No reason provided")

    event = run_async(db.event.find_unique(where={"id": event_id}))
    if not event:
        return jsonify({"error": "Not Found", "message": "Event not found"}), 404

    run_async(db.event.update(where={"id": event_id}, data={"status": "REJECTED"}))

    # TODO: Send rejection notification with reason to organizer

    return jsonify({"message": "Event rejected", "reason": reason}), 200


@admin_bp.route("/users", methods=["GET"])
@jwt_required()
@admin_required
def list_users():
    """List all users (admin)."""
    db = get_db()
    page = int(request.args.get("page", 1))
    per_page = int(request.args.get("per_page", 20))
    skip = (page - 1) * per_page

    users = run_async(db.user.find_many(
        order={"createdAt": "desc"},
        skip=skip,
        take=per_page,
    ))
    total = run_async(db.user.count())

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
    db = get_db()
    user = run_async(db.user.find_unique(where={"id": user_id}))
    if not user:
        return jsonify({"error": "Not Found", "message": "User not found"}), 404

    run_async(db.user.update(where={"id": user_id}, data={"isActive": False}))
    return jsonify({"message": "User deactivated"}), 200
