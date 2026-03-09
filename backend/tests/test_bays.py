"""Tests for bay endpoints."""


def test_list_bays_empty(client):
    resp = client.get("/api/bays")
    assert resp.status_code == 200
    assert resp.json() == []


def test_create_bay(client):
    resp = client.post("/api/bays", json={
        "name": "Bay 1",
        "type": "bay",
    })
    assert resp.status_code == 201
    data = resp.json()
    assert data["name"] == "Bay 1"
    assert data["type"] == "bay"
    assert data["status"] == "available"


def test_create_bay_slip_type(client):
    resp = client.post("/api/bays", json={
        "name": "Slip A",
        "type": "slip",
    })
    assert resp.status_code == 201
    assert resp.json()["type"] == "slip"


def test_create_bay_lift_type(client):
    resp = client.post("/api/bays", json={
        "name": "Travel Lift",
        "type": "lift",
    })
    assert resp.status_code == 201
    assert resp.json()["type"] == "lift"


def test_update_bay_name(client, sample_bay):
    resp = client.put(f"/api/bays/{sample_bay.id}", json={
        "name": "Bay A - Large",
    })
    assert resp.status_code == 200
    assert resp.json()["name"] == "Bay A - Large"


def test_update_bay_status_to_occupied(client, sample_bay):
    resp = client.put(f"/api/bays/{sample_bay.id}", json={
        "status": "occupied",
        "current_work_order_id": "wo-1",
    })
    assert resp.status_code == 200
    data = resp.json()
    assert data["status"] == "occupied"
    assert data["current_work_order_id"] == "wo-1"


def test_update_bay_not_found(client):
    resp = client.put("/api/bays/nonexistent", json={"name": "X"})
    assert resp.status_code == 404


def test_list_bays_returns_created(client):
    client.post("/api/bays", json={"name": "Bay X"})
    client.post("/api/bays", json={"name": "Bay Y"})
    resp = client.get("/api/bays")
    assert resp.status_code == 200
    names = [b["name"] for b in resp.json()]
    assert "Bay X" in names
    assert "Bay Y" in names
