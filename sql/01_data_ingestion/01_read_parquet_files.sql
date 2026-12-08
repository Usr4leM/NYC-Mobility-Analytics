/*
=================================================================
 PROJECT: NYC-Mobility-Analytics
 PHASE:   01 - DATA INGESTION
 SCRIPT:  01_read_parquet_files.sql
 ENGINE:  DuckDB

 DESCRIPTION:
 Initial accessibility validation and inspection of the
 original NYC TLC Parquet datasets using DuckDB.

 EXECUTION:
 ./run.sh sql/01_data_ingestion/01_read_parquet_files.sql
=================================================================
*/

-- =========================================================
-- 1. PARQUET ACCESSIBILITY & INITIAL INSPECTION
-- =========================================================

-- 1.1 Yellow Taxi
SELECT *
FROM read_parquet('data/raw/yellow_taxi/*.parquet')
LIMIT 10;

-- 1.2 Green Taxi
SELECT *
FROM read_parquet('data/raw/green_taxi/*.parquet')
LIMIT 10;

-- 1.3 For-Hire Vehicle (FHV)
SELECT *
FROM read_parquet('data/raw/for_hire_vehicle/*.parquet')
LIMIT 10;

-- 1.4 High-Volume For-Hire Vehicle (HVFHV)
SELECT *
FROM read_parquet('data/raw/high_volume_for_hire_vehicle/*.parquet')
LIMIT 10;