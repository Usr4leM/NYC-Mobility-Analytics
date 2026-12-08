/*
=================================================================
 PROJECT: NYC-Mobility-Analytics
 PHASE:   06 - EXPLORATORY DATA ANALYSIS
 SECTION: 05 - MAGNITUDE
 SCRIPT:  01_operational_totals.sql
 ENGINE:  DuckDB

 DESCRIPTION:
 Calculates the overall operational magnitude of the four
 NYC TLC mobility datasets.

 ANALYSIS:
 - Total number of trips.
 - Total trip duration in hours.
 - Total trip distance in miles.
 - Total passenger count where available.

 INPUT:
 - yellow_taxi_transformed
 - green_taxi_transformed
 - for_hire_vehicle_transformed
 - high_volume_for_hire_vehicle_transformed

 NOTES:
 - Uses transformed datasets as the analytical starting point.
 - No additional filtering or record exclusion is applied.
 - Distance and passenger totals are reported only where
   the corresponding measures are available (trip_distance for
   Yellow/Green, trip_miles for HVFHV).
 - Aggregated totals may be influenced by anomalous values.
 - Does not modify source or intermediate datasets.

 EXECUTION:
 ./run.sh sql/06_exploratory_data_analysis/05_magnitude/01_operational_totals.sql
=================================================================
*/

-- =========================================================
-- 1. OPERATIONAL TOTALS
-- =========================================================

-- 1.1 Total trips, duration hours, distance miles, and passengers per dataset
WITH operational_totals AS (
    -- Yellow Taxi
    SELECT
        1 AS sort_order,
        'Yellow Taxi' AS dataset,
        COUNT(*) AS total_trips,
        SUM(trip_duration_minutes) / 60.0 AS total_trip_duration_hours,
        SUM(trip_distance) AS total_trip_distance_miles,
        SUM(passenger_count) AS total_passengers
    FROM yellow_taxi_transformed

    UNION ALL

    -- Green Taxi
    SELECT
        2 AS sort_order,
        'Green Taxi' AS dataset,
        COUNT(*) AS total_trips,
        SUM(trip_duration_minutes) / 60.0 AS total_trip_duration_hours,
        SUM(trip_distance) AS total_trip_distance_miles,
        SUM(passenger_count) AS total_passengers
    FROM green_taxi_transformed

    UNION ALL

    -- For-Hire Vehicle
    SELECT
        3 AS sort_order,
        'For-Hire Vehicle' AS dataset,
        COUNT(*) AS total_trips,
        SUM(trip_duration_minutes) / 60.0 AS total_trip_duration_hours,
        CAST(NULL AS DOUBLE) AS total_trip_distance_miles,
        CAST(NULL AS BIGINT) AS total_passengers
    FROM for_hire_vehicle_transformed

    UNION ALL

    -- High-Volume For-Hire Vehicle
    SELECT
        4 AS sort_order,
        'High-Volume For-Hire Vehicle' AS dataset,
        COUNT(*) AS total_trips,
        SUM(trip_duration_minutes) / 60.0 AS total_trip_duration_hours,
        SUM(trip_miles) AS total_trip_distance_miles,
        CAST(NULL AS BIGINT) AS total_passengers
    FROM high_volume_for_hire_vehicle_transformed
),
summary AS (
    -- Individual service magnitudes
    SELECT
        sort_order,
        dataset,
        total_trips,
        total_trip_duration_hours,
        total_trip_distance_miles,
        total_passengers
    FROM operational_totals

    UNION ALL

    -- City-wide grand total
    SELECT
        5 AS sort_order,
        'TOTAL' AS dataset,
        SUM(total_trips) AS total_trips,
        SUM(total_trip_duration_hours) AS total_trip_duration_hours,
        SUM(total_trip_distance_miles) AS total_trip_distance_miles,
        SUM(total_passengers) AS total_passengers
    FROM operational_totals
)
SELECT
    dataset,
    total_trips,
    ROUND(total_trip_duration_hours, 2) AS total_trip_duration_hours,
    ROUND(total_trip_distance_miles, 2) AS total_trip_distance_miles,
    total_passengers
FROM summary
ORDER BY sort_order;