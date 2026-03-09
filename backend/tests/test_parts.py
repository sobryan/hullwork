"""Tests for parts endpoints."""


def test_list_parts_empty(client):
    resp = client.get("/api/parts")
    assert resp.status_code == 200
    assert resp.json() == []


def test_create_part(client):
    resp = client.post("/api/parts", json={
        "name": "Zinc Anode - Hull",
        "part_number": "ZA-HULL-01",
        "supplier": "West Marine",
        "category": "general",
        "cost": 24.99,
        "quantity_on_hand": 50,
    })
    assert resp.status_code == 201
    data = resp.json()
    assert data["name"] == "Zinc Anode - Hull"
    assert data["part_number"] == "ZA-HULL-01"
    assert data["cost"] == 24.99
    assert data["quantity_on_hand"] == 50


def test_get_part(client, sample_part):
    resp = client.get(f"/api/parts/{sample_part.id}")
    assert resp.status_code == 200
    assert resp.json()["name"] == "Antifouling Paint - Blue"


def test_get_part_not_found(client):
    resp = client.get("/api/parts/nonexistent")
    assert resp.status_code == 404


def test_update_part(client, sample_part):
    resp = client.put(f"/api/parts/{sample_part.id}", json={
        "cost": 94.99,
        "quantity_on_hand": 8,
    })
    assert resp.status_code == 200
    data = resp.json()
    assert data["cost"] == 94.99
    assert data["quantity_on_hand"] == 8
    assert data["name"] == "Antifouling Paint - Blue"


def test_delete_part(client, sample_part):
    resp = client.delete(f"/api/parts/{sample_part.id}")
    assert resp.status_code == 204

    resp2 = client.get(f"/api/parts/{sample_part.id}")
    assert resp2.status_code == 404


def test_search_parts_by_name(client):
    client.post("/api/parts", json={"name": "Epoxy Resin", "part_number": "EP-001"})
    client.post("/api/parts", json={"name": "Gelcoat White", "part_number": "GC-001"})

    resp = client.get("/api/parts?q=epoxy")
    assert resp.status_code == 200
    results = resp.json()
    assert len(results) == 1
    assert results[0]["name"] == "Epoxy Resin"


def test_search_parts_by_part_number(client):
    client.post("/api/parts", json={"name": "Oil Filter", "part_number": "OF-YAMAHA-100"})
    client.post("/api/parts", json={"name": "Spark Plug", "part_number": "SP-NGK-200"})

    resp = client.get("/api/parts?q=YAMAHA")
    assert resp.status_code == 200
    results = resp.json()
    assert len(results) == 1
    assert results[0]["name"] == "Oil Filter"


def test_delete_part_not_found(client):
    resp = client.delete("/api/parts/nonexistent")
    assert resp.status_code == 404


def test_update_part_not_found(client):
    resp = client.put("/api/parts/nonexistent", json={"name": "X"})
    assert resp.status_code == 404
