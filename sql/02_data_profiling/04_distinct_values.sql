/*
=================================================================
 PROJECT: NYC-Mobility-Analytics
 PHASE:   02 - DATA PROFILING
 SCRIPT:  04_distinct_values.sql
 ENGINE:  DuckDB

 DESCRIPTION:
 Analyzes the cardinality of each column across raw datasets,
 calculating distinct value counts and percentages relative
 to the total number of records.

 EXECUTION:
 ./run.sh sql/02_data_profiling/04_distinct_values.sql
=================================================================
*/

-- =========================================================
-- 1. MULTI-DATASET DISTINCT VALUES ANALYSIS (CARDINALITY)
-- =========================================================

-- 1.1 Yellow Taxi
WITH distinct_counts AS (
    SELECT
        COUNT(*) AS total_records,
        COUNT(DISTINCT COLUMNS(*))
    FROM main.yellow_taxi_raw
),
unpivoted_distincts AS (
    UNPIVOT distinct_counts
    ON COLUMNS(* EXCLUDE (total_records))
    INTO
        NAME column_name
        VALUE distinct_count
)
SELECT
    column_name,
    distinct_count,
    total_records,
    ROUND((distinct_count * 100.0) / total_records, 2) AS distinct_percentage
FROM unpivoted_distincts
ORDER BY
    distinct_count DESC,
    column_name ASC;

-- 1.2 Green Taxi
WITH distinct_counts AS (
    SELECT
        COUNT(*) AS total_records,
        COUNT(DISTINCT COLUMNS(*))
    FROM main.green_taxi_raw
),
unpivoted_distincts AS (
    UNPIVOT distinct_counts
    ON COLUMNS(* EXCLUDE (total_records))
    INTO
        NAME column_name
        VALUE distinct_count
)
SELECT
    column_name,
    distinct_count,
    total_records,
    ROUND((distinct_count * 100.0) / total_records, 2) AS distinct_percentage
FROM unpivoted_distincts
ORDER BY
    distinct_count DESC,
    column_name ASC;

-- 1.3 For-Hire Vehicle (FHV)
WITH distinct_counts AS (
    SELECT
        COUNT(*) AS total_records,
        COUNT(DISTINCT COLUMNS(*))
    FROM main.for_hire_vehicle_raw
),
unpivoted_distincts AS (
    UNPIVOT distinct_counts
    ON COLUMNS(* EXCLUDE (total_records))
    INTO
        NAME column_name
        VALUE distinct_count
)
SELECT
    column_name,
    distinct_count,
    total_records,
    ROUND((distinct_count * 100.0) / total_records, 2) AS distinct_percentage
FROM unpivoted_distincts
ORDER BY
    distinct_count DESC,
    column_name ASC;

-- 1.4 High-Volume For-Hire Vehicle (HVFHV)
WITH distinct_counts AS (
    SELECT
        COUNT(*) AS total_records,
        COUNT(DISTINCT COLUMNS(*))
    FROM main.high_volume_for_hire_vehicle_raw
),
unpivoted_distincts AS (
    UNPIVOT distinct_counts
    ON COLUMNS(* EXCLUDE (total_records))
    INTO
        NAME column_name
        VALUE distinct_count
)
SELECT
    column_name,
    distinct_count,
    total_records,
    ROUND((distinct_count * 100.0) / total_records, 2) AS distinct_percentage
FROM unpivoted_distincts
ORDER BY
    distinct_count DESC,
    column_name ASC;