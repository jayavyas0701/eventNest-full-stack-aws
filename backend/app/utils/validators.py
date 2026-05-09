"""Request validation helpers."""
from functools import wraps
from datetime import datetime, timezone
from flask import request, jsonify
from marshmallow import Schema, fields, validate, ValidationError, pre_load, validates_schema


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
    online_url = fields.Url(allow_none=True)
    capacity = fields.Int(required=True, validate=validate.Range(min=1))
    category_id = fields.Str(required=True)
    ticket_type = fields.Str(validate=validate.OneOf(["FREE", "PAID"]), load_default="FREE")
    ticket_price = fields.Float(load_default=0)
    image_url = fields.Url(allow_none=True)

    @pre_load
    def clean_urls(self, data, **kwargs):
        for field in ["online_url", "image_url"]:
            if field in data and data[field] == "":
                data[field] = None
        return data

    @validates_schema
    def validate_schema(self, data, **kwargs):
        if data.get("is_online") and not data.get("online_url"):
            raise ValidationError("Online URL is required for online events.", "online_url")

        start_date = data.get("start_date")
        end_date = data.get("end_date")
        now = datetime.now(tz=start_date.tzinfo) if start_date and start_date.tzinfo else datetime.now()

        if start_date and start_date < now:
            raise ValidationError("Start date cannot be in the past.", "start_date")

        if start_date and end_date and end_date <= start_date:
            raise ValidationError("End date must be after start date.", "end_date")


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
    online_url = fields.Url(allow_none=True)
    capacity = fields.Int(validate=validate.Range(min=1))
    category_id = fields.Str()
    ticket_type = fields.Str(validate=validate.OneOf(["FREE", "PAID"]))
    ticket_price = fields.Float()
    image_url = fields.Url(allow_none=True)

    @pre_load
    def clean_urls(self, data, **kwargs):
        for field in ["online_url", "image_url"]:
            if field in data and data[field] == "":
                data[field] = None
        return data

    @validates_schema
    def validate_schema(self, data, **kwargs):
        if data.get("is_online") and not data.get("online_url"):
            raise ValidationError("Online URL is required for online events.", "online_url")

        start_date = data.get("start_date")
        end_date = data.get("end_date")
        now = datetime.now(timezone.utc)

        if start_date and start_date < now:
            raise ValidationError("Start date cannot be in the past.", "start_date")

        if start_date and end_date and end_date <= start_date:
            raise ValidationError("End date must be after start date.", "end_date")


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
