"""API tests. Run from the project root with the database loaded:
    pip install pytest httpx
    pytest -v
They use the same .env as the backend and need the sample data loaded.
"""
import os
import sys

import pytest
from fastapi.testclient import TestClient

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from backend.main import app  # noqa: E402

client = TestClient(app)


def test_health():
    r = client.get("/health")
    assert r.status_code == 200
    assert r.json()["status"] == "ok"


def test_list_facilities():
    r = client.get("/api/facilities")
    assert r.status_code == 200
    assert len(r.json()) > 0
    assert "facility_name" in r.json()[0]


@pytest.mark.parametrize("ftype", ["SOLAR", "WIND", "HYDRO", "BATTERY_STORAGE"])
def test_filter_by_type(ftype):
    r = client.get("/api/facilities", params={"facility_type": ftype})
    assert r.status_code == 200
    assert all(f["facility_type"] == ftype for f in r.json())


def test_create_facility_invalid_type():
    r = client.post("/api/facilities", json={"facility_name": "Bad", "facility_type": "COAL"})
    assert r.status_code == 422


def test_create_facility_negative_capacity():
    r = client.post("/api/facilities", json={"facility_name": "Bad", "facility_type": "SOLAR",
                                             "installed_capacity_mw": -5})
    assert r.status_code == 422


def test_create_and_update_facility():
    created = client.post("/api/facilities", json={"facility_name": "Pytest Solar Test",
                                                   "facility_type": "SOLAR",
                                                   "installed_capacity_mw": 10})
    assert created.status_code == 201
    fid = created.json()["facility_id"]
    updated = client.patch(f"/api/facilities/{fid}", json={"operational_status": "Inactive"})
    assert updated.status_code == 200
    assert updated.json()["operational_status"] == "Inactive"
    # The API has no DELETE endpoint, so this test row stays in the database.


def test_update_missing_facility():
    r = client.patch("/api/facilities/999999", json={"operational_status": "Active"})
    assert r.status_code == 404


def test_update_without_fields():
    r = client.patch("/api/facilities/1", json={})
    assert r.status_code == 400


def test_equipment():
    r = client.get("/api/equipment")
    assert r.status_code == 200
    assert len(r.json()) > 0


def test_sensors():
    assert client.get("/api/sensors").status_code == 200


def test_sensor_readings_limit():
    r = client.get("/api/sensors/readings", params={"limit": 5})
    assert r.status_code == 200
    assert len(r.json()) <= 5


def test_sensor_readings_bad_limit():
    assert client.get("/api/sensors/readings", params={"limit": 0}).status_code == 422


def test_overdue_maintenance():
    r = client.get("/api/maintenance", params={"overdue_only": "true"})
    assert r.status_code == 200
    assert all(m["is_overdue"] for m in r.json())


def test_energy_stats():
    r = client.get("/api/analytics/energy")
    assert r.status_code == 200
    assert "generated_mwh" in r.json()[0]


def test_daily_energy():
    assert client.get("/api/analytics/daily-energy", params={"days": 7}).status_code == 200
    assert client.get("/api/analytics/daily-energy", params={"days": 0}).status_code == 422


def test_anomalies():
    r = client.get("/api/alerts/anomalies")
    assert r.status_code == 200
    assert all(a["alert_reason"] for a in r.json())


@pytest.mark.parametrize("path", ["/api/agreements", "/api/inspections", "/api/carbon-credits"])
def test_compliance_endpoints(path):
    assert client.get(path).status_code == 200
