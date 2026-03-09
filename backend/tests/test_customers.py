"""Tests for customer endpoints."""


def test_list_customers_empty(client):
    resp = client.get("/api/customers")
    assert resp.status_code == 200
    assert resp.json() == []


def test_create_customer_minimal(client):
    resp = client.post("/api/customers", json={"name": "Jane Doe"})
    assert resp.status_code == 201
    data = resp.json()
    assert data["name"] == "Jane Doe"
    assert data["id"] is not None


def test_create_customer_with_boat_fields(client):
    resp = client.post("/api/customers", json={
        "name": "Mike Marina",
        "phone": "(305) 555-0100",
        "email": "mike@marina.com",
        "boat_name": "Lucky Strike",
        "boat_make": "Grady-White",
        "boat_model": "Freedom 275",
        "boat_year": 2022,
        "boat_length": 27.5,
        "hull_type": "fiberglass",
        "registration_number": "FL-9876-CD",
    })
    assert resp.status_code == 201
    data = resp.json()
    assert data["boat_name"] == "Lucky Strike"
    assert data["boat_make"] == "Grady-White"
    assert data["boat_year"] == 2022
    assert data["boat_length"] == 27.5
    assert data["hull_type"] == "fiberglass"
    assert data["registration_number"] == "FL-9876-CD"


def test_get_customer(client, sample_customer):
    resp = client.get(f"/api/customers/{sample_customer.id}")
    assert resp.status_code == 200
    data = resp.json()
    assert data["name"] == "Bob Fisher"
    assert data["boat_name"] == "Sea Breeze"


def test_get_customer_not_found(client):
    resp = client.get("/api/customers/nonexistent")
    assert resp.status_code == 404


def test_update_customer(client, sample_customer):
    resp = client.put(f"/api/customers/{sample_customer.id}", json={
        "name": "Robert Fisher",
        "boat_name": "Sea Breeze II",
    })
    assert resp.status_code == 200
    data = resp.json()
    assert data["name"] == "Robert Fisher"
    assert data["boat_name"] == "Sea Breeze II"
    # Unchanged fields should persist
    assert data["boat_make"] == "Boston Whaler"


def test_update_customer_not_found(client):
    resp = client.put("/api/customers/nonexistent", json={"name": "X"})
    assert resp.status_code == 404


def test_delete_customer(client, sample_customer):
    resp = client.delete(f"/api/customers/{sample_customer.id}")
    assert resp.status_code == 204

    resp2 = client.get(f"/api/customers/{sample_customer.id}")
    assert resp2.status_code == 404


def test_delete_customer_not_found(client):
    resp = client.delete("/api/customers/nonexistent")
    assert resp.status_code == 404


def test_list_customers_returns_created(client):
    client.post("/api/customers", json={"name": "Customer A"})
    client.post("/api/customers", json={"name": "Customer B"})
    resp = client.get("/api/customers")
    assert resp.status_code == 200
    names = [c["name"] for c in resp.json()]
    assert "Customer A" in names
    assert "Customer B" in names


def test_create_customer_missing_name(client):
    resp = client.post("/api/customers", json={})
    assert resp.status_code == 422


def test_update_customer_boat_fields(client, sample_customer):
    resp = client.put(f"/api/customers/{sample_customer.id}", json={
        "boat_year": 2023,
        "boat_length": 21.0,
        "hull_type": "aluminum",
    })
    assert resp.status_code == 200
    data = resp.json()
    assert data["boat_year"] == 2023
    assert data["boat_length"] == 21.0
    assert data["hull_type"] == "aluminum"
    # Unchanged fields persist
    assert data["name"] == "Bob Fisher"
