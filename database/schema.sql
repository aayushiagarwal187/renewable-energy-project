-- ============================================================
-- Renewable Energy Farm Management System — Database Schema
-- ============================================================
-- Database:    TimescaleDB (PostgreSQL)
-- Version:     1.0
-- Created:     2026-10-20
-- Description: Complete 3NF-normalized schema for managing
--              renewable energy facilities, equipment, IoT
--              sensors, maintenance, distribution agreements,
--              regulatory compliance, and carbon credits.
--
-- CONVENTIONS (aligned with Assignment 2 Lab Record):
--   - Explicit constraint names (pk_, fk_, chk_, uq_)
--   - Foreign keys reference parent primary keys
--   - CHECK constraints for enumerations and ranges
--   - DEFAULT values for status columns and timestamps
--   - created_at columns with DEFAULT NOW() for audit trails
--   - No destructive DROP/TRUNCATE/DELETE statements
--
-- EXECUTION:
--   This script is safe to review before execution.
--   Tables are created in dependency order.
--   Uses CREATE TABLE IF NOT EXISTS for idempotent runs.
--   Hypertable creation uses TimescaleDB extension.
-- ============================================================

BEGIN;

-- ============================================================
-- 0. EXTENSIONS
-- ============================================================
-- TimescaleDB is pre-installed on Timescale Cloud (v2.30.2).
-- The following ensures the extension is available.

CREATE EXTENSION IF NOT EXISTS timescaledb;

-- ============================================================
-- TABLE 1: regions
-- ============================================================
-- Purpose: Store geographic region information.
-- Justification: Extracted from facilities to eliminate
--   transitive dependency (facility → region_name → state/country).
--   Lab record models REGION as an independent entity.

CREATE TABLE IF NOT EXISTS regions (
    region_id       SERIAL,
    region_name     VARCHAR(100)  NOT NULL,
    state           VARCHAR(100),
    country         VARCHAR(100)  NOT NULL DEFAULT 'India',
    created_at      TIMESTAMPTZ   NOT NULL DEFAULT NOW(),

    CONSTRAINT pk_regions PRIMARY KEY (region_id)
);

-- Index for region lookups by name
CREATE INDEX IF NOT EXISTS idx_regions_name ON regions (region_name);

-- ============================================================
-- TABLE 2: facilities
-- ============================================================
-- Purpose: Supertype table for all renewable energy facilities.
-- EER Decision: The lab record uses a supertype/subtype model
--   with FACILITY as the supertype and SOLAR_FARM, WIND_FARM,
--   HYDROELECTRIC_STATION, BATTERY_ENERGY_STORAGE_UNIT as
--   subtypes. We retain this EER pattern because:
--     (a) Each facility type has distinct type-specific
--         attributes (panel_count vs turbine_count vs dam_name).
--     (b) Common attributes (name, location, capacity, status)
--         are stored once in the supertype, avoiding redundancy.
--     (c) Foreign keys from equipment, agreements, inspections,
--         and carbon_credits reference the single supertype PK.
--   The facility_type column acts as the discriminator.

CREATE TABLE IF NOT EXISTS facilities (
    facility_id         SERIAL,
    facility_name       VARCHAR(150)  NOT NULL,
    facility_type       VARCHAR(20)   NOT NULL,
    location            VARCHAR(200),
    installed_capacity_mw DECIMAL(15,2),
    operational_status  VARCHAR(20)   NOT NULL DEFAULT 'Active',
    commissioning_date  DATE,
    region_id           INTEGER,
    created_at          TIMESTAMPTZ   NOT NULL DEFAULT NOW(),

    CONSTRAINT pk_facilities PRIMARY KEY (facility_id),

    CONSTRAINT fk_facilities_region FOREIGN KEY (region_id)
        REFERENCES regions (region_id)
        ON UPDATE CASCADE ON DELETE SET NULL,

    CONSTRAINT chk_facilities_type CHECK (
        facility_type IN ('SOLAR', 'WIND', 'HYDRO', 'BATTERY_STORAGE')
    ),

    CONSTRAINT chk_facilities_status CHECK (
        operational_status IN ('Active', 'Inactive', 'Under Maintenance', 'Decommissioned')
    ),

    CONSTRAINT chk_facilities_capacity CHECK (
        installed_capacity_mw IS NULL OR installed_capacity_mw >= 0
    )
);

