"""FastAPI backend for the Renewable Energy Farm Management System."""
import os
from datetime import date, datetime
from decimal import Decimal
from typing import Optional, Literal

import psycopg2
from psycopg2.extras import RealDictCursor
from dotenv import load_dotenv
from fastapi import FastAPI, HTTPException, Query
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
load_dotenv(os.path.join(ROOT, ".env"))
DATABASE_URL = os.getenv("DATABASE_URL", "")

app = FastAPI(title="Renewable Energy Management API", version="1.0.0",
              description="Facility, equipment, sensor, maintenance and energy analytics APIs.")
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_credentials=True,
                   allow_methods=["*"], allow_headers=["*"])


def connect():
    if not DATABASE_URL:
        raise HTTPException(status_code=503, detail="DATABASE_URL is not configured. Add it to the project .env file.")
    try:
        return psycopg2.connect(DATABASE_URL, connect_timeout=8)
    except psycopg2.Error as exc:
        raise HTTPException(status_code=503, detail="Could not connect to TimescaleDB. Check DATABASE_URL and database availability.") from exc


def query(sql, params=(), one=False):
    conn = connect()
    try:
        with conn.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute(sql, params)
            rows = cur.fetchall() if cur.description else []
            conn.commit()
            return dict(rows[0]) if one and rows else (None if one else [dict(r) for r in rows])
    except psycopg2.Error as exc:
        conn.rollback()
        raise HTTPException(status_code=400, detail=f"Database query failed: {exc.diag.message_primary if exc.diag else 'check schema and input values'}") from exc
    finally:
        conn.close()


class FacilityCreate(BaseModel):
    facility_name: str = Field(min_length=2, max_length=150)
    facility_type: Literal["SOLAR", "WIND", "HYDRO", "BATTERY_STORAGE"]
    location: Optional[str] = None
    installed_capacity_mw: Optional[float] = Field(default=None, ge=0)
    operational_status: Literal["Active", "Inactive", "Under Maintenance", "Decommissioned"] = "Active"
    commissioning_date: Optional[date] = None
    region_id: Optional[int] = None


class MaintenanceCreate(BaseModel):
    equipment_id: int = Field(gt=0)
    engineer_id: Optional[int] = Field(default=None, gt=0)
    maintenance_type: Literal["PREVENTIVE", "CORRECTIVE", "EMERGENCY"]
    description: Optional[str] = Field(default=None, max_length=500)
    maintenance_date: date
    completion_date: Optional[date] = None
    maintenance_status: Literal["Scheduled", "In Progress", "Completed", "Cancelled"] = "Scheduled"
    cost: Optional[float] = Field(default=None, ge=0)


class FacilityUpdate(BaseModel):
    facility_name: Optional[str] = Field(default=None, min_length=2, max_length=150)
    facility_type: Optional[Literal["SOLAR", "WIND", "HYDRO", "BATTERY_STORAGE"]] = None
    location: Optional[str] = None
    installed_capacity_mw: Optional[float] = Field(default=None, ge=0)
    operational_status: Optional[Literal["Active", "Inactive", "Under Maintenance", "Decommissioned"]] = None
    commissioning_date: Optional[date] = None
    region_id: Optional[int] = None


@app.get("/")
def root():
    return {"message": "Renewable Energy Management API", "docs": "/docs", "health": "/health"}


@app.get("/health")
def health():
    row = query("SELECT current_database() AS database, NOW() AS server_time", one=True)
    return {"status": "ok", "database_connected": True, **row}


@app.get("/api/regions")
def regions():
    return query("SELECT region_id, region_name, state, country FROM regions ORDER BY region_name")


@app.get("/api/facilities")
def facilities(facility_type: Optional[str] = None, status: Optional[str] = None):
    sql = """SELECT f.facility_id, f.facility_name, f.facility_type, f.location,
              f.installed_capacity_mw, f.operational_status, f.commissioning_date,
              f.region_id, r.region_name, r.state
              FROM facilities f LEFT JOIN regions r ON r.region_id=f.region_id WHERE 1=1"""
    params = []
    if facility_type:
        sql += " AND f.facility_type=%s"; params.append(facility_type.upper())
    if status:
        sql += " AND f.operational_status=%s"; params.append(status)
    return query(sql + " ORDER BY f.facility_id", params)


@app.post("/api/facilities", status_code=201)
def create_facility(item: FacilityCreate):
    return query("""INSERT INTO facilities (facility_name, facility_type, location, installed_capacity_mw,
                operational_status, commissioning_date, region_id)
                VALUES (%s,%s,%s,%s,%s,%s,%s)
                RETURNING facility_id, facility_name, facility_type, location, installed_capacity_mw,
                operational_status, commissioning_date, region_id""",
                 (item.facility_name, item.facility_type, item.location, item.installed_capacity_mw,
                  item.operational_status, item.commissioning_date, item.region_id), one=True)


