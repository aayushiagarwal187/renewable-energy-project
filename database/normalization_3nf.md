# Renewable Energy Farm Management System — 3NF Normalization Analysis

## Overview

This document demonstrates that every table in the schema satisfies **Third Normal Form (3NF)**.

For each table:
1. The **primary key** is identified.
2. **Candidate keys** are noted where applicable.
3. Important **functional dependencies** (FDs) are listed.
4. **1NF**, **2NF**, and **3NF** compliance is verified.
5. Eliminated redundancies are explained.

---

## 1. `regions`

**Primary Key:** `region_id`

**Functional Dependencies:**
- `region_id → region_name, state, country, created_at`

**1NF:** ✅ All columns are atomic. No repeating groups. Each row represents one region.

**2NF:** ✅ The PK is a single attribute (`region_id`). Partial dependencies are impossible with a single-column key.

**3NF:** ✅ No transitive dependencies. `region_name`, `state`, and `country` all depend directly on `region_id` — none determines another non-key attribute.

**Redundancy Avoided:** Region information is stored once and referenced by `facilities` via FK, rather than repeating region_name, state, and country in every facility row.

---

## 2. `facilities`

**Primary Key:** `facility_id`

**Functional Dependencies:**
- `facility_id → facility_name, facility_type, location, installed_capacity_mw, operational_status, commissioning_date, region_id, created_at`

**1NF:** ✅ All columns are atomic. `facility_type` is a single enumerated value (not a comma-separated list). Each row represents one facility.

**2NF:** ✅ Single-column PK — no partial dependencies possible.

**3NF:** ✅ Previously, if `region_name → state, country` were stored here, there would be a transitive dependency: `facility_id → region_name → state`. This is eliminated by extracting region data into the `regions` table and storing only `region_id` (an FK) here.

**Redundancy Avoided:**
- Region details (state, country) are not repeated per facility.
- Subtype-specific attributes (panel_count, turbine_count, etc.) are stored in separate subtype tables, not as nullable columns here.

---

## 3. `solar_farms` (EER Subtype)

**Primary Key:** `facility_id` (also FK → `facilities`)

**Functional Dependencies:**
- `facility_id → panel_count, panel_type, tracking_type`

**1NF:** ✅ All columns atomic. One row per solar facility.

**2NF:** ✅ Single-column PK.

**3NF:** ✅ No transitive dependencies. `panel_type` and `tracking_type` are independent descriptive attributes of the solar facility — `panel_type` does not determine `tracking_type` or vice versa.

**Redundancy Avoided:** Solar-specific attributes are not stored as nullable columns in the `facilities` supertype table. This avoids NULLs for wind, hydro, and battery facilities, and avoids inapplicable columns.

---

## 4. `wind_farms` (EER Subtype)

**Primary Key:** `facility_id`

**Functional Dependencies:**
- `facility_id → turbine_count, turbine_type, hub_height`

**1NF:** ✅ All columns atomic.

**2NF:** ✅ Single-column PK.

**3NF:** ✅ `turbine_type` does not determine `hub_height` (different installations of the same turbine type may have different hub heights). No transitive dependencies.

**Redundancy Avoided:** Same rationale as `solar_farms` — wind-specific data separated from the supertype.

---

## 5. `hydroelectric_stations` (EER Subtype)

**Primary Key:** `facility_id`

**Functional Dependencies:**
- `facility_id → dam_name, water_source, reservoir_capacity`

**1NF:** ✅ All columns atomic.

**2NF:** ✅ Single-column PK.

**3NF:** ✅ `dam_name` does not determine `water_source` (a dam could theoretically be on different water sources in different contexts). No transitive dependencies.

**Redundancy Avoided:** Hydro-specific attributes isolated in subtype table.

---

## 6. `battery_storage_units` (EER Subtype)

**Primary Key:** `facility_id`

**Functional Dependencies:**
- `facility_id → battery_capacity, battery_technology, charge_level`

**1NF:** ✅ All columns atomic.

**2NF:** ✅ Single-column PK.

**3NF:** ✅ `battery_technology` (e.g., Lithium-Ion) does not determine `battery_capacity` (different installations have different capacities). No transitive dependencies.

**Redundancy Avoided:** Battery-specific attributes isolated in subtype table.

---

## 7. `equipment`

**Primary Key:** `equipment_id`

**Functional Dependencies:**
- `equipment_id → facility_id, equipment_name, equipment_type, manufacturer, model_number, rated_capacity, installation_date, operational_status, created_at`

**1NF:** ✅ All columns atomic. Each row represents one equipment unit.

**2NF:** ✅ Single-column PK — no partial dependencies.

**3NF:** ✅ Potential transitive dependency concern: does `model_number → manufacturer`? In practice, a model number alone may not uniquely determine a manufacturer across all manufacturers. We store both as independent attributes of the equipment. If a `products` catalog were needed, it would be a separate table — but that is beyond the scope of this project.

