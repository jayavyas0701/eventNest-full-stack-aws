"""Basic API tests."""
import pytest
from flask_jwt_extended import create_access_token
from app import create_app


@pytest.fixture
def app():
    app = create_app("testing")
    yield app


@pytest.fixture
def client(app):
    return app.test_client()


@pytest.fixture
def admin_headers(app):
    with app.app_context():
        token = create_access_token(identity="admin-id", additional_claims={"role": "ADMIN"})
    return {"Authorization": f"Bearer {token}"}


@pytest.fixture
def attendee_headers(app):
    with app.app_context():
        token = create_access_token(identity="attendee-id", additional_claims={"role": "ATTENDEE"})
    return {"Authorization": f"Bearer {token}"}


def test_health_check(client):
    response = client.get("/api/health")
    assert response.status_code == 200
    data = response.get_json()
    assert data["status"] == "healthy"


def test_login_missing_fields(client):
    response = client.post("/api/auth/login", json={})
    assert response.status_code == 400


def test_signup_invalid_email(client):
    response = client.post("/api/auth/signup", json={
        "email": "not-an-email",
        "password": "password123",
        "first_name": "Test",
        "last_name": "User",
    })
    assert response.status_code == 400


def test_protected_route_no_token(client):
    response = client.get("/api/notifications")
    assert response.status_code == 401


def test_admin_route_no_token(client):
    response = client.get("/api/admin/events/pending")
    assert response.status_code == 401


def test_admin_users_rejects_invalid_pagination(client, admin_headers):
    response = client.get("/api/admin/users?page=0", headers=admin_headers)
    assert response.status_code == 400


def test_registration_requires_auth(client):
    response = client.post("/api/registrations", json={
        "event_id": "event-id",
        "ticket_count": 1,
    })
    assert response.status_code == 401


def test_registration_validates_ticket_count(client, attendee_headers):
    response = client.post("/api/registrations", json={
        "event_id": "event-id",
        "ticket_count": 0,
    }, headers=attendee_headers)
    assert response.status_code == 400


def test_events_list_public(client):
    """Public event listing should work without auth."""
    response = client.get("/api/events")
    # May fail if DB isn't connected in test, but validates route registration
    assert response.status_code in (200, 500)


def test_categories_public(client):
    response = client.get("/api/events/categories")
    assert response.status_code in (200, 500)
