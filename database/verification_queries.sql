-- ============================================================
-- Renewable Energy Farm Management System — Verification Queries
-- ============================================================
-- All queries are non-destructive (SELECT only).
-- Execute after schema.sql and sample_data.sql.
-- ============================================================

-- ============================================================
-- 1. VERIFY ALL TABLES EXIST
-- ============================================================

SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_type = 'BASE TABLE'
ORDER BY table_name;

-- ============================================================
-- 2. VERIFY COLUMN DETAILS FOR KEY TABLES
-- ============================================================

SELECT table_name, column_name, data_type, is_nullable, column_default
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name IN ('facilities', 'equipment', 'sensor_readings',
                     'maintenance_records', 'supply_agreements')
ORDER BY table_name, ordinal_position;

-- ============================================================
-- 3. VERIFY PRIMARY KEYS
-- ============================================================

SELECT tc.table_name, kcu.column_name, tc.constraint_name
FROM information_schema.table_constraints tc
JOIN information_schema.key_column_usage kcu
    ON tc.constraint_name = kcu.constraint_name
    AND tc.table_schema = kcu.table_schema
WHERE tc.constraint_type = 'PRIMARY KEY'
  AND tc.table_schema = 'public'
ORDER BY tc.table_name;

-- ============================================================
-- 4. VERIFY FOREIGN KEYS
-- ============================================================

SELECT
    tc.constraint_name,
    tc.table_name AS child_table,
    kcu.column_name AS child_column,
    ccu.table_name AS parent_table,
    ccu.column_name AS parent_column
FROM information_schema.table_constraints AS tc
JOIN information_schema.key_column_usage AS kcu
    ON tc.constraint_name = kcu.constraint_name
    AND tc.table_schema = kcu.table_schema
JOIN information_schema.constraint_column_usage AS ccu
    ON tc.constraint_name = ccu.constraint_name
    AND tc.table_schema = ccu.table_schema
WHERE tc.constraint_type = 'FOREIGN KEY'
  AND tc.table_schema = 'public'
ORDER BY tc.table_name, tc.constraint_name;

-- ============================================================
-- 5. VERIFY CHECK CONSTRAINTS
-- ============================================================

SELECT tc.table_name, tc.constraint_name, cc.check_clause
FROM information_schema.table_constraints tc
JOIN information_schema.check_constraints cc
    ON tc.constraint_name = cc.constraint_name
    AND tc.constraint_schema = cc.constraint_schema
WHERE tc.constraint_type = 'CHECK'
  AND tc.table_schema = 'public'
  AND tc.constraint_name NOT LIKE '%_not_null'
ORDER BY tc.table_name, tc.constraint_name;

-- ============================================================
-- 6. VERIFY TIMESCALEDB HYPERTABLE
-- ============================================================

SELECT hypertable_schema, hypertable_name, num_dimensions,
       num_chunks, compression_enabled
FROM timescaledb_information.hypertables
WHERE hypertable_name = 'sensor_readings';

-- ============================================================
-- 7. JOIN: Facilities → Equipment
-- ============================================================

SELECT f.facility_name, f.facility_type, e.equipment_name,
       e.equipment_type, e.rated_capacity
FROM facilities f
JOIN equipment e ON f.facility_id = e.facility_id
ORDER BY f.facility_name, e.equipment_name;

-- ============================================================
-- 8. JOIN: Equipment → Sensors → Sensor Readings
-- ============================================================

SELECT e.equipment_name, s.sensor_type, sr.reading_value,
       sr.unit_of_measurement, sr.reading_timestamp
FROM equipment e
JOIN sensors s ON e.equipment_id = s.equipment_id
JOIN sensor_readings sr ON s.sensor_id = sr.sensor_id
ORDER BY e.equipment_name, sr.reading_timestamp
LIMIT 20;

-- ============================================================
-- 9. Maintenance Records with Engineer and Equipment Details
-- ============================================================

SELECT mr.maintenance_id, e.equipment_name, me.engineer_name,
       mr.maintenance_type, mr.maintenance_status, mr.maintenance_date,
       mr.cost
FROM maintenance_records mr
JOIN equipment e ON mr.equipment_id = e.equipment_id
LEFT JOIN maintenance_engineers me ON mr.engineer_id = me.engineer_id
ORDER BY mr.maintenance_date DESC;

-- ============================================================
-- 10. JOIN: Supply Agreements → Facilities + Companies
-- ============================================================

SELECT sa.agreement_id, f.facility_name, dc.company_name,
       sa.contracted_capacity_mw, sa.tariff_per_mwh,
       sa.agreement_start_date, sa.agreement_end_date,
       sa.agreement_status
