"""Role-based access control middleware."""
from functools import wraps
from flask import jsonify
from flask_jwt_extended import get_jwt, verify_jwt_in_request


def role_required(*allowed_roles):
    """Decorator to enforce role-based access.

    Usage:
        @role_required("ADMIN")
        @role_required("ORGANIZER", "ADMIN")
    """
    def decorator(fn):
        @wraps(fn)
        def wrapper(*args, **kwargs):
            verify_jwt_in_request()
            claims = get_jwt()
            user_role = claims.get("role", "")
            if user_role not in allowed_roles:
                return jsonify({
                    "error": "Forbidden",
                    "message": f"Access denied. Required role(s): {', '.join(allowed_roles)}"
                }), 403
            return fn(*args, **kwargs)
        return wrapper
    return decorator


def organizer_or_admin_required(fn):
    """Shortcut: allow ORGANIZER or ADMIN."""
    return role_required("ORGANIZER", "ADMIN")(fn)


def admin_required(fn):
    """Shortcut: allow only ADMIN."""
    return role_required("ADMIN")(fn)
