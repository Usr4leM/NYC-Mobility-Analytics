/*
=================================================================
 PROJECT: NYC-Mobility-Analytics
 PHASE:   01 - DATA INGESTION
 SCRIPT:  02_create_raw_views.sql
 ENGINE:  DuckDB

 DESCRIPTION:
 Creates logical views over the original Parquet datasets.
 These views provide a reusable SQL interface for accessing
 raw data without physically duplicating the source records.

 EXECUTION:
 ./run.sh sql/01_data_ingestion/02_create_raw_views.sql
=================================================================
*/

-- =========================================================
-- 1. RAW LAYER - VIEW CREATION
-- =========================================================

-- 1.1 Yellow Taxi
CREATE OR REPLACE VIEW yellow_taxi_raw AS
SELECT *
FROM read_parquet('data/raw/yellow_taxi/*.parquet');

-- 1.2 Green Taxi
CREATE OR REPLACE VIEW green_taxi_raw AS
SELECT *
FROM read_parquet('data/raw/green_taxi/*.parquet');

-- 1.3 For-Hire Vehicle (FHV)
CREATE OR REPLACE VIEW for_hire_vehicle_raw AS
SELECT *
FROM read_parquet('data/raw/for_hire_vehicle/*.parquet');

-- 1.4 High-Volume For-Hire Vehicle (HVFHV)
CREATE OR REPLACE VIEW high_volume_for_hire_vehicle_raw AS
SELECT *
FROM read_parquet('data/raw/high_volume_for_hire_vehicle/*.parquet');

-- =========================================================
-- 2. RAW LAYER - VIEW VALIDATION
-- =========================================================

-- 2.1 Verify view registration in metadata catalog
SELECT
    table_name,
    table_type
FROM information_schema.tables
WHERE table_name IN (
    'yellow_taxi_raw',
    'green_taxi_raw',
    'for_hire_vehicle_raw',
    'high_volume_for_hire_vehicle_raw'
)
ORDER BY table_name;

-- 2.2 Execution status log
SELECT
    'Data Ingestion Completed Successfully' AS ingestion_status,
    CURRENT_TIMESTAMP AS completion_time;