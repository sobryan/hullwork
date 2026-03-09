"""Tests for auth endpoints."""


def test_register_creates_user_and_company(unauthed_client):
    resp = unauthed_client.post("/api/auth/register", json={
        "email": "new@boatyard.com",
        "name": "New Owner",
        "company_name": "New Boat Works",
        "firebase_uid": "new-firebase-uid",
    })
    assert resp.status_code == 200
    data = resp.json()
    assert data["email"] == "new@boatyard.com"
    assert data["name"] == "New Owner"
    assert data["role"] == "owner"
    assert data["company_id"] is not None


def test_register_duplicate_email(unauthed_client):
    payload = {
        "email": "dup@boatyard.com",
        "name": "Owner",
        "company_name": "Boat Works",
        "firebase_uid": "uid-1",
    }
    resp1 = unauthed_client.post("/api/auth/register", json=payload)
    assert resp1.status_code == 200

    payload["firebase_uid"] = "uid-2"
    resp2 = unauthed_client.post("/api/auth/register", json=payload)
    assert resp2.status_code == 400
    assert "Email already registered" in resp2.json()["detail"]


def test_register_duplicate_firebase_uid(unauthed_client):
    payload = {
        "email": "a@boatyard.com",
        "name": "Owner",
        "company_name": "Boat Works",
        "firebase_uid": "same-uid",
    }
    unauthed_client.post("/api/auth/register", json=payload)

    payload["email"] = "b@boatyard.com"
    resp = unauthed_client.post("/api/auth/register", json=payload)
    assert resp.status_code == 400
    assert "Firebase UID already registered" in resp.json()["detail"]


def test_register_missing_required_fields(unauthed_client):
    resp = unauthed_client.post("/api/auth/register", json={})
    assert resp.status_code == 422


def test_get_me(client):
    resp = client.get("/api/auth/me")
    assert resp.status_code == 200
    data = resp.json()
    assert data["email"] == "captain@marinabay.com"
    assert data["name"] == "Captain Jack"
    assert data["role"] == "owner"
