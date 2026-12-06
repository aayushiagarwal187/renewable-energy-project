# Renewable Energy Farm Management System — Schema Documentation

## Overview

This document describes the complete database schema for the Renewable Energy Farm Management System. The schema is implemented on **TimescaleDB (PostgreSQL)** and follows **Third Normal Form (3NF)** with an **EER supertype/subtype pattern** for facility types.

**Total Tables: 16**

---

## Table Summary

| # | Table Name | Purpose | PK | Notable FKs |
|---|---|---|---|---|
| 1 | `regions` | Geographic region data | `region_id` | — |
| 2 | `facilities` | Supertype for all facility types | `facility_id` | `region_id → regions` |
| 3 | `solar_farms` | EER subtype: solar-specific attributes | `facility_id` | `facility_id → facilities` |
| 4 | `wind_farms` | EER subtype: wind-specific attributes | `facility_id` | `facility_id → facilities` |
| 5 | `hydroelectric_stations` | EER subtype: hydro-specific attributes | `facility_id` | `facility_id → facilities` |
| 6 | `battery_storage_units` | EER subtype: battery-specific attributes | `facility_id` | `facility_id → facilities` |
| 7 | `equipment` | Generation units and equipment | `equipment_id` | `facility_id → facilities` |
| 8 | `sensors` | IoT sensor metadata | `sensor_id` | `equipment_id → equipment` |
| 9 | `sensor_readings` | Time-series sensor data (hypertable) | `(reading_timestamp, reading_id)` | `sensor_id → sensors` |
| 10 | `maintenance_engineers` | Engineer personnel records | `engineer_id` | — |
| 11 | `maintenance_records` | Equipment maintenance activities | `maintenance_id` | `equipment_id → equipment`, `engineer_id → maintenance_engineers` |
| 12 | `distribution_companies` | Electricity distribution companies | `company_id` | — |
| 13 | `supply_agreements` | Electricity supply contracts | `agreement_id` | `facility_id → facilities`, `company_id → distribution_companies` |
| 14 | `regulatory_agencies` | Government regulatory bodies | `agency_id` | — |
| 15 | `regulatory_inspections` | Compliance inspection records | `inspection_id` | `facility_id → facilities`, `agency_id → regulatory_agencies` |
| 16 | `carbon_credits` | Carbon credit issuance records | `credit_id` | `facility_id → facilities` |

---

## Detailed Table Descriptions

### 1. `regions`

| Column | Type | Nullable | Default | Constraints |
|---|---|---|---|---|
| `region_id` | SERIAL | NO | auto-increment | PK |
| `region_name` | VARCHAR(100) | NO | — | — |
| `state` | VARCHAR(100) | YES | — | — |
| `country` | VARCHAR(100) | NO | `'India'` | — |
| `created_at` | TIMESTAMPTZ | NO | `NOW()` | — |

**Indexes:** `idx_regions_name` on `region_name`

---

### 2. `facilities`

| Column | Type | Nullable | Default | Constraints |
|---|---|---|---|---|
| `facility_id` | SERIAL | NO | auto-increment | PK |
| `facility_name` | VARCHAR(150) | NO | — | — |
| `facility_type` | VARCHAR(20) | NO | — | CHECK: `SOLAR`, `WIND`, `HYDRO`, `BATTERY_STORAGE` |
| `location` | VARCHAR(200) | YES | — | — |
| `installed_capacity_mw` | DECIMAL(15,2) | YES | — | CHECK: `≥ 0` |
| `operational_status` | VARCHAR(20) | NO | `'Active'` | CHECK: `Active`, `Inactive`, `Under Maintenance`, `Decommissioned` |
| `commissioning_date` | DATE | YES | — | — |
| `region_id` | INTEGER | YES | — | FK → `regions(region_id)` |
| `created_at` | TIMESTAMPTZ | NO | `NOW()` | — |

**Indexes:** `idx_facilities_type`, `idx_facilities_status`, `idx_facilities_region`

---

### 3. `solar_farms` (EER Subtype)

