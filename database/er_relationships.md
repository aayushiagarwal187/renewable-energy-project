# Renewable Energy Farm Management System — ER/EER Relationships

## Overview

This document describes the entities, relationships, cardinalities, and EER (Enhanced Entity-Relationship) design decisions for the database schema.

---

## Entity List

| Entity | Type | Description |
|---|---|---|
| `regions` | Regular Entity | Geographic regions where facilities are located |
| `facilities` | **EER Supertype** | All renewable energy facilities (supertype) |
| `solar_farms` | **EER Subtype** | Solar-specific attributes |
| `wind_farms` | **EER Subtype** | Wind-specific attributes |
| `hydroelectric_stations` | **EER Subtype** | Hydro-specific attributes |
| `battery_storage_units` | **EER Subtype** | Battery-specific attributes |
| `equipment` | Regular Entity | Equipment and generation units |
| `sensors` | Regular Entity | IoT sensor devices |
| `sensor_readings` | Regular Entity | Time-series measurements |
| `maintenance_engineers` | Regular Entity | Maintenance personnel |
| `maintenance_records` | Regular Entity | Maintenance activities |
| `distribution_companies` | Regular Entity | Electricity distribution companies |
| `supply_agreements` | **Associative Entity** | Supply contracts (resolves M:N) |
| `regulatory_agencies` | Regular Entity | Government regulatory bodies |
| `regulatory_inspections` | Regular Entity | Compliance inspection records |
| `carbon_credits` | Regular Entity | Carbon credit records |

---

## Relationships and Cardinalities

### R1: regions → facilities

```
REGION (1) ──────── (0..N) FACILITY
```

- **Cardinality:** One-to-Many (1:N)
- **Optionality:** A region may have zero or more facilities. A facility optionally belongs to a region (`region_id` is nullable).
- **FK:** `facilities.region_id → regions.region_id`
- **On Delete:** SET NULL (if a region is removed, facilities remain but lose their region reference)

---

### R2: facilities ↔ EER Subtypes

```
                    ┌── SOLAR_FARM
                    │
FACILITY (supertype)├── WIND_FARM
                    │
                    ├── HYDROELECTRIC_STATION
                    │
                    └── BATTERY_STORAGE_UNIT
```

- **EER Type:** Disjoint, partial specialization
- **Cardinality:** One-to-one (1:1) between supertype and each subtype
- **Discriminator:** `facilities.facility_type` (SOLAR, WIND, HYDRO, BATTERY_STORAGE)
- **Implementation:** Shared primary key — the subtype's PK is also the FK to the supertype
- **FK:** `solar_farms.facility_id → facilities.facility_id` (and similarly for other subtypes)
- **On Delete:** CASCADE (deleting the supertype row also deletes the subtype row)
- **Disjoint:** A facility can belong to at most one subtype (enforced by `facility_type` CHECK constraint in the supertype and application logic)
- **Partial:** Not every facility is required to have a subtype row (e.g., during initial data entry)

**Design Decision:** We chose the EER supertype/subtype pattern (consistent with the lab record) because:
1. Each facility type has **distinct attributes** (e.g., `panel_count` is meaningless for wind farms)
2. **Common attributes** (name, location, capacity, status) are shared and stored once
3. All other entities (equipment, agreements, inspections, credits) reference the **single supertype PK**, avoiding multiple FK targets

---

### R3: facilities → equipment

```
FACILITY (1) ──────── (0..N) EQUIPMENT
```

- **Cardinality:** One-to-Many (1:N)
- **Optionality:** A facility may have zero or more equipment units. Each equipment unit must belong to exactly one facility.
- **FK:** `equipment.facility_id → facilities.facility_id`
- **On Delete:** RESTRICT (cannot delete a facility that has equipment)

---

### R4: equipment → sensors

```
EQUIPMENT (1) ──────── (0..N) SENSOR
```

- **Cardinality:** One-to-Many (1:N)
- **Optionality:** An equipment unit may have zero or more sensors. Each sensor must be attached to exactly one equipment unit.
- **FK:** `sensors.equipment_id → equipment.equipment_id`
- **On Delete:** RESTRICT (cannot delete equipment that has sensors)

---

### R5: sensors → sensor_readings

```
SENSOR (1) ──────── (0..N) SENSOR_READING
```

- **Cardinality:** One-to-Many (1:N)
- **Optionality:** A sensor may have zero or more readings. Each reading must belong to exactly one sensor.
- **FK:** `sensor_readings.sensor_id → sensors.sensor_id`
- **On Delete:** RESTRICT (cannot delete a sensor that has readings)

**Full Chain:** `FACILITY → EQUIPMENT → SENSOR → SENSOR_READING`

---

### R6: equipment → maintenance_records

```
EQUIPMENT (1) ──────── (0..N) MAINTENANCE_RECORD
```

- **Cardinality:** One-to-Many (1:N)
- **Optionality:** An equipment unit may have zero or more maintenance records. Each record must reference exactly one equipment unit.
- **FK:** `maintenance_records.equipment_id → equipment.equipment_id`
- **On Delete:** RESTRICT

---

### R7: maintenance_engineers → maintenance_records

```
MAINTENANCE_ENGINEER (1) ──────── (0..N) MAINTENANCE_RECORD
```

- **Cardinality:** One-to-Many (1:N)
- **Optionality:** An engineer may have zero or more assigned records. A maintenance record optionally references an engineer (`engineer_id` is nullable — for cases where the engineer is not yet assigned).
- **FK:** `maintenance_records.engineer_id → maintenance_engineers.engineer_id`
- **On Delete:** SET NULL (if an engineer record is removed, historical maintenance records are preserved)

