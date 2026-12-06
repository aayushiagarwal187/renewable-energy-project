-- ============================================================
-- energy_queries.sql
-- Energy generation, sensor history and equipment performance
-- Run with: python database/run_sql.py database/energy_queries.sql
-- Note: date_trunc works on any PostgreSQL. On TimescaleDB you can use
--   time_bucket('1 day', reading_timestamp) instead (built for hypertables).
-- ============================================================

-- ---------- A. ENERGY GENERATION ----------

-- A1. Total energy generated per facility
SELECT f.facility_id, f.facility_name, f.facility_type,
       COALESCE(SUM(sr.reading_value), 0) AS total_generated_mwh,
       COUNT(sr.reading_id)               AS readings
FROM facilities f
LEFT JOIN equipment e        ON e.facility_id = f.facility_id
LEFT JOIN sensors s          ON s.equipment_id = e.equipment_id AND s.sensor_type = 'ENERGY_GENERATION'
LEFT JOIN sensor_readings sr ON sr.sensor_id = s.sensor_id
GROUP BY f.facility_id, f.facility_name, f.facility_type
ORDER BY total_generated_mwh DESC;

-- A2. Daily generation per facility
SELECT date_trunc('day', sr.reading_timestamp) AS day,
       f.facility_name,
       SUM(sr.reading_value) AS generated_mwh
FROM sensor_readings sr
JOIN sensors s    ON s.sensor_id = sr.sensor_id
JOIN equipment e  ON e.equipment_id = s.equipment_id
JOIN facilities f ON f.facility_id = e.facility_id
WHERE s.sensor_type = 'ENERGY_GENERATION'
GROUP BY 1, 2
ORDER BY 1, 2;

-- A3. Generation by technology type
SELECT f.facility_type,
       SUM(sr.reading_value) AS generated_mwh,
       AVG(sr.reading_value) AS avg_reading_mwh
FROM sensor_readings sr
JOIN sensors s    ON s.sensor_id = sr.sensor_id
JOIN equipment e  ON e.equipment_id = s.equipment_id
JOIN facilities f ON f.facility_id = e.facility_id
WHERE s.sensor_type = 'ENERGY_GENERATION'
GROUP BY f.facility_type
ORDER BY generated_mwh DESC;

-- ---------- B. SENSOR HISTORY ----------

-- B1. Last 20 readings across all sensors
SELECT sr.reading_timestamp, f.facility_name, e.equipment_name,
       s.sensor_type, sr.reading_value, sr.unit_of_measurement, sr.reading_status
FROM sensor_readings sr
JOIN sensors s    ON s.sensor_id = sr.sensor_id
JOIN equipment e  ON e.equipment_id = s.equipment_id
JOIN facilities f ON f.facility_id = e.facility_id
ORDER BY sr.reading_timestamp DESC
LIMIT 20;

-- B2. Reading count, average, min and max per sensor type
SELECT s.sensor_type, COUNT(*) AS readings,
       ROUND(AVG(sr.reading_value)::numeric, 2) AS avg_value,
       MIN(sr.reading_value) AS min_value,
       MAX(sr.reading_value) AS max_value
FROM sensor_readings sr
JOIN sensors s ON s.sensor_id = sr.sensor_id
GROUP BY s.sensor_type
ORDER BY s.sensor_type;

-- B3. Readings from the last 24 hours (time-range filter)
SELECT sr.reading_timestamp, s.sensor_type, sr.reading_value, sr.unit_of_measurement
FROM sensor_readings sr
JOIN sensors s ON s.sensor_id = sr.sensor_id
WHERE sr.reading_timestamp >= NOW() - INTERVAL '24 hours'
ORDER BY sr.reading_timestamp DESC;

-- ---------- C. EQUIPMENT PERFORMANCE ----------

-- C1. Equipment with number of sensors and readings
SELECT e.equipment_id, e.equipment_name, f.facility_name, e.operational_status,
       COUNT(DISTINCT s.sensor_id) AS sensors,
       COUNT(sr.reading_id)        AS readings
FROM equipment e
JOIN facilities f ON f.facility_id = e.facility_id
LEFT JOIN sensors s          ON s.equipment_id = e.equipment_id
LEFT JOIN sensor_readings sr ON sr.sensor_id = s.sensor_id
GROUP BY e.equipment_id, e.equipment_name, f.facility_name, e.operational_status
ORDER BY readings DESC;

-- C2. Equipment with out-of-range temperature or vibration readings
-- (returns rows only after the simulator has produced high values)
SELECT e.equipment_name, f.facility_name, s.sensor_type,
       COUNT(*) AS out_of_range_readings,
       MAX(sr.reading_value) AS peak_value
FROM sensor_readings sr
JOIN sensors s    ON s.sensor_id = sr.sensor_id
JOIN equipment e  ON e.equipment_id = s.equipment_id
JOIN facilities f ON f.facility_id = e.facility_id
WHERE (s.sensor_type = 'TEMPERATURE' AND sr.reading_value > 45)
   OR (s.sensor_type = 'EQUIPMENT_VIBRATION' AND sr.reading_value > 6)
GROUP BY e.equipment_name, f.facility_name, s.sensor_type
ORDER BY out_of_range_readings DESC;

-- C3. Maintenance history and cost per equipment
SELECT e.equipment_name, f.facility_name,
       COUNT(m.maintenance_id) AS maintenance_jobs,
       COALESCE(SUM(m.cost), 0) AS total_cost,
       COUNT(*) FILTER (WHERE m.maintenance_status IN ('Scheduled','In Progress')
                          AND m.maintenance_date < CURRENT_DATE) AS overdue_jobs
FROM equipment e
JOIN facilities f ON f.facility_id = e.facility_id
LEFT JOIN maintenance_records m ON m.equipment_id = e.equipment_id
GROUP BY e.equipment_name, f.facility_name
ORDER BY total_cost DESC;
