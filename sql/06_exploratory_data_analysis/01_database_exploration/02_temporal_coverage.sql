/*
=================================================================
 PROJECT: NYC-Mobility-Analytics
 PHASE:   06 - EXPLORATORY DATA ANALYSIS
 SECTION: 01 - DATABASE EXPLORATION
 SCRIPT:  02_temporal_coverage.sql
 ENGINE:  DuckDB

 DESCRIPTION:
 Analyzes the temporal coverage of the four NYC TLC datasets
 using pickup and dropoff timestamps.

 ANALYSIS:
 - Earliest and latest pickup timestamps.
 - Earliest and latest dropoff timestamps.
 - Number of records with NULL pickup timestamps.
 - Number of records with NULL dropoff timestamps.

 INPUT:
 - yellow_taxi_transformed
 - green_taxi_transformed
 - for_hire_vehicle_transformed
 - high_volume_for_hire_vehicle_transformed

 NOTES:
 - Uses the transformed datasets as the analytical starting point.
 - NULL timestamps are preserved and explicitly quantified.
 - Does not modify source or intermediate datasets.

 EXECUTION:
 ./run.sh sql/06_exploratory_data_analysis/01_database_exploration/02_temporal_coverage.sql
=================================================================
*/

-- =========================================================
-- 1. TEMPORAL COVERAGE
-- =========================================================

-- 1.1 Timestamp boundaries and NULL counts across transformed datasets
WITH temporal_metrics AS (
    -- Yellow Taxi
    SELECT
        1 AS sort_order,
        'Yellow Taxi' AS dataset,
        MIN(tpep_pickup_datetime) AS earliest_pickup,
        MAX(tpep_pickup_datetime) AS latest_pickup,
        MIN(tpep_dropoff_datetime) AS earliest_dropoff,
        MAX(tpep_dropoff_datetime) AS latest_dropoff,
        COUNT(*) FILTER (WHERE tpep_pickup_datetime IS NULL) AS null_pickup_records,
        COUNT(*) FILTER (WHERE tpep_dropoff_datetime IS NULL) AS null_dropoff_records
    FROM yellow_taxi_transformed

    UNION ALL

    -- Green Taxi
    SELECT
        2 AS sort_order,
        'Green Taxi' AS dataset,
        MIN(lpep_pickup_datetime) AS earliest_pickup,
        MAX(lpep_pickup_datetime) AS latest_pickup,
        MIN(lpep_dropoff_datetime) AS earliest_dropoff,
        MAX(lpep_dropoff_datetime) AS latest_dropoff,
        COUNT(*) FILTER (WHERE lpep_pickup_datetime IS NULL) AS null_pickup_records,
        COUNT(*) FILTER (WHERE lpep_dropoff_datetime IS NULL) AS null_dropoff_records
    FROM green_taxi_transformed

    UNION ALL

    -- For-Hire Vehicle
    SELECT
        3 AS sort_order,
        'For-Hire Vehicle' AS dataset,
        MIN(pickup_datetime) AS earliest_pickup,
        MAX(pickup_datetime) AS latest_pickup,
        MIN(dropOff_datetime) AS earliest_dropoff,
        MAX(dropOff_datetime) AS latest_dropoff,
        COUNT(*) FILTER (WHERE pickup_datetime IS NULL) AS null_pickup_records,
        COUNT(*) FILTER (WHERE dropOff_datetime IS NULL) AS null_dropoff_records
    FROM for_hire_vehicle_transformed

    UNION ALL

    -- High-Volume For-Hire Vehicle
    SELECT
        4 AS sort_order,
        'High-Volume For-Hire Vehicle' AS dataset,
        MIN(pickup_datetime) AS earliest_pickup,
        MAX(pickup_datetime) AS latest_pickup,
        MIN(dropoff_datetime) AS earliest_dropoff,
        MAX(dropoff_datetime) AS latest_dropoff,
        COUNT(*) FILTER (WHERE pickup_datetime IS NULL) AS null_pickup_records,
        COUNT(*) FILTER (WHERE dropoff_datetime IS NULL) AS null_dropoff_records
    FROM high_volume_for_hire_vehicle_transformed
)
SELECT
    dataset,
    earliest_pickup,
    latest_pickup,
    earliest_dropoff,
    latest_dropoff,
    null_pickup_records,
    null_dropoff_records
FROM temporal_metrics
ORDER BY sort_order;