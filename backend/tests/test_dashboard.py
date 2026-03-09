"""Tests for dashboard endpoints."""


def test_dashboard_stats_empty(client):
    resp = client.get("/api/dashboard/stats")
    assert resp.status_code == 200
    data = resp.json()
    assert data["active_work_orders"] == 0
    assert data["bays_occupied"] == 0
    assert data["total_bays"] == 0
    assert data["upcoming_hauls"] == 0
    assert data["total_estimate_value"] == 0.0


def test_dashboard_counts_active_work_orders(client, sample_work_order):
    resp = client.get("/api/dashboard/stats")
    data = resp.json()
    assert data["active_work_orders"] == 1


def test_dashboard_counts_bays(client, sample_bay):
    resp = client.get("/api/dashboard/stats")
    data = resp.json()
    assert data["total_bays"] == 1
    assert data["bays_occupied"] == 0

    client.put(f"/api/bays/{sample_bay.id}", json={"status": "occupied"})
    resp2 = client.get("/api/dashboard/stats")
    data2 = resp2.json()
    assert data2["bays_occupied"] == 1


def test_dashboard_upcoming_hauls(client, sample_work_order):
    resp = client.get("/api/dashboard/stats")
    data = resp.json()
    assert data["upcoming_hauls"] >= 1


def test_dashboard_estimate_value(client, sample_work_order):
    """Adding a line should increase total_estimate_value in dashboard."""
    client.post(f"/api/work-orders/{sample_work_order.id}/lines", json={
        "description": "Engine service",
        "labor_hours": 4.0,
        "labor_rate": 100.0,
        "parts_cost": 200.0,
    })
    resp = client.get("/api/dashboard/stats")
    data = resp.json()
    assert data["total_estimate_value"] == (4.0 * 100.0) + 200.0