No other transitive dependencies exist. `facility_id` is a reference (FK), not a determinant of other non-key attributes.

**Redundancy Avoided:** Facility details (name, type, location) are not duplicated in equipment rows — only `facility_id` (FK) is stored.

---

## 8. `sensors`

**Primary Key:** `sensor_id`

**Functional Dependencies:**
- `sensor_id → equipment_id, sensor_type, model, installation_date, status, created_at`

**1NF:** ✅ All columns atomic. `sensor_type` is a single enumerated value.

**2NF:** ✅ Single-column PK.

**3NF:** ✅ No transitive dependencies. `sensor_type` does not determine `model` (multiple models can measure the same quantity). `equipment_id` is a reference, not a determinant of descriptive attributes.

**Redundancy Avoided:** Sensor metadata is stored once, not repeated in every sensor_reading row. Without this table, each of the potentially millions of readings would carry sensor_type, model, and status — enormous redundancy.

---

## 9. `sensor_readings`

**Primary Key:** `(reading_timestamp, reading_id)` — composite key required by TimescaleDB.

**Candidate Key:** `reading_id` alone would be unique (BIGSERIAL), but TimescaleDB requires the time-partitioning column in the PK.

**Functional Dependencies:**
- `reading_id → sensor_id, reading_value, unit_of_measurement, reading_status, reading_timestamp`
- `(reading_timestamp, reading_id) → sensor_id, reading_value, unit_of_measurement, reading_status`

**1NF:** ✅ All columns atomic. Each row is one reading at one point in time.

**2NF:** ✅ All non-key attributes depend on the full composite key. `reading_id` alone determines all attributes, so the composite key `(reading_timestamp, reading_id)` trivially satisfies 2NF (there are no attributes that depend on only `reading_timestamp` but not `reading_id`).

