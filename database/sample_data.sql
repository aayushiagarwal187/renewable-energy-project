-- ============================================================
-- Renewable Energy Farm Management System — Sample Data
-- ============================================================
-- Description: Realistic sample records for college demo.
--              All foreign-key references are valid.
--              Insert order follows dependency order.
--
-- IMPORTANT: Review schema.sql and verify tables exist before
--            executing this file.
-- ============================================================

BEGIN;

-- ============================================================
-- 1. REGIONS
-- ============================================================

INSERT INTO regions (region_id, region_name, state, country) VALUES
    (1, 'Kutch', 'Gujarat', 'India'),
    (2, 'Jaisalmer', 'Rajasthan', 'India'),
    (3, 'Kanyakumari', 'Tamil Nadu', 'India'),
    (4, 'Idukki', 'Kerala', 'India'),
    (5, 'Ladakh', 'Ladakh', 'India');

-- Reset sequence to avoid conflicts on future inserts
SELECT setval('regions_region_id_seq', (SELECT MAX(region_id) FROM regions));

-- ============================================================
-- 2. FACILITIES (Supertype)
-- ============================================================

INSERT INTO facilities (facility_id, facility_name, facility_type, location, installed_capacity_mw, operational_status, commissioning_date, region_id) VALUES
    (1, 'Kutch Solar Park',          'SOLAR',           'Kutch, Gujarat',           250.00, 'Active',            '2022-03-15', 1),
    (2, 'Jaisalmer Wind Farm',       'WIND',            'Jaisalmer, Rajasthan',     150.00, 'Active',            '2021-07-20', 2),
    (3, 'Idukki Hydroelectric Plant','HYDRO',           'Idukki, Kerala',           780.00, 'Active',            '1976-06-04', 4),
    (4, 'Kutch Battery Storage',     'BATTERY_STORAGE', 'Kutch, Gujarat',            50.00, 'Active',            '2024-01-10', 1),
    (5, 'Ladakh Solar Station',      'SOLAR',           'Leh, Ladakh',              100.00, 'Active',            '2023-11-01', 5),
    (6, 'Kanyakumari Wind Park',     'WIND',            'Kanyakumari, Tamil Nadu',  200.00, 'Under Maintenance', '2019-05-12', 3);

SELECT setval('facilities_facility_id_seq', (SELECT MAX(facility_id) FROM facilities));

-- ============================================================
-- 3. EER SUBTYPE TABLES
-- ============================================================

-- Solar Farms
INSERT INTO solar_farms (facility_id, panel_count, panel_type, tracking_type) VALUES
    (1, 500000, 'Monocrystalline', 'Single-Axis Tracking'),
    (5, 200000, 'Polycrystalline', 'Fixed Tilt');

-- Wind Farms
INSERT INTO wind_farms (facility_id, turbine_count, turbine_type, hub_height) VALUES
    (2, 75,  'Horizontal Axis', 120.00),
    (6, 100, 'Horizontal Axis', 100.50);

-- Hydroelectric Stations
INSERT INTO hydroelectric_stations (facility_id, dam_name, water_source, reservoir_capacity) VALUES
    (3, 'Idukki Arch Dam', 'Periyar River', 1996.00);

-- Battery Storage Units
INSERT INTO battery_storage_units (facility_id, battery_capacity, battery_technology, charge_level) VALUES
    (4, 200.00, 'Lithium-Ion', 78.50);

-- ============================================================
-- 4. EQUIPMENT
-- ============================================================