-- Index for filtering by type and status
CREATE INDEX IF NOT EXISTS idx_facilities_type ON facilities (facility_type);
CREATE INDEX IF NOT EXISTS idx_facilities_status ON facilities (operational_status);
CREATE INDEX IF NOT EXISTS idx_facilities_region ON facilities (region_id);

-- ============================================================
-- TABLE 3: solar_farms  (EER Subtype of facilities)
-- ============================================================
-- Purpose: Store attributes specific to solar facilities.
-- The PK (facility_id) is also an FK to facilities,
-- enforcing the supertype/subtype relationship.

CREATE TABLE IF NOT EXISTS solar_farms (
    facility_id     INTEGER,
    panel_count     INTEGER,
    panel_type      VARCHAR(100),
    tracking_type   VARCHAR(50),

    CONSTRAINT pk_solar_farms PRIMARY KEY (facility_id),

    CONSTRAINT fk_sf_facility FOREIGN KEY (facility_id)
        REFERENCES facilities (facility_id)
        ON UPDATE CASCADE ON DELETE CASCADE,

    CONSTRAINT chk_sf_panel_count CHECK (
        panel_count IS NULL OR panel_count > 0
    )
);

-- ============================================================
-- TABLE 4: wind_farms  (EER Subtype of facilities)
-- ============================================================
-- Purpose: Store attributes specific to wind facilities.

CREATE TABLE IF NOT EXISTS wind_farms (
    facility_id     INTEGER,
    turbine_count   INTEGER,
    turbine_type    VARCHAR(100),
    hub_height      DECIMAL(10,2),

    CONSTRAINT pk_wind_farms PRIMARY KEY (facility_id),

    CONSTRAINT fk_wf_facility FOREIGN KEY (facility_id)
        REFERENCES facilities (facility_id)
        ON UPDATE CASCADE ON DELETE CASCADE,

    CONSTRAINT chk_wf_turbine_count CHECK (
        turbine_count IS NULL OR turbine_count > 0
    ),

    CONSTRAINT chk_wf_hub_height CHECK (
        hub_height IS NULL OR hub_height > 0
    )
);

-- ============================================================
-- TABLE 5: hydroelectric_stations  (EER Subtype of facilities)
-- ============================================================
-- Purpose: Store attributes specific to hydroelectric facilities.

CREATE TABLE IF NOT EXISTS hydroelectric_stations (
    facility_id         INTEGER,
    dam_name            VARCHAR(150),
    water_source        VARCHAR(100),
    reservoir_capacity  DECIMAL(15,2),

    CONSTRAINT pk_hydro_stations PRIMARY KEY (facility_id),

    CONSTRAINT fk_hs_facility FOREIGN KEY (facility_id)
        REFERENCES facilities (facility_id)
        ON UPDATE CASCADE ON DELETE CASCADE,

    CONSTRAINT chk_hs_reservoir CHECK (
        reservoir_capacity IS NULL OR reservoir_capacity >= 0
    )
);

-- ============================================================
-- TABLE 6: battery_storage_units  (EER Subtype of facilities)
-- ============================================================
-- Purpose: Store attributes specific to battery storage facilities.

CREATE TABLE IF NOT EXISTS battery_storage_units (
    facility_id         INTEGER,
    battery_capacity    DECIMAL(15,2),
    battery_technology  VARCHAR(100),
    charge_level        DECIMAL(5,2),

    CONSTRAINT pk_battery_storage PRIMARY KEY (facility_id),

    CONSTRAINT fk_besu_facility FOREIGN KEY (facility_id)
        REFERENCES facilities (facility_id)
        ON UPDATE CASCADE ON DELETE CASCADE,

    CONSTRAINT chk_besu_capacity CHECK (
        battery_capacity IS NULL OR battery_capacity >= 0
    ),

    CONSTRAINT chk_besu_charge CHECK (
        charge_level IS NULL OR (charge_level >= 0 AND charge_level <= 100)
    )
);

-- ============================================================
-- TABLE 7: equipment
-- ============================================================
-- Purpose: Represent equipment and generation units belonging
--   to facilities (solar panels, wind turbines, generators,
--   battery units, inverters, transformers, etc.).
-- Lab record equivalent: GENERATION_UNIT with FK to FACILITY.