FROM supply_agreements sa
JOIN facilities f ON sa.facility_id = f.facility_id
JOIN distribution_companies dc ON sa.company_id = dc.company_id
ORDER BY sa.agreement_start_date;

-- ============================================================
-- 11. Regulatory Inspections with Facility and Agency Details
-- ============================================================

SELECT ri.inspection_id, f.facility_name, ra.agency_name,
       ri.inspection_date, ri.inspection_type,
       ri.compliance_status, ri.findings
FROM regulatory_inspections ri
JOIN facilities f ON ri.facility_id = f.facility_id
LEFT JOIN regulatory_agencies ra ON ri.agency_id = ra.agency_id
ORDER BY ri.inspection_date DESC;

-- ============================================================
-- 12. Carbon Credits with Facility Details
-- ============================================================

SELECT cc.credit_id, f.facility_name, cc.reporting_period_start,
       cc.reporting_period_end, cc.energy_generated_mwh,
       cc.estimated_emissions_avoided_tonnes, cc.credits_issued,
       cc.verification_status
FROM carbon_credits cc
JOIN facilities f ON cc.facility_id = f.facility_id
ORDER BY cc.reporting_period_start DESC;

-- ============================================================
-- 13. Sensor Readings Filtered by Time Range
-- ============================================================

SELECT sr.reading_id, s.sensor_type, sr.reading_value,
       sr.unit_of_measurement, sr.reading_timestamp
FROM sensor_readings sr
JOIN sensors s ON sr.sensor_id = s.sensor_id
WHERE sr.reading_timestamp >= '2026-10-18 00:00:00+05:30'
  AND sr.reading_timestamp <  '2026-10-19 00:00:00+05:30'
ORDER BY sr.reading_timestamp;

-- ============================================================
-- 14. EER Subtype Join: Facility + Solar Farm Details
-- ============================================================

SELECT f.facility_name, f.installed_capacity_mw,
       sf.panel_count, sf.panel_type, sf.tracking_type
FROM facilities f
JOIN solar_farms sf ON f.facility_id = sf.facility_id;

-- ============================================================
-- 15. Aggregate: Total Equipment per Facility
-- ============================================================

SELECT f.facility_name, f.facility_type, COUNT(e.equipment_id) AS total_equipment
FROM facilities f
LEFT JOIN equipment e ON f.facility_id = e.facility_id
GROUP BY f.facility_id, f.facility_name, f.facility_type
ORDER BY total_equipment DESC;

-- ============================================================
-- 16. Aggregate: Total Maintenance Cost per Facility
-- ============================================================

SELECT f.facility_name,
       COUNT(mr.maintenance_id) AS total_activities,
       COALESCE(SUM(mr.cost), 0) AS total_cost
FROM facilities f
JOIN equipment e ON f.facility_id = e.facility_id
LEFT JOIN maintenance_records mr ON e.equipment_id = mr.equipment_id
GROUP BY f.facility_id, f.facility_name
HAVING COUNT(mr.maintenance_id) > 0
ORDER BY total_cost DESC;

-- ============================================================
-- 17. Row Counts Summary
-- ============================================================

SELECT 'regions' AS table_name, COUNT(*) AS row_count FROM regions
UNION ALL SELECT 'facilities', COUNT(*) FROM facilities
UNION ALL SELECT 'solar_farms', COUNT(*) FROM solar_farms
UNION ALL SELECT 'wind_farms', COUNT(*) FROM wind_farms
UNION ALL SELECT 'hydroelectric_stations', COUNT(*) FROM hydroelectric_stations
UNION ALL SELECT 'battery_storage_units', COUNT(*) FROM battery_storage_units
UNION ALL SELECT 'equipment', COUNT(*) FROM equipment
UNION ALL SELECT 'sensors', COUNT(*) FROM sensors
UNION ALL SELECT 'sensor_readings', COUNT(*) FROM sensor_readings
UNION ALL SELECT 'maintenance_engineers', COUNT(*) FROM maintenance_engineers
UNION ALL SELECT 'maintenance_records', COUNT(*) FROM maintenance_records
UNION ALL SELECT 'distribution_companies', COUNT(*) FROM distribution_companies
UNION ALL SELECT 'supply_agreements', COUNT(*) FROM supply_agreements
UNION ALL SELECT 'regulatory_agencies', COUNT(*) FROM regulatory_agencies
UNION ALL SELECT 'regulatory_inspections', COUNT(*) FROM regulatory_inspections
UNION ALL SELECT 'carbon_credits', COUNT(*) FROM carbon_credits
ORDER BY table_name;

-- Display the 10 most recent sensor readings
SELECT
    reading_id,
    sensor_id,
    reading_value,
    reading_timestamp
FROM sensor_readings
ORDER BY reading_timestamp DESC
LIMIT 10;