---

### R8: facilities ↔ distribution_companies (via supply_agreements)

```
FACILITY (1) ──── (0..N) SUPPLY_AGREEMENT (0..N) ──── (1) DISTRIBUTION_COMPANY
```

- **Cardinality:** Many-to-Many (M:N) resolved by `supply_agreements`
- **Optionality:**
  - A facility may have zero or more supply agreements
  - A distribution company may have zero or more supply agreements
  - Each agreement must reference exactly one facility and one company
- **Associative Entity:** `supply_agreements` resolves the M:N relationship and carries its own attributes (dates, capacity, tariff, status)
- **FK:** `supply_agreements.facility_id → facilities.facility_id`
- **FK:** `supply_agreements.company_id → distribution_companies.company_id`
- **On Delete:** RESTRICT on both sides

---

### R9: facilities → regulatory_inspections

```
FACILITY (1) ──────── (0..N) REGULATORY_INSPECTION
```

- **Cardinality:** One-to-Many (1:N)
- **Optionality:** A facility may have zero or more inspections. Each inspection must reference exactly one facility.
- **FK:** `regulatory_inspections.facility_id → facilities.facility_id`
- **On Delete:** RESTRICT

---

### R10: regulatory_agencies → regulatory_inspections

```
REGULATORY_AGENCY (1) ──────── (0..N) REGULATORY_INSPECTION
```

- **Cardinality:** One-to-Many (1:N)
- **Optionality:** An agency may conduct zero or more inspections. An inspection optionally references an agency (`agency_id` is nullable).
- **FK:** `regulatory_inspections.agency_id → regulatory_agencies.agency_id`
- **On Delete:** SET NULL

---

### R11: facilities → carbon_credits

```
FACILITY (1) ──────── (0..N) CARBON_CREDIT
```

- **Cardinality:** One-to-Many (1:N)
- **Optionality:** A facility may have zero or more carbon credit records. Each credit record must reference exactly one facility.
- **FK:** `carbon_credits.facility_id → facilities.facility_id`
- **On Delete:** RESTRICT

---

## ER Diagram (Mermaid)

```mermaid
erDiagram
    REGIONS ||--o{ FACILITIES : "located_in"
    FACILITIES ||--o| SOLAR_FARMS : "is_a"
    FACILITIES ||--o| WIND_FARMS : "is_a"
    FACILITIES ||--o| HYDROELECTRIC_STATIONS : "is_a"
    FACILITIES ||--o| BATTERY_STORAGE_UNITS : "is_a"
    FACILITIES ||--o{ EQUIPMENT : "contains"
    EQUIPMENT ||--o{ SENSORS : "has"
    SENSORS ||--o{ SENSOR_READINGS : "produces"
    EQUIPMENT ||--o{ MAINTENANCE_RECORDS : "maintained_by"
    MAINTENANCE_ENGINEERS ||--o{ MAINTENANCE_RECORDS : "performs"
    FACILITIES ||--o{ SUPPLY_AGREEMENTS : "party_to"
    DISTRIBUTION_COMPANIES ||--o{ SUPPLY_AGREEMENTS : "party_to"
    FACILITIES ||--o{ REGULATORY_INSPECTIONS : "inspected_in"
    REGULATORY_AGENCIES ||--o{ REGULATORY_INSPECTIONS : "conducts"
    FACILITIES ||--o{ CARBON_CREDITS : "earns"
```

---

## Many-to-Many Relationships

| Relationship | Entities | Resolved By |
|---|---|---|
| Facilities ↔ Distribution Companies | `facilities`, `distribution_companies` | `supply_agreements` (associative entity) |

`supply_agreements` is an **associative entity** that:
- Resolves the M:N relationship (one facility can supply to multiple companies; one company can receive from multiple facilities)
- Carries its own attributes (start_date, end_date, capacity, tariff, status)
- Has its own surrogate PK (`agreement_id`)

---

## EER Supertype/Subtype Summary

| Supertype | Subtypes | Discriminator | Specialization Type |
|---|---|---|---|
| `facilities` | `solar_farms`, `wind_farms`, `hydroelectric_stations`, `battery_storage_units` | `facility_type` | Disjoint, Partial |

**Disjoint:** A facility is at most one subtype (a solar farm cannot also be a wind farm).

**Partial:** Not every facility row is required to have a corresponding subtype row (though it should for completeness).

**Implementation:** Shared primary key pattern — the subtype PK is also the FK to the supertype, creating a 1:1 identifying relationship.

---

## Relationship Summary Table

| # | Relationship | Cardinality | Parent FK Action | Notes |
|---|---|---|---|---|
| R1 | `regions → facilities` | 1:N | SET NULL | Region is optional |
| R2 | `facilities → subtypes` | 1:1 | CASCADE | EER shared PK |
| R3 | `facilities → equipment` | 1:N | RESTRICT | Equipment must belong to facility |
| R4 | `equipment → sensors` | 1:N | RESTRICT | Sensors attached to equipment |
| R5 | `sensors → sensor_readings` | 1:N | RESTRICT | Readings from sensors |
| R6 | `equipment → maintenance_records` | 1:N | RESTRICT | Historical records preserved |
| R7 | `engineers → maintenance_records` | 1:N | SET NULL | Engineer optional |
| R8 | `facilities ↔ companies` | M:N | RESTRICT | Via supply_agreements |
| R9 | `facilities → inspections` | 1:N | RESTRICT | Historical records preserved |
| R10 | `agencies → inspections` | 1:N | SET NULL | Agency optional |
| R11 | `facilities → carbon_credits` | 1:N | RESTRICT | Historical records preserved |
