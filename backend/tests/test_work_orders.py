"""Tests for work order and work order line endpoints."""
from datetime import date, timedelta


def test_list_work_orders_empty(client):
    resp = client.get("/api/work-orders")
    assert resp.status_code == 200
    assert resp.json() == []


def test_create_work_order(client, sample_customer):
    resp = client.post("/api/work-orders", json={
        "customer_id": sample_customer.id,
        "notes": "Hull cleaning",
        "haul_date": str(date.today() + timedelta(days=5)),
        "launch_date": str(date.today() + timedelta(days=12)),
    })
    assert resp.status_code == 201
    data = resp.json()
    assert data["customer_id"] == sample_customer.id
    assert data["status"] == "estimate"
    assert data["notes"] == "Hull cleaning"
    assert data["lines"] == []
    assert data["photos"] == []


def test_create_work_order_invalid_customer(client):
    resp = client.post("/api/work-orders", json={
        "customer_id": "nonexistent",
    })
    assert resp.status_code == 404


def test_get_work_order(client, sample_work_order):
    resp = client.get(f"/api/work-orders/{sample_work_order.id}")
    assert resp.status_code == 200
    data = resp.json()
    assert data["id"] == sample_work_order.id
    assert data["notes"] == "Bottom paint and blister repair"


def test_get_work_order_not_found(client):
    resp = client.get("/api/work-orders/nonexistent")
    assert resp.status_code == 404


def test_update_work_order_status(client, sample_work_order):
    resp = client.put(f"/api/work-orders/{sample_work_order.id}", json={
        "status": "approved",
    })
    assert resp.status_code == 200
    assert resp.json()["status"] == "approved"


def test_update_work_order_notes(client, sample_work_order):
    resp = client.put(f"/api/work-orders/{sample_work_order.id}", json={
        "notes": "Updated notes",
        "total_estimate": 5000.0,
    })
    assert resp.status_code == 200
    data = resp.json()
    assert data["notes"] == "Updated notes"
    assert data["total_estimate"] == 5000.0


def test_delete_work_order(client, sample_work_order):
    resp = client.delete(f"/api/work-orders/{sample_work_order.id}")
    assert resp.status_code == 204

    resp2 = client.get(f"/api/work-orders/{sample_work_order.id}")
    assert resp2.status_code == 404


def test_delete_work_order_not_found(client):
    resp = client.delete("/api/work-orders/nonexistent")
    assert resp.status_code == 404


def test_filter_work_orders_by_status(client, sample_customer):
    client.post("/api/work-orders", json={"customer_id": sample_customer.id})
    resp_all = client.get("/api/work-orders")
    assert len(resp_all.json()) >= 1

    resp_est = client.get("/api/work-orders?status=estimate")
    assert resp_est.status_code == 200
    for wo in resp_est.json():
        assert wo["status"] == "estimate"

    resp_none = client.get("/api/work-orders?status=invoiced")
    assert resp_none.status_code == 200
    assert len(resp_none.json()) == 0


# --- Work Order Lines ---

def test_add_line_to_work_order(client, sample_work_order):
    resp = client.post(f"/api/work-orders/{sample_work_order.id}/lines", json={
        "description": "Bottom paint - 2 coats",
        "category": "bottom_paint",
        "labor_hours": 3.0,
        "labor_rate": 85.0,
        "parts_cost": 175.0,
    })
    assert resp.status_code == 201
    data = resp.json()
    assert data["description"] == "Bottom paint - 2 coats"
    assert data["total"] == (3.0 * 85.0) + 175.0
    assert data["sort_order"] == 0


def test_add_line_updates_wo_estimate(client, sample_work_order):
    client.post(f"/api/work-orders/{sample_work_order.id}/lines", json={
        "description": "Zinc replacement",
        "labor_hours": 1.0,
        "labor_rate": 85.0,
        "parts_cost": 50.0,
    })
    wo = client.get(f"/api/work-orders/{sample_work_order.id}").json()
    assert wo["total_estimate"] == (1.0 * 85.0) + 50.0


def test_update_line(client, sample_work_order):
    line_resp = client.post(f"/api/work-orders/{sample_work_order.id}/lines", json={
        "description": "Hull wash",
        "labor_hours": 2.0,
        "labor_rate": 85.0,
        "parts_cost": 0.0,
    })
    line_id = line_resp.json()["id"]

    resp = client.put(f"/api/work-orders/{sample_work_order.id}/lines/{line_id}", json={
        "labor_hours": 3.0,
        "parts_cost": 25.0,
    })
    assert resp.status_code == 200
    data = resp.json()
    assert data["labor_hours"] == 3.0
    assert data["parts_cost"] == 25.0
    assert data["total"] == (3.0 * 85.0) + 25.0


def test_delete_line(client, sample_work_order):
    line_resp = client.post(f"/api/work-orders/{sample_work_order.id}/lines", json={
        "description": "Temporary line",
        "labor_hours": 1.0,
        "labor_rate": 85.0,
        "parts_cost": 0.0,
    })
    line_id = line_resp.json()["id"]

    resp = client.delete(f"/api/work-orders/{sample_work_order.id}/lines/{line_id}")
    assert resp.status_code == 204

    wo = client.get(f"/api/work-orders/{sample_work_order.id}").json()
    assert wo["total_estimate"] == 0.0


def test_add_line_to_nonexistent_wo(client):
    resp = client.post("/api/work-orders/nonexistent/lines", json={
        "description": "Test",
    })
    assert resp.status_code == 404


def test_update_line_not_found(client, sample_work_order):
    resp = client.put(f"/api/work-orders/{sample_work_order.id}/lines/nonexistent", json={
        "labor_hours": 5.0,
    })
    assert resp.status_code == 404


def test_delete_line_not_found(client, sample_work_order):
    resp = client.delete(f"/api/work-orders/{sample_work_order.id}/lines/nonexistent")
    assert resp.status_code == 404


def test_update_work_order_not_found(client):
    resp = client.put("/api/work-orders/nonexistent", json={"notes": "X"})
    assert resp.status_code == 404


def test_create_work_order_minimal(client, sample_customer):
    resp = client.post("/api/work-orders", json={
        "customer_id": sample_customer.id,
    })
    assert resp.status_code == 201
    data = resp.json()
    assert data["status"] == "estimate"
    assert data["haul_date"] is None
    assert data["launch_date"] is None
    assert data["total_estimate"] == 0.0


def test_add_multiple_lines_sort_order(client, sample_work_order):
    r1 = client.post(f"/api/work-orders/{sample_work_order.id}/lines", json={
        "description": "First line",
    })
    r2 = client.post(f"/api/work-orders/{sample_work_order.id}/lines", json={
        "description": "Second line",
    })
    assert r1.json()["sort_order"] == 0
    assert r2.json()["sort_order"] == 1


def test_work_order_includes_lines_in_get(client, sample_work_order):
    client.post(f"/api/work-orders/{sample_work_order.id}/lines", json={
        "description": "Included line",
        "labor_hours": 1.0,
        "labor_rate": 100.0,
        "parts_cost": 0.0,
    })
    resp = client.get(f"/api/work-orders/{sample_work_order.id}")
    data = resp.json()
    assert len(data["lines"]) == 1
    assert data["lines"][0]["description"] == "Included line"
