"""Request validation helpers."""
from functools import wraps
from flask import request, jsonify
from marshmallow import Schema, fields, validate, ValidationError


# ─── Schemas ──────────────────────────────────────────────

class SignupSchema(Schema):
    email = fields.Email(required=True)
    password = fields.Str(required=True, validate=validate.Length(min=8, max=128))
    first_name = fields.Str(required=True, validate=validate.Length(min=1, max=100))
    last_name = fields.Str(required=True, validate=validate.Length(min=1, max=100))
    role = fields.Str(validate=validate.OneOf(["ATTENDEE", "ORGANIZER"]), load_default="ATTENDEE")


class LoginSchema(Schema):
    email = fields.Email(required=True)
    password = fields.Str(required=True)


class EventCreateSchema(Schema):
    title = fields.Str(required=True, validate=validate.Length(min=3, max=200))
    description = fields.Str(required=True, validate=validate.Length(min=10))
    short_description = fields.Str(validate=validate.Length(max=300))
    start_date = fields.DateTime(required=True)
    end_date = fields.DateTime(required=True)
    timezone = fields.Str(load_default="America/Los_Angeles")
    venue_name = fields.Str()
    venue_address = fields.Str()
    city = fields.Str()
    state = fields.Str()
    zip_code = fields.Str()
    latitude = fields.Float()
    longitude = fields.Float()
    is_online = fields.Bool(load_default=False)
    online_url = fields.Url()
    capacity = fields.Int(required=True, validate=validate.Range(min=1))
    category_id = fields.Str(required=True)
    ticket_type = fields.Str(validate=validate.OneOf(["FREE", "PAID"]), load_default="FREE")
    ticket_price = fields.Float(load_default=0)
    image_url = fields.Url()


class EventUpdateSchema(Schema):
    title = fields.Str(validate=validate.Length(min=3, max=200))
    description = fields.Str(validate=validate.Length(min=10))
    short_description = fields.Str(validate=validate.Length(max=300))
    start_date = fields.DateTime()
    end_date = fields.DateTime()
    timezone = fields.Str()
    venue_name = fields.Str()
    venue_address = fields.Str()
    city = fields.Str()
    state = fields.Str()
    zip_code = fields.Str()
    latitude = fields.Float()
    longitude = fields.Float()
    is_online = fields.Bool()
    online_url = fields.Url()
    capacity = fields.Int(validate=validate.Range(min=1))
    category_id = fields.Str()
    ticket_type = fields.Str(validate=validate.OneOf(["FREE", "PAID"]))
    ticket_price = fields.Float()
    image_url = fields.Url()


class RegistrationSchema(Schema):
    event_id = fields.Str(required=True)
    ticket_count = fields.Int(load_default=1, validate=validate.Range(min=1, max=10))


class AdminUserQuerySchema(Schema):
    page = fields.Int(load_default=1, validate=validate.Range(min=1))
    per_page = fields.Int(load_default=20, validate=validate.Range(min=1, max=100))
    role = fields.Str(validate=validate.OneOf(["ATTENDEE", "ORGANIZER", "ADMIN"]))
    is_active = fields.Bool()


class RejectEventSchema(Schema):
    reason = fields.Str(load_default="No reason provided", validate=validate.Length(max=500))


class EventSearchSchema(Schema):
    q = fields.Str()
    category = fields.Str()
    city = fields.Str()
    start_after = fields.DateTime()
    start_before = fields.DateTime()
    is_online = fields.Bool()
    ticket_type = fields.Str(validate=validate.OneOf(["FREE", "PAID"]))
    page = fields.Int(load_default=1, validate=validate.Range(min=1))
    per_page = fields.Int(load_default=12, validate=validate.Range(min=1, max=50))
    sort_by = fields.Str(
        validate=validate.OneOf(["start_date", "created_at", "title"]),
        load_default="start_date",
    )


# ─── Decorator ────────────────────────────────────────────

def validate_request(schema_class):
    """Validate request JSON body against a Marshmallow schema."""
    def decorator(fn):
        @wraps(fn)
        def wrapper(*args, **kwargs):
            json_data = request.get_json(silent=True)
            if json_data is None:
                return jsonify({"error": "Bad Request", "message": "JSON body required"}), 400
            try:
                schema = schema_class()
                validated = schema.load(json_data)
            except ValidationError as err:
                return jsonify({"error": "Validation Error", "details": err.messages}), 400
            kwargs["data"] = validated
            return fn(*args, **kwargs)
        return wrapper
    return decorator


def validate_query(schema_class):
    """Validate request query parameters against a Marshmallow schema."""
    def decorator(fn):
        @wraps(fn)
        def wrapper(*args, **kwargs):
            try:
                schema = schema_class()
                validated = schema.load(request.args.to_dict())
            except ValidationError as err:
                return jsonify({"error": "Validation Error", "details": err.messages}), 400
            kwargs["params"] = validated
            return fn(*args, **kwargs)
        return wrapper
    return decorator
