/*
=================================================================
 PROJECT: NYC-Mobility-Analytics
 PHASE:   06 - EXPLORATORY DATA ANALYSIS
 SECTION: 01 - DATABASE EXPLORATION
 SCRIPT:  03_dataset_comparison.sql
 ENGINE:  DuckDB

 DESCRIPTION:
 Compares the operational characteristics of the four NYC TLC
 mobility datasets using record volume, active pickup days,
 trip duration, and trip distance.

 ANALYSIS:
 - Total records per dataset.
 - Number of distinct pickup dates.
 - Average records per active pickup day.
 - Average and median trip duration.
 - Average and median trip distance, where available.

 INPUT:
 - yellow_taxi_transformed
 - green_taxi_transformed
 - for_hire_vehicle_transformed
 - high_volume_for_hire_vehicle_transformed

 NOTES:
 - Uses the transformed datasets as the analytical starting point.
 - Duration and distance metrics include only positive values.
 - Average records per active day includes all available pickup dates.
 - FHV distance metrics are NULL because distance is not available.
 - Does not modify source or intermediate datasets.

 EXECUTION:
 ./run.sh sql/06_exploratory_data_analysis/01_database_exploration/03_dataset_comparison.sql
=================================================================
*/

-- =========================================================
-- 1. DATASET COMPARISON
-- =========================================================

-- 1.1 Volume, active days, duration, and distance across transformed datasets
WITH dataset_metrics AS (
    -- Yellow Taxi
    SELECT
        1 AS sort_order,
        'Yellow Taxi' AS dataset,
        COUNT(*) AS total_records,
        COUNT(DISTINCT pickup_date) AS active_pickup_days,
        ROUND(AVG(trip_duration_minutes) FILTER (WHERE trip_duration_minutes > 0), 2) AS avg_trip_duration_minutes,
        ROUND(MEDIAN(trip_duration_minutes) FILTER (WHERE trip_duration_minutes > 0), 2) AS median_trip_duration_minutes,
        ROUND(AVG(trip_distance) FILTER (WHERE trip_distance > 0), 2) AS avg_trip_distance_miles,
        ROUND(MEDIAN(trip_distance) FILTER (WHERE trip_distance > 0), 2) AS median_trip_distance_miles
    FROM yellow_taxi_transformed

    UNION ALL

    -- Green Taxi
    SELECT
        2 AS sort_order,
        'Green Taxi' AS dataset,
        COUNT(*) AS total_records,
        COUNT(DISTINCT pickup_date) AS active_pickup_days,
        ROUND(AVG(trip_duration_minutes) FILTER (WHERE trip_duration_minutes > 0), 2) AS avg_trip_duration_minutes,
        ROUND(MEDIAN(trip_duration_minutes) FILTER (WHERE trip_duration_minutes > 0), 2) AS median_trip_duration_minutes,
        ROUND(AVG(trip_distance) FILTER (WHERE trip_distance > 0), 2) AS avg_trip_distance_miles,
        ROUND(MEDIAN(trip_distance) FILTER (WHERE trip_distance > 0), 2) AS median_trip_distance_miles
    FROM green_taxi_transformed

    UNION ALL

    -- For-Hire Vehicle
    SELECT
        3 AS sort_order,
        'For-Hire Vehicle' AS dataset,
        COUNT(*) AS total_records,
        COUNT(DISTINCT pickup_date) AS active_pickup_days,
        ROUND(AVG(trip_duration_minutes) FILTER (WHERE trip_duration_minutes > 0), 2) AS avg_trip_duration_minutes,
        ROUND(MEDIAN(trip_duration_minutes) FILTER (WHERE trip_duration_minutes > 0), 2) AS median_trip_duration_minutes,
        CAST(NULL AS DOUBLE) AS avg_trip_distance_miles,
        CAST(NULL AS DOUBLE) AS median_trip_distance_miles
    FROM for_hire_vehicle_transformed

    UNION ALL

    -- High-Volume For-Hire Vehicle
    SELECT
        4 AS sort_order,
        'High-Volume For-Hire Vehicle' AS dataset,
        COUNT(*) AS total_records,
        COUNT(DISTINCT pickup_date) AS active_pickup_days,
        ROUND(AVG(trip_duration_minutes) FILTER (WHERE trip_duration_minutes > 0), 2) AS avg_trip_duration_minutes,
        ROUND(MEDIAN(trip_duration_minutes) FILTER (WHERE trip_duration_minutes > 0), 2) AS median_trip_duration_minutes,
        ROUND(AVG(trip_miles) FILTER (WHERE trip_miles > 0), 2) AS avg_trip_distance_miles,
        ROUND(MEDIAN(trip_miles) FILTER (WHERE trip_miles > 0), 2) AS median_trip_distance_miles
    FROM high_volume_for_hire_vehicle_transformed
)
SELECT
    dataset,
    total_records,
    active_pickup_days,
    ROUND(CAST(total_records AS DOUBLE) / NULLIF(active_pickup_days, 0), 2) AS avg_records_per_active_day,
    avg_trip_duration_minutes,
    median_trip_duration_minutes,
    avg_trip_distance_miles,
    median_trip_distance_miles
FROM dataset_metrics
ORDER BY sort_order;