INSERT INTO equipment (equipment_id, facility_id, equipment_name, equipment_type, manufacturer, model_number, rated_capacity, installation_date, operational_status) VALUES
    -- Solar park equipment
    (1,  1, 'Solar Panel Array A1',   'Solar Panel',  'Tata Power Solar', 'TP-400W',     0.40, '2022-03-15', 'Active'),
    (2,  1, 'Solar Inverter A1',      'Inverter',     'ABB',              'PVS-100',   100.00, '2022-03-15', 'Active'),
    (3,  1, 'Step-Up Transformer T1', 'Transformer',  'Siemens',          'SG-33kV',   250.00, '2022-03-15', 'Active'),
    -- Wind farm equipment
    (4,  2, 'Wind Turbine W1',        'Wind Turbine', 'Suzlon',           'S128-2.6',    2.60, '2021-07-20', 'Active'),
    (5,  2, 'Wind Turbine W2',        'Wind Turbine', 'Suzlon',           'S128-2.6',    2.60, '2021-07-20', 'Active'),
    (6,  2, 'Wind Inverter W1',       'Inverter',     'Vestas',           'VCS-50',     50.00, '2021-07-20', 'Active'),
    -- Hydro plant equipment
    (7,  3, 'Hydro Turbine H1',       'Hydro Turbine','BHEL',             'Francis-260',260.00,'1976-06-04', 'Active'),
    (8,  3, 'Hydro Generator H1',     'Generator',    'BHEL',             'HG-260',    260.00, '1976-06-04', 'Active'),
    -- Battery storage equipment
    (9,  4, 'Battery Bank B1',        'Battery Unit', 'Tesla',            'Megapack-2', 50.00, '2024-01-10', 'Active'),
    (10, 4, 'Battery Inverter B1',    'Inverter',     'Tesla',            'BI-50',      50.00, '2024-01-10', 'Active'),
    -- Ladakh solar
    (11, 5, 'Solar Panel Array L1',   'Solar Panel',  'Adani Solar',      'AS-500W',     0.50, '2023-11-01', 'Active'),
    (12, 5, 'Solar Inverter L1',      'Inverter',     'Huawei',           'SUN2000',   100.00, '2023-11-01', 'Active'),
    -- Kanyakumari wind
    (13, 6, 'Wind Turbine K1',        'Wind Turbine', 'Siemens Gamesa',   'SG-3.4',      3.40, '2019-05-12', 'Under Maintenance'),
    (14, 6, 'Wind Turbine K2',        'Wind Turbine', 'Siemens Gamesa',   'SG-3.4',      3.40, '2019-05-12', 'Active');

SELECT setval('equipment_equipment_id_seq', (SELECT MAX(equipment_id) FROM equipment));

-- ============================================================
-- 5. SENSORS
-- ============================================================

INSERT INTO sensors (sensor_id, equipment_id, sensor_type, model, installation_date, status) VALUES
    -- Solar Park sensors
    (1,  1,  'SOLAR_IRRADIANCE',   'Pyranometer-SMP10',   '2022-03-15', 'Active'),
    (2,  1,  'TEMPERATURE',        'Pt100-RTD',           '2022-03-15', 'Active'),
    (3,  2,  'ENERGY_GENERATION',  'PowerMeter-PM5100',   '2022-03-15', 'Active'),
    (4,  2,  'VOLTAGE',            'VoltSense-VS200',     '2022-03-15', 'Active'),
    -- Wind Farm sensors
    (5,  4,  'WIND_SPEED',         'Anemometer-A100',     '2021-07-20', 'Active'),
    (6,  4,  'ENERGY_GENERATION',  'PowerMeter-PM5200',   '2021-07-20', 'Active'),
    (7,  4,  'EQUIPMENT_VIBRATION','Vibration-VB300',     '2021-07-20', 'Active'),
    (8,  5,  'WIND_SPEED',         'Anemometer-A100',     '2021-07-20', 'Active'),
    -- Hydro Plant sensors
    (9,  7,  'WATER_FLOW',         'FlowMeter-FM400',     '1976-06-04', 'Active'),
    (10, 7,  'ENERGY_GENERATION',  'PowerMeter-PM5300',   '2005-09-10', 'Active'),
    (11, 8,  'CURRENT',            'CT-Sensor-500A',      '2005-09-10', 'Active'),
    -- Battery Storage sensors
    (12, 9,  'BATTERY_CHARGE',     'SOC-Monitor-BM1',     '2024-01-10', 'Active'),
    (13, 9,  'BATTERY_HEALTH',     'SOH-Monitor-BM2',     '2024-01-10', 'Active'),
    (14, 9,  'TEMPERATURE',        'Thermocouple-TC10',   '2024-01-10', 'Active'),
    -- Ladakh Solar sensors
    (15, 11, 'SOLAR_IRRADIANCE',   'Pyranometer-SMP11',   '2023-11-01', 'Active'),
    (16, 12, 'ENERGY_GENERATION',  'PowerMeter-PM5400',   '2023-11-01', 'Active'),
    -- Kanyakumari Wind sensors
    (17, 13, 'WIND_SPEED',         'Anemometer-A200',     '2019-05-12', 'Faulty'),
    (18, 14, 'ENERGY_GENERATION',  'PowerMeter-PM5500',   '2019-05-12', 'Active');