| Column | Type | Nullable | Default | Constraints |
|---|---|---|---|---|
| `facility_id` | INTEGER | NO | — | PK, FK → `facilities(facility_id)` |
| `panel_count` | INTEGER | YES | — | CHECK: `> 0` |
| `panel_type` | VARCHAR(100) | YES | — | — |
| `tracking_type` | VARCHAR(50) | YES | — | — |

---

### 4. `wind_farms` (EER Subtype)

| Column | Type | Nullable | Default | Constraints |
|---|---|---|---|---|
| `facility_id` | INTEGER | NO | — | PK, FK → `facilities(facility_id)` |
| `turbine_count` | INTEGER | YES | — | CHECK: `> 0` |
| `turbine_type` | VARCHAR(100) | YES | — | — |
| `hub_height` | DECIMAL(10,2) | YES | — | CHECK: `> 0` |

---

### 5. `hydroelectric_stations` (EER Subtype)

| Column | Type | Nullable | Default | Constraints |
|---|---|---|---|---|
| `facility_id` | INTEGER | NO | — | PK, FK → `facilities(facility_id)` |
| `dam_name` | VARCHAR(150) | YES | — | — |
| `water_source` | VARCHAR(100) | YES | — | — |
| `reservoir_capacity` | DECIMAL(15,2) | YES | — | CHECK: `≥ 0` |

---

### 6. `battery_storage_units` (EER Subtype)

| Column | Type | Nullable | Default | Constraints |
|---|---|---|---|---|
| `facility_id` | INTEGER | NO | — | PK, FK → `facilities(facility_id)` |
| `battery_capacity` | DECIMAL(15,2) | YES | — | CHECK: `≥ 0` |
| `battery_technology` | VARCHAR(100) | YES | — | — |
| `charge_level` | DECIMAL(5,2) | YES | — | CHECK: `0–100` |

---

### 7. `equipment`

| Column | Type | Nullable | Default | Constraints |
|---|---|---|---|---|
| `equipment_id` | SERIAL | NO | auto-increment | PK |
| `facility_id` | INTEGER | NO | — | FK → `facilities(facility_id)` |
| `equipment_name` | VARCHAR(150) | NO | — | — |
| `equipment_type` | VARCHAR(50) | YES | — | — |
| `manufacturer` | VARCHAR(150) | YES | — | — |
| `model_number` | VARCHAR(100) | YES | — | — |
| `rated_capacity` | DECIMAL(15,2) | YES | — | CHECK: `≥ 0` |
| `installation_date` | DATE | YES | — | — |
| `operational_status` | VARCHAR(20) | NO | `'Active'` | CHECK: valid statuses |
| `created_at` | TIMESTAMPTZ | NO | `NOW()` | — |

**Indexes:** `idx_equipment_facility`, `idx_equipment_type`, `idx_equipment_status`

---

### 8. `sensors`

| Column | Type | Nullable | Default | Constraints |
|---|---|---|---|---|
| `sensor_id` | SERIAL | NO | auto-increment | PK |
| `equipment_id` | INTEGER | NO | — | FK → `equipment(equipment_id)` |
| `sensor_type` | VARCHAR(50) | NO | — | CHECK: 10 valid types |
| `model` | VARCHAR(100) | YES | — | — |
| `installation_date` | DATE | YES | — | — |
| `status` | VARCHAR(20) | NO | `'Active'` | CHECK: `Active`, `Inactive`, `Faulty` |
| `created_at` | TIMESTAMPTZ | NO | `NOW()` | — |

**Valid sensor types:** `ENERGY_GENERATION`, `SOLAR_IRRADIANCE`, `WIND_SPEED`, `WATER_FLOW`, `TEMPERATURE`, `BATTERY_CHARGE`, `BATTERY_HEALTH`, `VOLTAGE`, `CURRENT`, `EQUIPMENT_VIBRATION`

**Indexes:** `idx_sensors_equipment`, `idx_sensors_type`

---

### 9. `sensor_readings` (TimescaleDB Hypertable)

