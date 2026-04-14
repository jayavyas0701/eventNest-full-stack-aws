"""Notification routes — list and mark-read."""
from flask import Blueprint, jsonify
from flask_jwt_extended import jwt_required, get_jwt_identity

from app.utils.async_helper import get_db, run_async

notifications_bp = Blueprint("notifications", __name__)


@notifications_bp.route("", methods=["GET"])
@jwt_required()
def list_notifications():
    """List notifications for the current user."""
    user_id = get_jwt_identity()
    db = get_db()

    notifications = run_async(db.notification.find_many(
        where={"userId": user_id},
        order={"sentAt": "desc"},
        take=50,
    ))

    unread_count = run_async(db.notification.count(where={"userId": user_id, "isRead": False}))

    return jsonify({
        "notifications": [{
            "id": n.id,
            "type": n.type,
            "subject": n.subject,
            "body": n.body,
            "is_read": n.isRead,
            "event_id": n.eventId,
            "sent_at": n.sentAt.isoformat(),
        } for n in notifications],
        "unread_count": unread_count,
    }), 200


@notifications_bp.route("/<notification_id>/read", methods=["POST"])
@jwt_required()
def mark_read(notification_id):
    """Mark a notification as read."""
    user_id = get_jwt_identity()
    db = get_db()

    notif = run_async(db.notification.find_unique(where={"id": notification_id}))
    if not notif or notif.userId != user_id:
        return jsonify({"error": "Not Found"}), 404

    run_async(db.notification.update(where={"id": notification_id}, data={"isRead": True}))
    return jsonify({"message": "Marked as read"}), 200


@notifications_bp.route("/read-all", methods=["POST"])
@jwt_required()
def mark_all_read():
    """Mark all notifications as read."""
    user_id = get_jwt_identity()
    db = get_db()

    run_async(db.notification.update_many(
        where={"userId": user_id, "isRead": False},
        data={"isRead": True},
    ))
    return jsonify({"message": "All notifications marked as read"}), 200