SELECT setval('sensors_sensor_id_seq', (SELECT MAX(sensor_id) FROM sensors));

-- ============================================================
-- 6. SENSOR READINGS (Time-Series Data)
-- ============================================================
-- A small set of sample readings for demo purposes.
-- The sensor simulator will generate continuous data.

INSERT INTO sensor_readings (sensor_id, reading_value, unit_of_measurement, reading_status, reading_timestamp) VALUES
    -- Solar irradiance readings (sensor 1)
    (1,  850.25, 'W/m2',  'Valid', '2026-10-18 06:00:00+05:30'),
    (1,  920.50, 'W/m2',  'Valid', '2026-10-18 09:00:00+05:30'),
    (1, 1050.00, 'W/m2',  'Valid', '2026-10-18 12:00:00+05:30'),
    (1,  780.75, 'W/m2',  'Valid', '2026-10-18 15:00:00+05:30'),
    (1,  120.30, 'W/m2',  'Valid', '2026-10-18 18:00:00+05:30'),
    -- Temperature readings (sensor 2)
    (2,   32.5,  'C',     'Valid', '2026-10-18 06:00:00+05:30'),
    (2,   38.2,  'C',     'Valid', '2026-10-18 12:00:00+05:30'),
    (2,   35.8,  'C',     'Valid', '2026-10-18 18:00:00+05:30'),
    -- Energy generation readings (sensor 3, inverter)
    (3,   45.20, 'MWh',   'Valid', '2026-10-18 09:00:00+05:30'),
    (3,   98.75, 'MWh',   'Valid', '2026-10-18 12:00:00+05:30'),
    (3,   62.40, 'MWh',   'Valid', '2026-10-18 15:00:00+05:30'),
    -- Wind speed readings (sensor 5)
    (5,   12.5,  'm/s',   'Valid', '2026-10-18 06:00:00+05:30'),
    (5,   18.3,  'm/s',   'Valid', '2026-10-18 12:00:00+05:30'),
    (5,   15.7,  'm/s',   'Valid', '2026-10-18 18:00:00+05:30'),
    -- Wind energy generation (sensor 6)
    (6,    1.80, 'MWh',   'Valid', '2026-10-18 06:00:00+05:30'),
    (6,    2.45, 'MWh',   'Valid', '2026-10-18 12:00:00+05:30'),
    -- Water flow readings (sensor 9)
    (9,  350.00, 'm3/s',  'Valid', '2026-10-18 06:00:00+05:30'),
    (9,  420.00, 'm3/s',  'Valid', '2026-10-18 12:00:00+05:30'),
    -- Battery charge level (sensor 12)
    (12,  78.50, '%',     'Valid', '2026-10-18 06:00:00+05:30'),
    (12,  65.20, '%',     'Valid', '2026-10-18 12:00:00+05:30'),
    (12,  82.00, '%',     'Valid', '2026-10-18 18:00:00+05:30'),
    -- Battery health (sensor 13)
    (13,  95.80, '%',     'Valid', '2026-10-18 12:00:00+05:30');

-- ============================================================
-- 7. MAINTENANCE ENGINEERS
-- ============================================================

INSERT INTO maintenance_engineers (engineer_id, engineer_name, phone, email, specialization, hire_date) VALUES
    (1, 'Rajesh Kumar',     '+91-9876543210', 'rajesh.kumar@energy.in',    'Solar Systems',        '2020-06-15'),
    (2, 'Priya Sharma',     '+91-9876543211', 'priya.sharma@energy.in',    'Wind Turbines',        '2019-03-20'),
    (3, 'Arun Nair',        '+91-9876543212', 'arun.nair@energy.in',       'Hydroelectric Systems','2015-08-10'),
    (4, 'Deepa Menon',      '+91-9876543213', 'deepa.menon@energy.in',     'Battery Storage',      '2023-02-01'),
    (5, 'Vikram Singh',     '+91-9876543214', 'vikram.singh@energy.in',    'Electrical Systems',   '2018-11-25');

SELECT setval('maintenance_engineers_engineer_id_seq', (SELECT MAX(engineer_id) FROM maintenance_engineers));