**3NF:** ✅ No transitive dependencies among non-key attributes. `sensor_id` does not determine `reading_value` (different readings from the same sensor produce different values). `unit_of_measurement` could be argued to depend on `sensor_id` → `sensor_type`, but since `sensor_type` is not stored in this table (it's in `sensors`), there is no transitive path within this relation.

**Redundancy Avoided:**
- `sensor_type`, `model`, and `status` are NOT stored per reading — they come from the `sensors` table via join.
- `equipment_id` is NOT duplicated — it's available through `sensors.equipment_id`.

---

## 10. `maintenance_engineers`

**Primary Key:** `engineer_id`

**Candidate Key:** `email` (UNIQUE constraint)

**Functional Dependencies:**
- `engineer_id → engineer_name, phone, email, specialization, hire_date, created_at`
- `email → engineer_id, engineer_name, phone, specialization, hire_date, created_at`

**1NF:** ✅ All columns atomic.

**2NF:** ✅ Single-column PK.

**3NF:** ✅ No transitive dependencies. Name, phone, specialization, and hire_date all depend directly on `engineer_id`.

**Redundancy Avoided:** Engineer details are stored once, not repeated in every maintenance record. Without this table, each maintenance_record would contain engineer_name, phone, email, and specialization — violating 3NF through transitive dependency (`maintenance_id → engineer_id → engineer_name`).

---

## 11. `maintenance_records`

**Primary Key:** `maintenance_id`

**Functional Dependencies:**
- `maintenance_id → equipment_id, engineer_id, maintenance_type, description, maintenance_date, completion_date, maintenance_status, cost, created_at`

**1NF:** ✅ All columns atomic. `maintenance_type` is a single value (not a list).

**2NF:** ✅ Single-column PK.

**3NF:** ✅ No transitive dependencies. `equipment_id` and `engineer_id` are foreign keys (references), not determinants of other non-key attributes in this table. `maintenance_type` does not determine `cost` (different jobs of the same type have different costs).

**Redundancy Avoided:**
- Equipment details (name, type, manufacturer) are NOT stored — referenced via `equipment_id`.
- Engineer details (name, phone, email) are NOT stored — referenced via `engineer_id`.

**Partial/Transitive Dependencies Eliminated:**
- If `engineer_name` and `engineer_phone` were stored in this table alongside `engineer_id`, we would have: `maintenance_id → engineer_id → engineer_name, engineer_phone` (transitive dependency). This is eliminated by the separate `maintenance_engineers` table.

---

## 12. `distribution_companies`

**Primary Key:** `company_id`

**Candidate Key:** `license_number` (UNIQUE constraint)

**Functional Dependencies:**
- `company_id → company_name, contact_person, email, phone, region, address, license_number, created_at`
- `license_number → company_id, company_name, contact_person, ...` (all attributes)

**1NF:** ✅ All columns atomic.

**2NF:** ✅ Single-column PK.

**3NF:** ✅ No transitive dependencies. Each attribute depends directly on `company_id`.

**Redundancy Avoided:** Company details are stored once, not repeated in every supply_agreement row.

---

## 13. `supply_agreements`

**Primary Key:** `agreement_id`

**Functional Dependencies:**
- `agreement_id → facility_id, company_id, agreement_start_date, agreement_end_date, contracted_capacity_mw, tariff_per_mwh, agreement_status, created_at`

**1NF:** ✅ All columns atomic.

**2NF:** ✅ Single-column PK.

**3NF:** ✅ `facility_id` and `company_id` are foreign keys. Neither determines the other non-key attributes (the same facility can have different tariffs in different agreements). No transitive dependencies.

**Redundancy Avoided:**
- Facility details (name, type, capacity) are NOT stored — referenced via `facility_id`.
- Company details (name, address, license) are NOT stored — referenced via `company_id`.

---

## 14. `regulatory_agencies`

**Primary Key:** `agency_id`

**Functional Dependencies:**
- `agency_id → agency_name, agency_type, address, phone, email, created_at`

**1NF:** ✅ All columns atomic.

**2NF:** ✅ Single-column PK.

**3NF:** ✅ No transitive dependencies.

**Redundancy Avoided:** Agency details stored once, not repeated in every inspection record.

---

## 15. `regulatory_inspections`

**Primary Key:** `inspection_id`

**Functional Dependencies:**
- `inspection_id → facility_id, agency_id, inspection_date, inspection_type, compliance_status, findings, corrective_action, next_inspection_date, created_at`

**1NF:** ✅ All columns atomic.

**2NF:** ✅ Single-column PK.

**3NF:** ✅ `facility_id` and `agency_id` are references, not determinants of other columns. `inspection_type` does not determine `compliance_status` (the same type of inspection can yield different outcomes).

**Transitive Dependency Eliminated:** Without `regulatory_agencies`, storing `agency_name`, `agency_type`, and `agency_address` here would create: `inspection_id → agency_id → agency_name, agency_type`. Eliminated by the separate table.

---

## 16. `carbon_credits`

**Primary Key:** `credit_id`

**Functional Dependencies:**
- `credit_id → facility_id, reporting_period_start, reporting_period_end, energy_generated_mwh, estimated_emissions_avoided_tonnes, credits_issued, issue_date, verification_status, certification_standard, created_at`

**1NF:** ✅ All columns atomic.

**2NF:** ✅ Single-column PK.

**3NF:** ✅ `facility_id` is a reference. `certification_standard` does not determine `credits_issued` (different reporting periods under the same standard yield different credit amounts). No transitive dependencies.

**Design Note:** `energy_generated_mwh` is stored here even though energy generation data exists in `sensor_readings` because:
- Carbon credit records represent **verified, audited totals** for a specific reporting period, which may differ from raw sensor aggregations.
- This is a justified business requirement, not a derivable field in the general case.

---

## Summary Table

| Table | PK | Candidate Keys | 1NF | 2NF | 3NF | Key Redundancy Eliminated |
|---|---|---|---|---|---|---|
| `regions` | `region_id` | — | ✅ | ✅ | ✅ | Region details not in facilities |
| `facilities` | `facility_id` | — | ✅ | ✅ | ✅ | Subtypes extracted; region extracted |
| `solar_farms` | `facility_id` | — | ✅ | ✅ | ✅ | Solar attrs not in supertype |
| `wind_farms` | `facility_id` | — | ✅ | ✅ | ✅ | Wind attrs not in supertype |
| `hydroelectric_stations` | `facility_id` | — | ✅ | ✅ | ✅ | Hydro attrs not in supertype |
| `battery_storage_units` | `facility_id` | — | ✅ | ✅ | ✅ | Battery attrs not in supertype |
| `equipment` | `equipment_id` | — | ✅ | ✅ | ✅ | Facility details not duplicated |
| `sensors` | `sensor_id` | — | ✅ | ✅ | ✅ | Sensor metadata not in readings |
| `sensor_readings` | `(reading_timestamp, reading_id)` | `reading_id` | ✅ | ✅ | ✅ | Sensor attrs not per reading |
| `maintenance_engineers` | `engineer_id` | `email` | ✅ | ✅ | ✅ | Engineer details not in records |
| `maintenance_records` | `maintenance_id` | — | ✅ | ✅ | ✅ | Equipment/engineer not duplicated |
| `distribution_companies` | `company_id` | `license_number` | ✅ | ✅ | ✅ | Company details not in agreements |
| `supply_agreements` | `agreement_id` | — | ✅ | ✅ | ✅ | Facility/company not duplicated |
| `regulatory_agencies` | `agency_id` | — | ✅ | ✅ | ✅ | Agency details not in inspections |
| `regulatory_inspections` | `inspection_id` | — | ✅ | ✅ | ✅ | Facility/agency not duplicated |
| `carbon_credits` | `credit_id` | — | ✅ | ✅ | ✅ | Facility details not duplicated |

**All 16 tables satisfy Third Normal Form (3NF).**
