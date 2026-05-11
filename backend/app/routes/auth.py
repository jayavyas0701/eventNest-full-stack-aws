"""Authentication routes — signup, login, token refresh, current user."""
from flask import Blueprint, jsonify
from flask_jwt_extended import (
    create_access_token,
    create_refresh_token,
    get_jwt_identity,
    get_jwt,
    jwt_required,
)
import bcrypt

from app.utils.async_helper import get_db, run_async
from app.utils.validators import validate_request, SignupSchema, LoginSchema

auth_bp = Blueprint("auth", __name__)


@auth_bp.route("/signup", methods=["POST"])
@validate_request(SignupSchema)
def signup(data):
    """Register a new user."""
    db = get_db()

    # Check if email already exists
    existing = run_async(db.user.find_unique(where={"email": data["email"]}))
    if existing and existing.isActive:
        return jsonify({"error": "Conflict", "message": "Email already registered"}), 409

    pw_hash = bcrypt.hashpw(data["password"].encode("utf-8"), bcrypt.gensalt()).decode("utf-8")

    if existing:
        # Same email but deactivated — reactivate and apply new signup details / password
        user = run_async(db.user.update(
            where={"id": existing.id},
            data={
                "passwordHash": pw_hash,
                "firstName": data["first_name"],
                "lastName": data["last_name"],
                "role": data.get("role", "ATTENDEE"),
                "isActive": True,
            },
        ))
        message = "Account reactivated successfully"
    else:
        user = run_async(db.user.create(data={
            "email": data["email"],
            "passwordHash": pw_hash,
            "firstName": data["first_name"],
            "lastName": data["last_name"],
            "role": data.get("role", "ATTENDEE"),
        }))
        message = "User created successfully"

    return jsonify({
        "message": message,
        "user": {
            "id": user.id,
            "email": user.email,
            "first_name": user.firstName,
            "last_name": user.lastName,
            "role": user.role,
        }
    }), 201


@auth_bp.route("/login", methods=["POST"])
@validate_request(LoginSchema)
def login(data):
    """Authenticate user and return JWT tokens."""
    db = get_db()
    user = run_async(db.user.find_unique(where={"email": data["email"]}))

    if not user or not bcrypt.checkpw(data["password"].encode("utf-8"), user.passwordHash.encode("utf-8")):
        return jsonify({"error": "Unauthorized", "message": "Invalid email or password"}), 401

    if not user.isActive:
        return jsonify({"error": "Forbidden", "message": "Account is deactivated"}), 403

    additional_claims = {"role": user.role, "email": user.email}
    access_token = create_access_token(identity=user.id, additional_claims=additional_claims)
    refresh_token = create_refresh_token(identity=user.id, additional_claims=additional_claims)

    return jsonify({
        "access_token": access_token,
        "refresh_token": refresh_token,
        "user": {
            "id": user.id,
            "email": user.email,
            "first_name": user.firstName,
            "last_name": user.lastName,
            "role": user.role,
            "avatar_url": user.avatarUrl,
        }
    }), 200


@auth_bp.route("/refresh", methods=["POST"])
@jwt_required(refresh=True)
def refresh():
    """Get a new access token using refresh token."""
    identity = get_jwt_identity()
    claims = get_jwt()
    access_token = create_access_token(
        identity=identity,
        additional_claims={"role": claims.get("role"), "email": claims.get("email")},
    )
    return jsonify({"access_token": access_token}), 200


@auth_bp.route("/me", methods=["GET"])
@jwt_required()
def get_current_user():
    """Return current authenticated user's profile."""
    user_id = get_jwt_identity()
    db = get_db()
    user = run_async(db.user.find_unique(where={"id": user_id}))

    if not user:
        return jsonify({"error": "Not Found", "message": "User not found"}), 404

    return jsonify({
        "id": user.id,
        "email": user.email,
        "first_name": user.firstName,
        "last_name": user.lastName,
        "role": user.role,
        "avatar_url": user.avatarUrl,
        "bio": user.bio,
        "created_at": user.createdAt.isoformat(),
    }), 200
