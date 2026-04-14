"""User profile routes."""
from flask import Blueprint, jsonify, request
from flask_jwt_extended import jwt_required, get_jwt_identity

from app.utils.async_helper import get_db, run_async

users_bp = Blueprint("users", __name__)


@users_bp.route("/profile", methods=["PUT"])
@jwt_required()
def update_profile():
    """Update current user's profile."""
    user_id = get_jwt_identity()
    db = get_db()
    body = request.get_json(silent=True) or {}

    allowed_fields = {"first_name": "firstName", "last_name": "lastName", "bio": "bio", "avatar_url": "avatarUrl"}
    update_data = {}
    for snake, camel in allowed_fields.items():
        if snake in body:
            update_data[camel] = body[snake]

    if not update_data:
        return jsonify({"error": "Bad Request", "message": "No fields to update"}), 400

    user = run_async(db.user.update(where={"id": user_id}, data=update_data))

    return jsonify({
        "message": "Profile updated",
        "user": {
            "id": user.id,
            "email": user.email,
            "first_name": user.firstName,
            "last_name": user.lastName,
            "bio": user.bio,
            "avatar_url": user.avatarUrl,
            "role": user.role,
        }
    }), 200


@users_bp.route("/<user_id>/public", methods=["GET"])
def get_public_profile(user_id):
    """Get a user's public profile (for organizer pages)."""
    db = get_db()
    user = run_async(db.user.find_unique(where={"id": user_id}))
    if not user or not user.isActive:
        return jsonify({"error": "Not Found", "message": "User not found"}), 404

    result = {
        "id": user.id,
        "first_name": user.firstName,
        "last_name": user.lastName,
        "bio": user.bio,
        "avatar_url": user.avatarUrl,
        "role": user.role,
    }

    # If organizer, include their event count
    if user.role == "ORGANIZER":
        event_count = run_async(db.event.count(where={
            "organizerId": user.id,
            "status": "APPROVED",
        }))
        result["event_count"] = event_count

    return jsonify(result), 200