@app.patch("/api/facilities/{facility_id}")
def update_facility(facility_id: int, item: FacilityUpdate):
    values = item.model_dump(exclude_unset=True)
    if not values:
        raise HTTPException(status_code=400, detail="Provide at least one field to update.")
    allowed = {"facility_name", "facility_type", "location", "installed_capacity_mw", "operational_status", "commissioning_date", "region_id"}
    if not set(values).issubset(allowed):
        raise HTTPException(status_code=400, detail="Unsupported field.")
    assignments = ", ".join(f"{key}=%s" for key in values)
    row = query(f"UPDATE facilities SET {assignments} WHERE facility_id=%s RETURNING facility_id, facility_name, facility_type, location, installed_capacity_mw, operational_status, commissioning_date, region_id",
                tuple(values.values()) + (facility_id,), one=True)
    if not row:
        raise HTTPException(status_code=404, detail="Facility not found.")
    return row


@app.get("/api/equipment")
def equipment(facility_id: Optional[int] = None):
    sql = """SELECT e.equipment_id, e.facility_id, f.facility_name, e.equipment_name,
             e.equipment_type, e.manufacturer, e.model_number, e.rated_capacity,
             e.installation_date, e.operational_status
             FROM equipment e JOIN facilities f ON f.facility_id=e.facility_id WHERE 1=1"""
    params = []
    if facility_id is not None:
        sql += " AND e.facility_id=%s"; params.append(facility_id)
    return query(sql + " ORDER BY e.equipment_id", params)


@app.get("/api/sensors/readings")
def sensor_readings(sensor_id: Optional[int] = None, facility_id: Optional[int] = None,
                    limit: int = Query(default=500, ge=1, le=5000)):
    sql = """SELECT sr.reading_id, sr.sensor_id, s.sensor_type, sr.reading_value,
             sr.unit_of_measurement, sr.reading_status, sr.reading_timestamp,
             e.equipment_name, e.facility_id, f.facility_name, f.facility_type
             FROM sensor_readings sr JOIN sensors s ON s.sensor_id=sr.sensor_id
             JOIN equipment e ON e.equipment_id=s.equipment_id
             JOIN facilities f ON f.facility_id=e.facility_id WHERE 1=1"""
    params = []
    if sensor_id is not None:
        sql += " AND sr.sensor_id=%s"; params.append(sensor_id)
    if facility_id is not None:
        sql += " AND e.facility_id=%s"; params.append(facility_id)
    sql += " ORDER BY sr.reading_timestamp DESC LIMIT %s"; params.append(limit)
    return query(sql, params)


@app.get("/api/sensors")
def sensors(facility_id: Optional[int] = None):
    sql = """SELECT s.sensor_id, s.sensor_type, s.model, s.status, e.equipment_id,
             e.equipment_name, e.facility_id, f.facility_name
             FROM sensors s JOIN equipment e ON e.equipment_id=s.equipment_id
             JOIN facilities f ON f.facility_id=e.facility_id WHERE 1=1"""
    params = []
    if facility_id is not None:
        sql += " AND f.facility_id=%s"; params.append(facility_id)
    return query(sql + " ORDER BY s.sensor_id", params)


@app.post("/api/maintenance", status_code=201)
def create_maintenance(item: MaintenanceCreate):
    return query("""INSERT INTO maintenance_records (equipment_id, engineer_id, maintenance_type,
                description, maintenance_date, completion_date, maintenance_status, cost)
                VALUES (%s,%s,%s,%s,%s,%s,%s,%s)
                RETURNING maintenance_id, equipment_id, engineer_id, maintenance_type, description,
                maintenance_date, completion_date, maintenance_status, cost""",
                 (item.equipment_id, item.engineer_id, item.maintenance_type, item.description,
                  item.maintenance_date, item.completion_date, item.maintenance_status, item.cost), one=True)


@app.get("/api/maintenance")
def maintenance(overdue_only: bool = False):
    sql = """SELECT m.maintenance_id, m.equipment_id, e.equipment_name, f.facility_name,
             m.maintenance_type, m.description, m.maintenance_date, m.completion_date,
             m.maintenance_status, m.cost, en.engineer_name,
             (m.maintenance_status IN ('Scheduled','In Progress') AND m.maintenance_date < CURRENT_DATE) AS is_overdue
             FROM maintenance_records m JOIN equipment e ON e.equipment_id=m.equipment_id
             JOIN facilities f ON f.facility_id=e.facility_id
             LEFT JOIN maintenance_engineers en ON en.engineer_id=m.engineer_id WHERE 1=1"""
    if overdue_only:
        sql += " AND m.maintenance_status IN ('Scheduled','In Progress') AND m.maintenance_date < CURRENT_DATE"
    return query(sql + " ORDER BY m.maintenance_date")