| Column | Type | Nullable | Default | Constraints |
|---|---|---|---|---|
| `reading_id` | BIGSERIAL | NO | auto-increment | Part of composite PK |
| `sensor_id` | INTEGER | NO | — | FK → `sensors(sensor_id)` |
| `reading_value` | DECIMAL(15,4) | NO | — | — |
| `unit_of_measurement` | VARCHAR(30) | NO | — | — |
| `reading_status` | VARCHAR(20) | NO | `'Valid'` | CHECK: `Valid`, `Invalid`, `Suspect` |
| `reading_timestamp` | TIMESTAMPTZ | NO | `NOW()` | Part of composite PK |

**Primary Key:** `(reading_timestamp, reading_id)` — composite PK required by TimescaleDB (time column must be included).

**Hypertable:** Partitioned by `reading_timestamp` with 7-day chunk interval.

**Indexes:** `idx_sr_sensor_time(sensor_id, reading_timestamp DESC)`, `idx_sr_timestamp(reading_timestamp DESC)`

---

### 10. `maintenance_engineers`

| Column | Type | Nullable | Default | Constraints |
|---|---|---|---|---|
| `engineer_id` | SERIAL | NO | auto-increment | PK |
| `engineer_name` | VARCHAR(150) | NO | — | — |
| `phone` | VARCHAR(20) | YES | — | — |
| `email` | VARCHAR(100) | YES | — | UNIQUE |
| `specialization` | VARCHAR(100) | YES | — | — |
| `hire_date` | DATE | YES | — | — |
| `created_at` | TIMESTAMPTZ | NO | `NOW()` | — |

---

### 11. `maintenance_records`

| Column | Type | Nullable | Default | Constraints |
|---|---|---|---|---|
| `maintenance_id` | SERIAL | NO | auto-increment | PK |
| `equipment_id` | INTEGER | NO | — | FK → `equipment(equipment_id)` |
| `engineer_id` | INTEGER | YES | — | FK → `maintenance_engineers(engineer_id)` |
| `maintenance_type` | VARCHAR(30) | NO | — | CHECK: `PREVENTIVE`, `CORRECTIVE`, `EMERGENCY` |
| `description` | VARCHAR(500) | YES | — | — |
| `maintenance_date` | DATE | NO | — | — |
| `completion_date` | DATE | YES | — | CHECK: `≥ maintenance_date` |
| `maintenance_status` | VARCHAR(20) | NO | `'Scheduled'` | CHECK: 4 valid statuses |
| `cost` | DECIMAL(15,2) | YES | — | CHECK: `≥ 0` |
| `created_at` | TIMESTAMPTZ | NO | `NOW()` | — |

**Indexes:** `idx_mr_equipment`, `idx_mr_engineer`, `idx_mr_date`, `idx_mr_status`

---

### 12. `distribution_companies`

| Column | Type | Nullable | Default | Constraints |
|---|---|---|---|---|
| `company_id` | SERIAL | NO | auto-increment | PK |
| `company_name` | VARCHAR(150) | NO | — | — |
| `contact_person` | VARCHAR(150) | YES | — | — |
| `email` | VARCHAR(100) | YES | — | — |
| `phone` | VARCHAR(20) | YES | — | — |
| `region` | VARCHAR(100) | YES | — | — |
| `address` | VARCHAR(255) | YES | — | — |
| `license_number` | VARCHAR(50) | YES | — | UNIQUE |
| `created_at` | TIMESTAMPTZ | NO | `NOW()` | — |

---

### 13. `supply_agreements`

| Column | Type | Nullable | Default | Constraints |
|---|---|---|---|---|
| `agreement_id` | SERIAL | NO | auto-increment | PK |
| `facility_id` | INTEGER | NO | — | FK → `facilities(facility_id)` |
| `company_id` | INTEGER | NO | — | FK → `distribution_companies(company_id)` |
| `agreement_start_date` | DATE | NO | — | — |
| `agreement_end_date` | DATE | YES | — | CHECK: `≥ start_date` |
| `contracted_capacity_mw` | DECIMAL(15,2) | YES | — | CHECK: `> 0` |
| `tariff_per_mwh` | DECIMAL(10,4) | YES | — | CHECK: `> 0` |
| `agreement_status` | VARCHAR(20) | NO | `'Active'` | CHECK: 4 valid statuses |
| `created_at` | TIMESTAMPTZ | NO | `NOW()` | — |

