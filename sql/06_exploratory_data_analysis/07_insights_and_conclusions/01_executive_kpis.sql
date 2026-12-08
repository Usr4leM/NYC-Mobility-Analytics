/*
=================================================================
 PROJECT: NYC-Mobility-Analytics
 PHASE:   06 - EXPLORATORY DATA ANALYSIS
 SECTION: 07 - INSIGHTS & CONCLUSIONS
 SCRIPT:  01_executive_kpis.sql
 ENGINE:  DuckDB

 DESCRIPTION:
 Consolidates the main operational KPIs across the four
 NYC TLC mobility datasets into an executive summary.

 ANALYSIS:
 - Total trip records and dataset contribution.
 - Pickup date coverage.
 - Total trip duration in hours.
 - Average and median trip duration.
 - Total, average, and median trip distance.
 - Average and median trip speed.
 - Total recorded passenger count where available.

 INPUT:
 - yellow_taxi_transformed
 - green_taxi_transformed
 - for_hire_vehicle_transformed
 - high_volume_for_hire_vehicle_transformed

 NOTES:
 - Uses transformed datasets as the analytical starting point.
 - Includes all available records without additional filtering.
 - Dataset percentages are calculated against the combined
   volume of all four datasets.
 - FHV does not provide trip distance or average speed, so
   all distance and speed metrics are reported as NULL.
 - Passenger count is available only for Yellow and Green Taxi.
 - Passenger count represents the sum of recorded passenger
   counts, not the number of unique individuals.
 - Does not modify source or intermediate datasets.

 EXECUTION:
 ./run.sh sql/06_exploratory_data_analysis/07_insights_and_conclusions/01_executive_kpis.sql
=================================================================
*/

-- =========================================================
-- 1. EXECUTIVE KPI SUMMARY
-- =========================================================

-- 1.1 Consolidated operational KPIs across all four mobility datasets
WITH dataset_kpis AS (
    -- Yellow Taxi
    SELECT
        1 AS sort_order,
        'Yellow Taxi' AS dataset,
        COUNT(*) AS total_trips,
        MIN(pickup_date) AS first_pickup_date,
        MAX(pickup_date) AS last_pickup_date,
        COUNT(trip_duration_minutes) AS records_with_duration,
        SUM(trip_duration_minutes) / 60.0 AS total_duration_hours,
        AVG(trip_duration_minutes) AS average_duration_minutes,
        MEDIAN(trip_duration_minutes) AS median_duration_minutes,
        COUNT(trip_distance) AS records_with_distance,
        SUM(trip_distance) AS total_distance_miles,
        AVG(trip_distance) AS average_distance_miles,
        MEDIAN(trip_distance) AS median_distance_miles,
        AVG(average_speed_mph) AS average_speed_mph,
        MEDIAN(average_speed_mph) AS median_speed_mph,
        SUM(passenger_count) AS total_recorded_passengers
    FROM yellow_taxi_transformed

    UNION ALL

    -- Green Taxi
    SELECT
        2 AS sort_order,
        'Green Taxi' AS dataset,
        COUNT(*) AS total_trips,
        MIN(pickup_date) AS first_pickup_date,
        MAX(pickup_date) AS last_pickup_date,
        COUNT(trip_duration_minutes) AS records_with_duration,
        SUM(trip_duration_minutes) / 60.0 AS total_duration_hours,
        AVG(trip_duration_minutes) AS average_duration_minutes,
        MEDIAN(trip_duration_minutes) AS median_duration_minutes,
        COUNT(trip_distance) AS records_with_distance,
        SUM(trip_distance) AS total_distance_miles,
        AVG(trip_distance) AS average_distance_miles,
        MEDIAN(trip_distance) AS median_distance_miles,
        AVG(average_speed_mph) AS average_speed_mph,
        MEDIAN(average_speed_mph) AS median_speed_mph,
        SUM(passenger_count) AS total_recorded_passengers
    FROM green_taxi_transformed

    UNION ALL

    -- For-Hire Vehicle
    SELECT
        3 AS sort_order,
        'For-Hire Vehicle' AS dataset,
        COUNT(*) AS total_trips,
        MIN(pickup_date) AS first_pickup_date,
        MAX(pickup_date) AS last_pickup_date,
        COUNT(trip_duration_minutes) AS records_with_duration,
        SUM(trip_duration_minutes) / 60.0 AS total_duration_hours,
        AVG(trip_duration_minutes) AS average_duration_minutes,
        MEDIAN(trip_duration_minutes) AS median_duration_minutes,
        CAST(NULL AS BIGINT) AS records_with_distance,
        CAST(NULL AS DOUBLE) AS total_distance_miles,
        CAST(NULL AS DOUBLE) AS average_distance_miles,
        CAST(NULL AS DOUBLE) AS median_distance_miles,
        CAST(NULL AS DOUBLE) AS average_speed_mph,
        CAST(NULL AS DOUBLE) AS median_speed_mph,
        CAST(NULL AS BIGINT) AS total_recorded_passengers
    FROM for_hire_vehicle_transformed

    UNION ALL

    -- High-Volume For-Hire Vehicle
    SELECT
        4 AS sort_order,
        'High-Volume For-Hire Vehicle' AS dataset,
        COUNT(*) AS total_trips,
        MIN(pickup_date) AS first_pickup_date,
        MAX(pickup_date) AS last_pickup_date,
        COUNT(trip_duration_minutes) AS records_with_duration,
        SUM(trip_duration_minutes) / 60.0 AS total_duration_hours,
        AVG(trip_duration_minutes) AS average_duration_minutes,
        MEDIAN(trip_duration_minutes) AS median_duration_minutes,
        COUNT(trip_miles) AS records_with_distance,
        SUM(trip_miles) AS total_distance_miles,
        AVG(trip_miles) AS average_distance_miles,
        MEDIAN(trip_miles) AS median_distance_miles,
        AVG(average_speed_mph) AS average_speed_mph,
        MEDIAN(average_speed_mph) AS median_speed_mph,
        CAST(NULL AS BIGINT) AS total_recorded_passengers
    FROM high_volume_for_hire_vehicle_transformed
)
SELECT
    dataset,
    total_trips,
    ROUND(100.0 * total_trips / NULLIF(SUM(total_trips) OVER (), 0), 4) AS trip_volume_percentage,
    first_pickup_date,
    last_pickup_date,
    records_with_duration,
    ROUND(total_duration_hours, 2) AS total_duration_hours,
    ROUND(average_duration_minutes, 2) AS average_duration_minutes,
    ROUND(median_duration_minutes, 2) AS median_duration_minutes,
    records_with_distance,
    ROUND(total_distance_miles, 2) AS total_distance_miles,
    ROUND(average_distance_miles, 2) AS average_distance_miles,
    ROUND(median_distance_miles, 2) AS median_distance_miles,
    ROUND(average_speed_mph, 2) AS average_speed_mph,
    ROUND(median_speed_mph, 2) AS median_speed_mph,
    total_recorded_passengers
FROM dataset_kpis
ORDER BY sort_order;