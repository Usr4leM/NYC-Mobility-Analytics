/*
=================================================================
 PROJECT: NYC-Mobility-Analytics
 PHASE:   02 - DATA PROFILING
 SCRIPT:  03_null_analysis.sql
 ENGINE:  DuckDB

 DESCRIPTION:
 Analyzes missing values across raw datasets, calculating
 NULL counts and percentages for each column.

 EXECUTION:
 ./run.sh sql/02_data_profiling/03_null_analysis.sql
=================================================================
*/

-- =========================================================
-- 1. MULTI-DATASET MISSING VALUES ANALYSIS (NULLS AUDIT)
-- =========================================================

-- 1.1 Yellow Taxi
WITH null_counts AS (
    SELECT
        COUNT(*) AS total_records,
        SUM(CAST(COLUMNS(*) IS NULL AS INTEGER))
    FROM main.yellow_taxi_raw
),
unpivoted_nulls AS (
    UNPIVOT null_counts
    ON COLUMNS(* EXCLUDE (total_records))
    INTO
        NAME column_name
        VALUE null_count
)
SELECT
    column_name,
    null_count,
    total_records,
    ROUND((null_count * 100.0) / total_records, 2) AS null_percentage
FROM unpivoted_nulls
ORDER BY
    null_count DESC,
    column_name ASC;

-- 1.2 Green Taxi
WITH null_counts AS (
    SELECT
        COUNT(*) AS total_records,
        SUM(CAST(COLUMNS(*) IS NULL AS INTEGER))
    FROM main.green_taxi_raw
),
unpivoted_nulls AS (
    UNPIVOT null_counts
    ON COLUMNS(* EXCLUDE (total_records))
    INTO
        NAME column_name
        VALUE null_count
)
SELECT
    column_name,
    null_count,
    total_records,
    ROUND((null_count * 100.0) / total_records, 2) AS null_percentage
FROM unpivoted_nulls
ORDER BY
    null_count DESC,
    column_name ASC;

-- 1.3 For-Hire Vehicle (FHV)
WITH null_counts AS (
    SELECT
        COUNT(*) AS total_records,
        SUM(CAST(COLUMNS(*) IS NULL AS INTEGER))
    FROM main.for_hire_vehicle_raw
),
unpivoted_nulls AS (
    UNPIVOT null_counts
    ON COLUMNS(* EXCLUDE (total_records))
    INTO
        NAME column_name
        VALUE null_count
)
SELECT
    column_name,
    null_count,
    total_records,
    ROUND((null_count * 100.0) / total_records, 2) AS null_percentage
FROM unpivoted_nulls
ORDER BY
    null_count DESC,
    column_name ASC;

-- 1.4 High-Volume For-Hire Vehicle (HVFHV)
WITH null_counts AS (
    SELECT
        COUNT(*) AS total_records,
        SUM(CAST(COLUMNS(*) IS NULL AS INTEGER))
    FROM main.high_volume_for_hire_vehicle_raw
),
unpivoted_nulls AS (
    UNPIVOT null_counts
    ON COLUMNS(* EXCLUDE (total_records))
    INTO
        NAME column_name
        VALUE null_count
)
SELECT
    column_name,
    null_count,
    total_records,
    ROUND((null_count * 100.0) / total_records, 2) AS null_percentage
FROM unpivoted_nulls
ORDER BY
    null_count DESC,
    column_name ASC;