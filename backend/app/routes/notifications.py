"""Notification routes — list and mark-read."""
from flask import Blueprint, jsonify
from flask_jwt_extended import jwt_required, get_jwt_identity

from app.utils.async_helper import get_db, run_async
from app.services import email_service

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


@notifications_bp.route("/events/<event_id>/remind", methods=["POST"])
@jwt_required()
def send_reminders(event_id):
    """Organizer triggers reminder notifications for all confirmed attendees."""
    user_id = get_jwt_identity()
    db = get_db()

    # Verify organizer owns this event
    event = run_async(db.event.find_unique(where={"id": event_id}))
    if not event:
        return jsonify({"error": "Not Found"}), 404
    if event.organizerId != user_id:
        return jsonify({"error": "Forbidden", 
                        "message": "Only the organizer can send reminders"}), 403

    # Get all confirmed registrations with user data
    registrations = run_async(db.registration.find_many(
        where={"eventId": event_id, "status": "CONFIRMED"},
        include={"user": True},
    ))

    sent_count = 0
    for reg in registrations:
        # Create in-app notification
        run_async(db.notification.create(data={
            "userId": reg.userId,
            "eventId": event_id,
            "type": "REMINDER",
            "subject": f"Reminder: {event.title} is coming up!",
            "body": (
                f"Don't forget! {event.title} starts on "
                f"{event.startDate.strftime('%B %d, %Y at %I:%M %p')}."
            ),
        }))
        # Send email (non-blocking)
        try:
            email_service.send_event_reminder(
            user_email=reg.user.email,
            user_name=reg.user.firstName,
            event_title=event.title,
            event_date=event.startDate.strftime('%B %d, %Y at %I:%M %p'),
            event_location=f"{event.venueName}, {event.city}" if not event.isOnline else "Online Event",
            ticket_code=f"EVN-{reg.id[:8].upper()}"
            )
        except Exception:
            pass
        sent_count += 1

    return jsonify({
        "message": f"Reminders sent to {sent_count} attendees"
    }), 200
