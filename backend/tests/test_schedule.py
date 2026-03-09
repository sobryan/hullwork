"""Tests for schedule endpoints."""
from datetime import date, timedelta


def test_calendar_empty(client):
    resp = client.get("/api/schedule/calendar")
    assert resp.status_code == 200
    assert resp.json() == []


def test_calendar_returns_haul_and_launch(client, sample_work_order):
    start = date.today()
    end = start + timedelta(days=30)
    resp = client.get(f"/api/schedule/calendar?start={start}&end={end}")
    assert resp.status_code == 200
    entries = resp.json()
    types = [e["type"] for e in entries]
    assert "haul" in types
    assert "launch" in types


def test_calendar_entry_has_customer_info(client, sample_work_order):
    start = date.today()
    end = start + timedelta(days=30)
    resp = client.get(f"/api/schedule/calendar?start={start}&end={end}")
    entries = resp.json()
    assert len(entries) >= 1
    entry = entries[0]
    assert entry["customer_name"] == "Bob Fisher"
    assert entry["boat_name"] == "Sea Breeze"


def test_calendar_date_range_filter(client, sample_customer):
    """Work orders outside the date range should not appear."""
    far_future = date.today() + timedelta(days=365)
    client.post("/api/work-orders", json={
        "customer_id": sample_customer.id,
        "haul_date": str(far_future),
    })

    start = date.today()
    end = start + timedelta(days=30)
    resp = client.get(f"/api/schedule/calendar?start={start}&end={end}")
    for entry in resp.json():
        entry_date = date.fromisoformat(entry["date"])
        assert start <= entry_date <= end


def test_upcoming_returns_entries(client, sample_work_order):
    resp = client.get("/api/schedule/upcoming?days=30")
    assert resp.status_code == 200
    entries = resp.json()
    assert len(entries) >= 1
    for entry in entries:
        assert entry["status"] is not None