CREATE TABLE IF NOT EXISTS equipment (
    equipment_id        SERIAL,
    facility_id         INTEGER       NOT NULL,
    equipment_name      VARCHAR(150)  NOT NULL,
    equipment_type      VARCHAR(50),
    manufacturer        VARCHAR(150),
    model_number        VARCHAR(100),
    rated_capacity      DECIMAL(15,2),
    installation_date   DATE,
    operational_status  VARCHAR(20)   NOT NULL DEFAULT 'Active',
    created_at          TIMESTAMPTZ   NOT NULL DEFAULT NOW(),

    CONSTRAINT pk_equipment PRIMARY KEY (equipment_id),

    CONSTRAINT fk_eq_facility FOREIGN KEY (facility_id)
        REFERENCES facilities (facility_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,

    CONSTRAINT chk_eq_status CHECK (
        operational_status IN ('Active', 'Inactive', 'Under Maintenance', 'Decommissioned')
    ),

    CONSTRAINT chk_eq_capacity CHECK (
        rated_capacity IS NULL OR rated_capacity >= 0
    )
);

-- Indexes for equipment lookups
CREATE INDEX IF NOT EXISTS idx_equipment_facility ON equipment (facility_id);
CREATE INDEX IF NOT EXISTS idx_equipment_type ON equipment (equipment_type);
CREATE INDEX IF NOT EXISTS idx_equipment_status ON equipment (operational_status);

-- ============================================================
-- TABLE 8: sensors
-- ============================================================
-- Purpose: Store IoT sensor metadata independently from
--   readings. Lab record models IOT_SENSOR with FK to
--   GENERATION_UNIT, and SENSOR_READING with FK to IOT_SENSOR.
-- Justification: Separating sensors from readings avoids
--   repeating sensor_type, model, and status in every reading
--   row — essential for 3NF and time-series efficiency.

CREATE TABLE IF NOT EXISTS sensors (
    sensor_id           SERIAL,
    equipment_id        INTEGER       NOT NULL,
    sensor_type         VARCHAR(50)   NOT NULL,
    model               VARCHAR(100),
    installation_date   DATE,
    status              VARCHAR(20)   NOT NULL DEFAULT 'Active',
    created_at          TIMESTAMPTZ   NOT NULL DEFAULT NOW(),

    CONSTRAINT pk_sensors PRIMARY KEY (sensor_id),

    CONSTRAINT fk_sensor_equipment FOREIGN KEY (equipment_id)
        REFERENCES equipment (equipment_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,

    CONSTRAINT chk_sensor_type CHECK (
        sensor_type IN (
            'ENERGY_GENERATION', 'SOLAR_IRRADIANCE', 'WIND_SPEED',
            'WATER_FLOW', 'TEMPERATURE', 'BATTERY_CHARGE',
            'BATTERY_HEALTH', 'VOLTAGE', 'CURRENT', 'EQUIPMENT_VIBRATION'
        )
    ),

    CONSTRAINT chk_sensor_status CHECK (
        status IN ('Active', 'Inactive', 'Faulty')
    )
);

-- Indexes for sensor lookups
CREATE INDEX IF NOT EXISTS idx_sensors_equipment ON sensors (equipment_id);
CREATE INDEX IF NOT EXISTS idx_sensors_type ON sensors (sensor_type);

-- ============================================================
-- TABLE 9: sensor_readings  (TimescaleDB Hypertable)
-- ============================================================
-- Purpose: Store time-series measurements from IoT sensors.
-- Lab record equivalent: SENSOR_READING with composite PK
--   (sensor_id, reading_timestamp).
--
-- TimescaleDB Design:
--   - Hypertables require the time column in any UNIQUE or
--     PRIMARY KEY constraint.
--   - We use a composite PK (reading_timestamp, sensor_id,
--     reading_id) to satisfy TimescaleDB's partitioning
--     requirements while maintaining uniqueness.
--   - reading_id is a BIGSERIAL for global uniqueness.
--   - Foreign key sensor_id → sensors(sensor_id) is defined
--     to maintain referential integrity.

CREATE TABLE IF NOT EXISTS sensor_readings (
    reading_id          BIGSERIAL,
    sensor_id           INTEGER         NOT NULL,
    reading_value       DECIMAL(15,4)   NOT NULL,
    unit_of_measurement VARCHAR(30)     NOT NULL,
    reading_status      VARCHAR(20)     NOT NULL DEFAULT 'Valid',
    reading_timestamp   TIMESTAMPTZ     NOT NULL DEFAULT NOW(),

    CONSTRAINT pk_sensor_readings PRIMARY KEY (reading_timestamp, reading_id),

    CONSTRAINT fk_sr_sensor FOREIGN KEY (sensor_id)
        REFERENCES sensors (sensor_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,

    CONSTRAINT chk_sr_status CHECK (
        reading_status IN ('Valid', 'Invalid', 'Suspect')
    )
);

-- Indexes optimized for time-series queries
CREATE INDEX IF NOT EXISTS idx_sr_sensor_time
    ON sensor_readings (sensor_id, reading_timestamp DESC);
CREATE INDEX IF NOT EXISTS idx_sr_timestamp
    ON sensor_readings (reading_timestamp DESC);

-- ============================================================
-- TimescaleDB Hypertable Conversion
-- ============================================================
-- Convert sensor_readings to a hypertable partitioned by
-- reading_timestamp. The if_not_exists flag prevents errors
-- if already converted.
--
-- chunk_time_interval = 7 days (suitable for demo-scale data;
-- production systems may use 1 day for higher-volume ingestion).

SELECT create_hypertable(
    'sensor_readings',
    by_range('reading_timestamp', INTERVAL '7 days'),
    if_not_exists => TRUE
);

-- ============================================================
-- TABLE 10: maintenance_engineers
-- ============================================================
-- Purpose: Store maintenance engineer information independently.
-- Lab record equivalent: MAINTENANCE_ENGINEER.
-- Justification: Engineers are referenced from maintenance
--   records. Storing engineer details separately avoids
--   repeating name, phone, email, specialization in every
--   maintenance record — eliminating transitive dependencies.

CREATE TABLE IF NOT EXISTS maintenance_engineers (
    engineer_id         SERIAL,
    engineer_name       VARCHAR(150)  NOT NULL,
    phone               VARCHAR(20),
    email               VARCHAR(100),
    specialization      VARCHAR(100),
    hire_date           DATE,
    created_at          TIMESTAMPTZ   NOT NULL DEFAULT NOW(),

    CONSTRAINT pk_maintenance_engineers PRIMARY KEY (engineer_id),

    CONSTRAINT uq_engineers_email UNIQUE (email)
);

-- ============================================================
-- TABLE 11: maintenance_records
-- ============================================================
-- Purpose: Record equipment maintenance activities.
-- Lab record equivalent: MAINTENANCE_ACTIVITY with FK to
--   MAINTENANCE_ENGINEER and GENERATION_UNIT.

CREATE TABLE IF NOT EXISTS maintenance_records (
    maintenance_id      SERIAL,
    equipment_id        INTEGER       NOT NULL,
    engineer_id         INTEGER,
    maintenance_type    VARCHAR(30)   NOT NULL,
    description         VARCHAR(500),
    maintenance_date    DATE          NOT NULL,
    completion_date     DATE,
    maintenance_status  VARCHAR(20)   NOT NULL DEFAULT 'Scheduled',
    cost                DECIMAL(15,2),
    created_at          TIMESTAMPTZ   NOT NULL DEFAULT NOW(),

    CONSTRAINT pk_maintenance_records PRIMARY KEY (maintenance_id),

    CONSTRAINT fk_mr_equipment FOREIGN KEY (equipment_id)
        REFERENCES equipment (equipment_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,

    CONSTRAINT fk_mr_engineer FOREIGN KEY (engineer_id)
        REFERENCES maintenance_engineers (engineer_id)
        ON UPDATE CASCADE ON DELETE SET NULL,

    CONSTRAINT chk_mr_type CHECK (
        maintenance_type IN ('PREVENTIVE', 'CORRECTIVE', 'EMERGENCY')
    ),

    CONSTRAINT chk_mr_status CHECK (
        maintenance_status IN ('Scheduled', 'In Progress', 'Completed', 'Cancelled')
    ),

    CONSTRAINT chk_mr_cost CHECK (
        cost IS NULL OR cost >= 0
    ),

    CONSTRAINT chk_mr_dates CHECK (
        completion_date IS NULL OR completion_date >= maintenance_date
    )
);

-- Indexes for maintenance lookups
CREATE INDEX IF NOT EXISTS idx_mr_equipment ON maintenance_records (equipment_id);
CREATE INDEX IF NOT EXISTS idx_mr_engineer ON maintenance_records (engineer_id);
CREATE INDEX IF NOT EXISTS idx_mr_date ON maintenance_records (maintenance_date);
CREATE INDEX IF NOT EXISTS idx_mr_status ON maintenance_records (maintenance_status);

-- ============================================================
-- TABLE 12: distribution_companies
-- ============================================================
-- Purpose: Store electricity distribution company information.
-- Lab record equivalent: DISTRIBUTION_COMPANY.

CREATE TABLE IF NOT EXISTS distribution_companies (
    company_id          SERIAL,
    company_name        VARCHAR(150)  NOT NULL,
    contact_person      VARCHAR(150),
    email               VARCHAR(100),
    phone               VARCHAR(20),
    region              VARCHAR(100),
    address             VARCHAR(255),
    license_number      VARCHAR(50),
    created_at          TIMESTAMPTZ   NOT NULL DEFAULT NOW(),

    CONSTRAINT pk_distribution_companies PRIMARY KEY (company_id),

    CONSTRAINT uq_dc_license UNIQUE (license_number)
);

-- ============================================================
-- TABLE 13: supply_agreements
-- ============================================================
-- Purpose: Represent long-term electricity supply agreements
--   between facilities and distribution companies.
-- Lab record equivalent: SUPPLY_AGREEMENT with FK to FACILITY
--   and DISTRIBUTION_COMPANY.

CREATE TABLE IF NOT EXISTS supply_agreements (
    agreement_id            SERIAL,
    facility_id             INTEGER       NOT NULL,
    company_id              INTEGER       NOT NULL,
    agreement_start_date    DATE          NOT NULL,
    agreement_end_date      DATE,
    contracted_capacity_mw  DECIMAL(15,2),
    tariff_per_mwh          DECIMAL(10,4),
    agreement_status        VARCHAR(20)   NOT NULL DEFAULT 'Active',
    created_at              TIMESTAMPTZ   NOT NULL DEFAULT NOW(),

    CONSTRAINT pk_supply_agreements PRIMARY KEY (agreement_id),

    CONSTRAINT fk_sa_facility FOREIGN KEY (facility_id)
        REFERENCES facilities (facility_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,

    CONSTRAINT fk_sa_company FOREIGN KEY (company_id)
        REFERENCES distribution_companies (company_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,

    CONSTRAINT chk_sa_status CHECK (
        agreement_status IN ('Active', 'Expired', 'Terminated', 'Pending')
    ),

    CONSTRAINT chk_sa_capacity CHECK (
        contracted_capacity_mw IS NULL OR contracted_capacity_mw > 0
    ),

    CONSTRAINT chk_sa_tariff CHECK (
        tariff_per_mwh IS NULL OR tariff_per_mwh > 0
    ),

    CONSTRAINT chk_sa_dates CHECK (
        agreement_end_date IS NULL OR agreement_end_date >= agreement_start_date
    )
);

-- Indexes for supply agreement lookups
CREATE INDEX IF NOT EXISTS idx_sa_facility ON supply_agreements (facility_id);
CREATE INDEX IF NOT EXISTS idx_sa_company ON supply_agreements (company_id);
CREATE INDEX IF NOT EXISTS idx_sa_status ON supply_agreements (agreement_status);

-- ============================================================
-- TABLE 14: regulatory_agencies
-- ============================================================
-- Purpose: Store regulatory agency information independently.
-- Lab record equivalent: REGULATORY_AGENCY.
-- Justification: Agencies conduct multiple inspections across
--   facilities. Storing agency details separately avoids
--   repeating agency_name, type, address in every inspection.

CREATE TABLE IF NOT EXISTS regulatory_agencies (
    agency_id       SERIAL,
    agency_name     VARCHAR(150)  NOT NULL,
    agency_type     VARCHAR(100),
    address         VARCHAR(255),
    phone           VARCHAR(20),
    email           VARCHAR(100),
    created_at      TIMESTAMPTZ   NOT NULL DEFAULT NOW(),

    CONSTRAINT pk_regulatory_agencies PRIMARY KEY (agency_id)
);

-- ============================================================
-- TABLE 15: regulatory_inspections
-- ============================================================
-- Purpose: Store regulatory inspection and compliance records.
-- Lab record equivalent: COMPLIANCE_INSPECTION with FK to
--   FACILITY and REGULATORY_AGENCY.

CREATE TABLE IF NOT EXISTS regulatory_inspections (
    inspection_id       SERIAL,
    facility_id         INTEGER       NOT NULL,
    agency_id           INTEGER,
    inspection_date     DATE          NOT NULL,
    inspection_type     VARCHAR(100),
    compliance_status   VARCHAR(20)   NOT NULL DEFAULT 'Pending',
    findings            VARCHAR(500),
    corrective_action   VARCHAR(500),
    next_inspection_date DATE,
    created_at          TIMESTAMPTZ   NOT NULL DEFAULT NOW(),

    CONSTRAINT pk_regulatory_inspections PRIMARY KEY (inspection_id),

    CONSTRAINT fk_ri_facility FOREIGN KEY (facility_id)
        REFERENCES facilities (facility_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,

    CONSTRAINT fk_ri_agency FOREIGN KEY (agency_id)
        REFERENCES regulatory_agencies (agency_id)
        ON UPDATE CASCADE ON DELETE SET NULL,

    CONSTRAINT chk_ri_compliance CHECK (
        compliance_status IN ('Compliant', 'Non-Compliant', 'Pending', 'Conditional')
    ),

    CONSTRAINT chk_ri_next_date CHECK (
        next_inspection_date IS NULL OR next_inspection_date >= inspection_date
    )
);

-- Indexes for inspection lookups
CREATE INDEX IF NOT EXISTS idx_ri_facility ON regulatory_inspections (facility_id);
CREATE INDEX IF NOT EXISTS idx_ri_agency ON regulatory_inspections (agency_id);
CREATE INDEX IF NOT EXISTS idx_ri_date ON regulatory_inspections (inspection_date);

-- ============================================================
-- TABLE 16: carbon_credits
-- ============================================================
-- Purpose: Store carbon-credit issuance and reporting records.
-- Lab record equivalent: CARBON_CREDIT with FK to FACILITY.

CREATE TABLE IF NOT EXISTS carbon_credits (
    credit_id                       SERIAL,
    facility_id                     INTEGER       NOT NULL,
    reporting_period_start          DATE          NOT NULL,
    reporting_period_end            DATE          NOT NULL,
    energy_generated_mwh            DECIMAL(15,2),
    estimated_emissions_avoided_tonnes DECIMAL(15,2),
    credits_issued                  DECIMAL(15,2),
    issue_date                      DATE,
    verification_status             VARCHAR(20)   NOT NULL DEFAULT 'Pending',
    certification_standard          VARCHAR(100),
    created_at                      TIMESTAMPTZ   NOT NULL DEFAULT NOW(),

    CONSTRAINT pk_carbon_credits PRIMARY KEY (credit_id),

    CONSTRAINT fk_cc_facility FOREIGN KEY (facility_id)
        REFERENCES facilities (facility_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,

    CONSTRAINT chk_cc_verification CHECK (
        verification_status IN ('Pending', 'Verified', 'Rejected', 'Expired')
    ),

    CONSTRAINT chk_cc_period CHECK (
        reporting_period_end >= reporting_period_start
    ),

    CONSTRAINT chk_cc_energy CHECK (
        energy_generated_mwh IS NULL OR energy_generated_mwh >= 0
    ),

    CONSTRAINT chk_cc_emissions CHECK (
        estimated_emissions_avoided_tonnes IS NULL OR estimated_emissions_avoided_tonnes >= 0
    ),

    CONSTRAINT chk_cc_credits CHECK (
        credits_issued IS NULL OR credits_issued >= 0
    )
);

-- Indexes for carbon credit lookups
CREATE INDEX IF NOT EXISTS idx_cc_facility ON carbon_credits (facility_id);
CREATE INDEX IF NOT EXISTS idx_cc_period ON carbon_credits (reporting_period_start, reporting_period_end);
CREATE INDEX IF NOT EXISTS idx_cc_verification ON carbon_credits (verification_status);

COMMIT;

-- ============================================================
-- VERIFICATION SECTION
-- ============================================================
-- Non-destructive queries to confirm schema creation.

-- Verify all tables exist
SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_type = 'BASE TABLE'
ORDER BY table_name;

-- Verify foreign key constraints
SELECT
    tc.constraint_name,
    tc.table_name,
    kcu.column_name,
    ccu.table_name AS referenced_table,
    ccu.column_name AS referenced_column
FROM information_schema.table_constraints AS tc
JOIN information_schema.key_column_usage AS kcu
    ON tc.constraint_name = kcu.constraint_name
JOIN information_schema.constraint_column_usage AS ccu
    ON tc.constraint_name = ccu.constraint_name
WHERE tc.constraint_type = 'FOREIGN KEY'
  AND tc.table_schema = 'public'
ORDER BY tc.table_name, tc.constraint_name;

-- Verify TimescaleDB hypertable
SELECT hypertable_name, num_dimensions
FROM timescaledb_information.hypertables
WHERE hypertable_name = 'sensor_readings';

-- Count of tables created
SELECT COUNT(*) AS total_tables
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_type = 'BASE TABLE';