@app.get("/api/analytics/energy")
def energy_stats():
    return query("""SELECT f.facility_id, f.facility_name, f.facility_type,
             COALESCE(SUM(sr.reading_value) FILTER (WHERE s.sensor_type='ENERGY_GENERATION'),0) AS generated_mwh,
             COUNT(sr.reading_id) FILTER (WHERE s.sensor_type='ENERGY_GENERATION') AS generation_readings,
             MAX(sr.reading_timestamp) FILTER (WHERE s.sensor_type='ENERGY_GENERATION') AS latest_reading
             FROM facilities f LEFT JOIN equipment e ON e.facility_id=f.facility_id
             LEFT JOIN sensors s ON s.equipment_id=e.equipment_id
             LEFT JOIN sensor_readings sr ON sr.sensor_id=s.sensor_id
             GROUP BY f.facility_id, f.facility_name, f.facility_type ORDER BY f.facility_name""")


@app.get("/api/analytics/daily-energy")
def daily_energy(days: int = Query(default=7, ge=1, le=90)):
    return query("""SELECT date_trunc('day', sr.reading_timestamp) AS day,
             f.facility_name, f.facility_type, SUM(sr.reading_value) AS generated_mwh
             FROM sensor_readings sr JOIN sensors s ON s.sensor_id=sr.sensor_id
             JOIN equipment e ON e.equipment_id=s.equipment_id
             JOIN facilities f ON f.facility_id=e.facility_id
             WHERE s.sensor_type='ENERGY_GENERATION' AND sr.reading_timestamp >= NOW() - (%s * INTERVAL '1 day')
             GROUP BY 1,2,3 ORDER BY 1""", (days,))


@app.get("/api/alerts/anomalies")
def anomalies(limit: int = Query(default=100, ge=1, le=1000)):
    # Transparent rule-based thresholds suitable for a classroom demonstration.
    return query("""SELECT * FROM (
             SELECT sr.reading_id, sr.sensor_id, s.sensor_type, sr.reading_value,
                    sr.unit_of_measurement, sr.reading_timestamp, e.equipment_name,
                    f.facility_id, f.facility_name,
                    CASE
                      WHEN s.sensor_type='TEMPERATURE' AND sr.reading_value > 45 THEN 'High temperature'
                      WHEN s.sensor_type='WIND_SPEED' AND sr.reading_value > 25 THEN 'Wind speed outside expected range'
                      WHEN s.sensor_type='SOLAR_IRRADIANCE' AND sr.reading_value > 1200 THEN 'Solar irradiance too high'
                      WHEN s.sensor_type='BATTERY_CHARGE' AND (sr.reading_value < 10 OR sr.reading_value > 100) THEN 'Battery charge outside safe range'
                      WHEN s.sensor_type='BATTERY_HEALTH' AND sr.reading_value < 75 THEN 'Low battery health'
                      WHEN s.sensor_type='EQUIPMENT_VIBRATION' AND sr.reading_value > 6 THEN 'High equipment vibration'
                      WHEN s.sensor_type='VOLTAGE' AND (sr.reading_value < 210 OR sr.reading_value > 450) THEN 'Voltage outside expected range'
                      WHEN sr.reading_status IN ('Invalid','Suspect') THEN 'Sensor marked invalid/suspect'
                    END AS alert_reason
             FROM sensor_readings sr JOIN sensors s ON s.sensor_id=sr.sensor_id
             JOIN equipment e ON e.equipment_id=s.equipment_id
             JOIN facilities f ON f.facility_id=e.facility_id
             ) q WHERE alert_reason IS NOT NULL ORDER BY reading_timestamp DESC LIMIT %s""", (limit,))


@app.get("/api/agreements")
def agreements():
    return query("""SELECT a.agreement_id, f.facility_name, c.company_name, a.agreement_start_date,
             a.agreement_end_date, a.contracted_capacity_mw, a.tariff_per_mwh, a.agreement_status
             FROM supply_agreements a JOIN facilities f ON f.facility_id=a.facility_id
             JOIN distribution_companies c ON c.company_id=a.company_id ORDER BY a.agreement_id""")


@app.get("/api/inspections")
def inspections():
    return query("""SELECT i.inspection_id, f.facility_name, a.agency_name, i.inspection_date,
             i.inspection_type, i.compliance_status, i.findings, i.corrective_action, i.next_inspection_date
             FROM regulatory_inspections i JOIN facilities f ON f.facility_id=i.facility_id
             LEFT JOIN regulatory_agencies a ON a.agency_id=i.agency_id ORDER BY i.inspection_date DESC""")


@app.get("/api/carbon-credits")
def carbon_credits():
    return query("""SELECT c.credit_id, f.facility_name, c.reporting_period_start, c.reporting_period_end,
             c.energy_generated_mwh, c.estimated_emissions_avoided_tonnes, c.credits_issued,
             c.issue_date, c.verification_status, c.certification_standard
             FROM carbon_credits c JOIN facilities f ON f.facility_id=c.facility_id ORDER BY c.credit_id DESC""")