**Indexes:** `idx_sa_facility`, `idx_sa_company`, `idx_sa_status`

---

### 14. `regulatory_agencies`

| Column | Type | Nullable | Default | Constraints |
|---|---|---|---|---|
| `agency_id` | SERIAL | NO | auto-increment | PK |
| `agency_name` | VARCHAR(150) | NO | — | — |
| `agency_type` | VARCHAR(100) | YES | — | — |
| `address` | VARCHAR(255) | YES | — | — |
| `phone` | VARCHAR(20) | YES | — | — |
| `email` | VARCHAR(100) | YES | — | — |
| `created_at` | TIMESTAMPTZ | NO | `NOW()` | — |

---

### 15. `regulatory_inspections`

| Column | Type | Nullable | Default | Constraints |
|---|---|---|---|---|
| `inspection_id` | SERIAL | NO | auto-increment | PK |
| `facility_id` | INTEGER | NO | — | FK → `facilities(facility_id)` |
| `agency_id` | INTEGER | YES | — | FK → `regulatory_agencies(agency_id)` |
| `inspection_date` | DATE | NO | — | — |
| `inspection_type` | VARCHAR(100) | YES | — | — |
| `compliance_status` | VARCHAR(20) | NO | `'Pending'` | CHECK: 4 valid statuses |
| `findings` | VARCHAR(500) | YES | — | — |
| `corrective_action` | VARCHAR(500) | YES | — | — |
| `next_inspection_date` | DATE | YES | — | CHECK: `≥ inspection_date` |
| `created_at` | TIMESTAMPTZ | NO | `NOW()` | — |

**Indexes:** `idx_ri_facility`, `idx_ri_agency`, `idx_ri_date`

---

### 16. `carbon_credits`

| Column | Type | Nullable | Default | Constraints |
|---|---|---|---|---|
| `credit_id` | SERIAL | NO | auto-increment | PK |
| `facility_id` | INTEGER | NO | — | FK → `facilities(facility_id)` |
| `reporting_period_start` | DATE | NO | — | — |
| `reporting_period_end` | DATE | NO | — | CHECK: `≥ start` |
| `energy_generated_mwh` | DECIMAL(15,2) | YES | — | CHECK: `≥ 0` |
| `estimated_emissions_avoided_tonnes` | DECIMAL(15,2) | YES | — | CHECK: `≥ 0` |
| `credits_issued` | DECIMAL(15,2) | YES | — | CHECK: `≥ 0` |
| `issue_date` | DATE | YES | — | — |
| `verification_status` | VARCHAR(20) | NO | `'Pending'` | CHECK: 4 valid statuses |
| `certification_standard` | VARCHAR(100) | YES | — | — |
| `created_at` | TIMESTAMPTZ | NO | `NOW()` | — |

**Indexes:** `idx_cc_facility`, `idx_cc_period`, `idx_cc_verification`

---

## Assumptions

1. **Facility names** are NOT assumed globally unique — multiple facilities may share similar names across different regions.
2. **Region** is modeled as a separate entity (consistent with lab record) to store state and country without redundancy.
3. **EER subtypes** use the shared-primary-key pattern: the subtype PK is also an FK to the supertype, with ON DELETE CASCADE.
4. **Equipment** generalizes the lab record's `GENERATION_UNIT` to also cover inverters, transformers, and other devices.
5. **Sensors** are separate from readings to avoid repeating sensor metadata in every time-series row.
6. **sensor_readings** uses a TimescaleDB hypertable with a composite PK `(reading_timestamp, reading_id)` as required by TimescaleDB's partitioning.
7. **Maintenance engineers** are modeled independently (consistent with lab record) to avoid transitive dependencies in maintenance records.
8. **Regulatory agencies** are modeled independently (consistent with lab record) to avoid transitive dependencies in inspection records.
9. **Carbon credits** allow NULL `credits_issued` and `issue_date` for pending/unverified records.
10. **ON DELETE RESTRICT** is used for equipment, supply agreements, inspections, and carbon credits to prevent accidental deletion of parent records with historical data.
