import os
from flask import Flask
from flask_cors import CORS
from flask_jwt_extended import JWTManager

from app.config import config_by_name

jwt = JWTManager()


def create_app(config_name=None):
    """Application factory pattern."""
    if config_name is None:
        config_name = os.getenv("FLASK_ENV", "development")

    app = Flask(__name__)
    app.config.from_object(config_by_name[config_name])

    # Extensions
    CORS(app, resources={r"/api/*": {"origins": app.config["FRONTEND_URL"]}})
    jwt.init_app(app)

    @jwt.unauthorized_loader
    def missing_token(message):
        return {"error": "Unauthorized", "message": message}, 401

    @jwt.invalid_token_loader
    def invalid_token(message):
        return {"error": "Unauthorized", "message": message}, 401

    @jwt.expired_token_loader
    def expired_token(_jwt_header, _jwt_payload):
        return {"error": "Unauthorized", "message": "Token has expired"}, 401

    @jwt.revoked_token_loader
    def revoked_token(_jwt_header, _jwt_payload):
        return {"error": "Unauthorized", "message": "Token has been revoked"}, 401

    # Register blueprints
    from app.routes.auth import auth_bp
    from app.routes.events import events_bp
    from app.routes.registrations import registrations_bp
    from app.routes.admin import admin_bp
    from app.routes.users import users_bp
    from app.routes.notifications import notifications_bp

    app.register_blueprint(auth_bp, url_prefix="/api/auth")
    app.register_blueprint(events_bp, url_prefix="/api/events")
    app.register_blueprint(registrations_bp, url_prefix="/api/registrations")
    app.register_blueprint(admin_bp, url_prefix="/api/admin")
    app.register_blueprint(users_bp, url_prefix="/api/users")
    app.register_blueprint(notifications_bp, url_prefix="/api/notifications")

    # Health check
    @app.route("/api/health")
    def health():
        return {"status": "healthy", "service": "eventnest-api"}

    # Global error handlers
    @app.errorhandler(400)
    def bad_request(e):
        return {"error": "Bad Request", "message": str(e)}, 400

    @app.errorhandler(404)
    def not_found(e):
        return {"error": "Not Found", "message": "Resource not found"}, 404

    @app.errorhandler(500)
    def internal_error(e):
        return {"error": "Internal Server Error", "message": "Something went wrong"}, 500

    return app
