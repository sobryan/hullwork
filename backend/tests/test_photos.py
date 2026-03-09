"""Tests for photo assessment endpoints."""
import io


def _make_png_bytes():
    """Create a minimal valid 1x1 PNG image."""
    import struct
    import zlib

    def _chunk(chunk_type, data):
        c = chunk_type + data
        crc = struct.pack(">I", zlib.crc32(c) & 0xFFFFFFFF)
        return struct.pack(">I", len(data)) + c + crc

    signature = b"\x89PNG\r\n\x1a\n"
    ihdr_data = struct.pack(">IIBBBBB", 1, 1, 8, 2, 0, 0, 0)
    ihdr = _chunk(b"IHDR", ihdr_data)
    raw = b"\x00\x00\x00\x00"  # filter byte + 1 pixel RGB
    idat_data = zlib.compress(raw)
    idat = _chunk(b"IDAT", idat_data)
    iend = _chunk(b"IEND", b"")
    return signature + ihdr + idat + iend


def test_assess_photo(client, sample_work_order, tmp_path, monkeypatch):
    monkeypatch.setenv("ANTHROPIC_API_KEY", "")
    monkeypatch.setattr("app.routers.photos.get_settings",
                        lambda: type("S", (), {"upload_dir": str(tmp_path)})())

    png = _make_png_bytes()
    resp = client.post(
        f"/api/work-orders/{sample_work_order.id}/assess-photo",
        files={"file": ("damage.png", io.BytesIO(png), "image/png")},
    )
    assert resp.status_code == 201
    data = resp.json()
    assert data["work_order_id"] == sample_work_order.id
    assert data["damage_type"] == "hull_blister"
    assert data["severity"] == "moderate"
    assert data["ai_analysis"] is not None


def test_assess_photo_saves_to_disk(client, sample_work_order, tmp_path, monkeypatch):
    monkeypatch.setenv("ANTHROPIC_API_KEY", "")
    monkeypatch.setattr("app.routers.photos.get_settings",
                        lambda: type("S", (), {"upload_dir": str(tmp_path)})())

    png = _make_png_bytes()
    resp = client.post(
        f"/api/work-orders/{sample_work_order.id}/assess-photo",
        files={"file": ("hull.png", io.BytesIO(png), "image/png")},
    )
    assert resp.status_code == 201
    image_path = resp.json()["image_path"]
    assert image_path.endswith(".png")

    import os
    assert os.path.exists(image_path)


def test_assess_photo_nonexistent_wo(client, tmp_path, monkeypatch):
    monkeypatch.setenv("ANTHROPIC_API_KEY", "")
    monkeypatch.setattr("app.routers.photos.get_settings",
                        lambda: type("S", (), {"upload_dir": str(tmp_path)})())

    png = _make_png_bytes()
    resp = client.post(
        "/api/work-orders/nonexistent/assess-photo",
        files={"file": ("test.png", io.BytesIO(png), "image/png")},
    )
    assert resp.status_code == 404


def test_list_photos_empty(client, sample_work_order):
    resp = client.get(f"/api/work-orders/{sample_work_order.id}/photos")
    assert resp.status_code == 200
    assert resp.json() == []


def test_list_photos_after_upload(client, sample_work_order, tmp_path, monkeypatch):
    monkeypatch.setenv("ANTHROPIC_API_KEY", "")
    monkeypatch.setattr("app.routers.photos.get_settings",
                        lambda: type("S", (), {"upload_dir": str(tmp_path)})())

    png = _make_png_bytes()
    client.post(
        f"/api/work-orders/{sample_work_order.id}/assess-photo",
        files={"file": ("img1.png", io.BytesIO(png), "image/png")},
    )
    client.post(
        f"/api/work-orders/{sample_work_order.id}/assess-photo",
        files={"file": ("img2.png", io.BytesIO(png), "image/png")},
    )

    resp = client.get(f"/api/work-orders/{sample_work_order.id}/photos")
    assert resp.status_code == 200
    assert len(resp.json()) == 2


def test_list_photos_nonexistent_wo(client):
    resp = client.get("/api/work-orders/nonexistent/photos")
    assert resp.status_code == 404


def test_assess_photo_no_file(client, sample_work_order):
    resp = client.post(f"/api/work-orders/{sample_work_order.id}/assess-photo")
    assert resp.status_code == 422


def test_assess_photo_suggested_lines_in_response(client, sample_work_order, tmp_path, monkeypatch):
    monkeypatch.setenv("ANTHROPIC_API_KEY", "")
    monkeypatch.setattr("app.routers.photos.get_settings",
                        lambda: type("S", (), {"upload_dir": str(tmp_path)})())

    png = _make_png_bytes()
    resp = client.post(
        f"/api/work-orders/{sample_work_order.id}/assess-photo",
        files={"file": ("test.png", io.BytesIO(png), "image/png")},
    )
    data = resp.json()
    assert data["suggested_lines"] is not None
    import json
    lines = json.loads(data["suggested_lines"])
    assert len(lines) == 3
    assert lines[0]["category"] == "fiberglass"
