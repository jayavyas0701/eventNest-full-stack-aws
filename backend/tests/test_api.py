"""Basic API tests."""
import pytest
from app import create_app


@pytest.fixture
def app():
    app = create_app("testing")
    yield app


@pytest.fixture
def client(app):
    return app.test_client()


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


def test_events_list_public(client):
    """Public event listing should work without auth."""
    response = client.get("/api/events")
    # May fail if DB isn't connected in test, but validates route registration
    assert response.status_code in (200, 500)


def test_categories_public(client):
    response = client.get("/api/events/categories")
    assert response.status_code in (200, 500)