-- ============================================================
-- 8. MAINTENANCE RECORDS
-- ============================================================

INSERT INTO maintenance_records (maintenance_id, equipment_id, engineer_id, maintenance_type, description, maintenance_date, completion_date, maintenance_status, cost) VALUES
    (1, 1,  1, 'PREVENTIVE', 'Quarterly panel cleaning and inspection',           '2026-09-15', '2026-09-15', 'Completed',  15000.00),
    (2, 4,  2, 'CORRECTIVE', 'Gearbox oil replacement after vibration alert',     '2026-09-20', '2026-09-22', 'Completed',  85000.00),
    (3, 7,  3, 'PREVENTIVE', 'Annual turbine runner inspection',                  '2026-10-01', '2026-10-03', 'Completed', 120000.00),
    (4, 9,  4, 'PREVENTIVE', 'Battery cell balancing and thermal check',          '2026-10-10', NULL,          'In Progress', 45000.00),
    (5, 13, 2, 'EMERGENCY',  'Blade crack detected — emergency shutdown and repair','2026-10-15', NULL,        'In Progress',250000.00),
    (6, 2,  1, 'PREVENTIVE', 'Inverter firmware update and performance test',     '2026-11-01', NULL,          'Scheduled',  10000.00),
    (7, 5,  2, 'PREVENTIVE', 'Wind turbine W2 annual bearing inspection',         '2026-11-05', NULL,          'Scheduled',  35000.00);

SELECT setval('maintenance_records_maintenance_id_seq', (SELECT MAX(maintenance_id) FROM maintenance_records));

-- ============================================================
-- 9. DISTRIBUTION COMPANIES
-- ============================================================

INSERT INTO distribution_companies (company_id, company_name, contact_person, email, phone, region, address, license_number) VALUES
    (1, 'Gujarat Energy Distribution Ltd',   'Amit Patel',     'amit.patel@gedl.in',   '+91-79-26543210', 'Gujarat',    '132-A, SG Highway, Ahmedabad, Gujarat',  'GEDL-2018-001'),
    (2, 'Rajasthan Vidyut Vitaran Nigam',    'Suresh Rathore', 'suresh@rvvnl.in',      '+91-141-2740123', 'Rajasthan',  '45, Vidyut Bhawan, Jaipur, Rajasthan',   'RVVN-2015-042'),
    (3, 'Tamil Nadu Generation & Distribution','Lakshmi Devi', 'lakshmi@tangedco.in',  '+91-44-28520456', 'Tamil Nadu', '800, Anna Salai, Chennai, Tamil Nadu',    'TNGD-2016-078'),
    (4, 'Kerala State Electricity Board',    'Thomas Mathew',  'thomas@kseb.in',       '+91-471-2514600', 'Kerala',     'Vydyuthi Bhavanam, Pattom, Kerala',       'KSEB-2010-033'),
    (5, 'Ladakh Renewable Energy Dev Agency','Dorje Namgyal',  'dorje@lreda.in',       '+91-1982-252010', 'Ladakh',     'LREDA Office, Leh, Ladakh',               'LRED-2022-005');

SELECT setval('distribution_companies_company_id_seq', (SELECT MAX(company_id) FROM distribution_companies));

-- ============================================================
-- 10. SUPPLY AGREEMENTS
-- ============================================================

INSERT INTO supply_agreements (agreement_id, facility_id, company_id, agreement_start_date, agreement_end_date, contracted_capacity_mw, tariff_per_mwh, agreement_status) VALUES
    (1, 1, 1, '2022-04-01', '2047-03-31', 200.00, 2500.0000, 'Active'),
    (2, 2, 2, '2021-08-01', '2046-07-31', 120.00, 2800.0000, 'Active'),
    (3, 3, 4, '1976-07-01', '2051-06-30', 600.00, 1800.0000, 'Active'),
    (4, 4, 1, '2024-02-01', '2039-01-31',  40.00, 5500.0000, 'Active'),
    (5, 5, 5, '2024-01-01', '2049-12-31',  80.00, 2600.0000, 'Active'),
    (6, 6, 3, '2019-06-01', '2044-05-31', 180.00, 2700.0000, 'Active'),
    (7, 1, 3, '2023-01-01', '2048-12-31',  50.00, 2550.0000, 'Active');

