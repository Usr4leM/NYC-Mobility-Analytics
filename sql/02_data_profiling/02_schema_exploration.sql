/*
=================================================================
 PROJECT: NYC-Mobility-Analytics
 PHASE:   02 - DATA PROFILING
 SCRIPT:  02_schema_exploration.sql
 ENGINE:  DuckDB

 DESCRIPTION:
 Explores the schema of each raw dataset, identifying
 column names, data types, and column positions.

 EXECUTION:
 ./run.sh sql/02_data_profiling/02_schema_exploration.sql
=================================================================
*/

-- =========================================================
-- 1. DATABASE OBJECTS INVENTORY (METADATA DISCOVERY)
-- =========================================================

-- 1.1 List registered tables and views in main schema
SELECT
    table_catalog,
    table_schema,
    table_name,
    table_type
FROM information_schema.tables
WHERE table_schema = 'main'
ORDER BY table_name;

-- =========================================================
-- 2. RAW DATASETS SCHEMA INSPECTION
-- =========================================================

-- 2.1 Yellow Taxi
DESCRIBE main.yellow_taxi_raw;

-- 2.2 Green Taxi
DESCRIBE main.green_taxi_raw;

-- 2.3 For-Hire Vehicle (FHV)
DESCRIBE main.for_hire_vehicle_raw;

-- 2.4 High-Volume For-Hire Vehicle (HVFHV)
DESCRIBE main.high_volume_for_hire_vehicle_raw;