SELECT setval('supply_agreements_agreement_id_seq', (SELECT MAX(agreement_id) FROM supply_agreements));

-- ============================================================
-- 11. REGULATORY AGENCIES
-- ============================================================

INSERT INTO regulatory_agencies (agency_id, agency_name, agency_type, address, phone, email) VALUES
    (1, 'Central Electricity Regulatory Commission',   'Electricity Regulation', 'Chanderlok Building, New Delhi',   '+91-11-23753942', 'info@cerc.gov.in'),
    (2, 'Ministry of New and Renewable Energy',        'Renewable Energy Policy','Block-14, CGO Complex, New Delhi', '+91-11-24360707', 'secy-mnre@gov.in'),
    (3, 'State Pollution Control Board - Gujarat',     'Environmental',          'Paryavaran Bhawan, Gandhinagar',   '+91-79-23227356', 'gpcb@gujarat.gov.in'),
    (4, 'State Pollution Control Board - Kerala',      'Environmental',          'Pattom, Thiruvananthapuram',       '+91-471-2318153', 'kpcb@kerala.gov.in');

SELECT setval('regulatory_agencies_agency_id_seq', (SELECT MAX(agency_id) FROM regulatory_agencies));

-- ============================================================
-- 12. REGULATORY INSPECTIONS
-- ============================================================

INSERT INTO regulatory_inspections (inspection_id, facility_id, agency_id, inspection_date, inspection_type, compliance_status, findings, corrective_action, next_inspection_date) VALUES
    (1, 1, 1, '2026-06-15', 'Grid Compliance Audit',      'Compliant',     'All grid-connection parameters within limits.',       NULL,                                        '2027-06-15'),
    (2, 1, 3, '2026-07-20', 'Environmental Impact Review', 'Compliant',     'Panel waste disposal plan verified.',                 NULL,                                        '2027-07-20'),
    (3, 2, 1, '2026-05-10', 'Grid Compliance Audit',      'Compliant',     'Frequency regulation satisfactory.',                  NULL,                                        '2027-05-10'),
    (4, 3, 4, '2026-03-25', 'Environmental Impact Review', 'Conditional',   'Minor sediment discharge detected downstream.',       'Install additional sediment filter by Dec.','2026-12-25'),
    (5, 3, 1, '2026-04-15', 'Grid Compliance Audit',      'Compliant',     'Power factor and voltage stability within norms.',    NULL,                                        '2027-04-15'),
    (6, 6, 1, '2026-08-01', 'Safety Inspection',          'Non-Compliant', 'Blade crack on turbine K1 — safety risk identified.', 'Emergency repair initiated.',               '2026-11-01');

SELECT setval('regulatory_inspections_inspection_id_seq', (SELECT MAX(inspection_id) FROM regulatory_inspections));

-- ============================================================
-- 13. CARBON CREDITS
-- ============================================================

INSERT INTO carbon_credits (credit_id, facility_id, reporting_period_start, reporting_period_end, energy_generated_mwh, estimated_emissions_avoided_tonnes, credits_issued, issue_date, verification_status, certification_standard) VALUES
    (1, 1, '2025-04-01', '2026-03-31', 450000.00, 369000.00, 369000.00, '2026-05-15', 'Verified',  'Gold Standard'),
    (2, 2, '2025-04-01', '2026-03-31', 280000.00, 229600.00, 229600.00, '2026-05-20', 'Verified',  'Verra VCS'),
    (3, 3, '2025-04-01', '2026-03-31', 820000.00, 672400.00, 672400.00, '2026-06-01', 'Verified',  'CDM UNFCCC'),
    (4, 5, '2025-04-01', '2026-03-31', 175000.00, 143500.00, NULL,      NULL,          'Pending',   'Gold Standard'),
    (5, 6, '2025-04-01', '2026-03-31', 350000.00, 287000.00, 287000.00, '2026-06-10', 'Verified',  'Verra VCS'),
    (6, 1, '2024-04-01', '2025-03-31', 420000.00, 344400.00, 344400.00, '2025-05-10', 'Verified',  'Gold Standard');

SELECT setval('carbon_credits_credit_id_seq', (SELECT MAX(credit_id) FROM carbon_credits));

COMMIT;

-- ============================================================
-- Verify row counts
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
