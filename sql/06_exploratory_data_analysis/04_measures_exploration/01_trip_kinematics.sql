/*
=================================================================
 PROJECT: NYC-Mobility-Analytics
 PHASE:   06 - EXPLORATORY DATA ANALYSIS
 SECTION: 04 - MEASURES EXPLORATION
 SCRIPT:  01_trip_kinematics.sql
 ENGINE:  DuckDB

 DESCRIPTION:
 Analyzes trip duration, distance, and average speed across
 the available NYC TLC mobility datasets.

 ANALYSIS:
 - Calculates descriptive statistics for trip duration.
 - Calculates descriptive statistics for trip distance.
 - Calculates descriptive statistics for average speed.
 - Identifies NULL, zero, and negative values.
 - Computes distribution percentiles.

 INPUT:
 - yellow_taxi_transformed
 - green_taxi_transformed
 - for_hire_vehicle_transformed
 - high_volume_for_hire_vehicle_transformed

 NOTES:
 - Uses the transformed datasets as the analytical starting point.
 - Analyzes all available records without additional date filtering.
 - Preserves NULL, zero, and negative values.
 - Statistics are calculated using non-NULL values.
 - FHV does not provide trip distance or average speed.
 - Does not modify source or intermediate datasets.

 EXECUTION:
 ./run.sh sql/06_exploratory_data_analysis/04_measures_exploration/01_trip_kinematics.sql
=================================================================
*/

-- =========================================================
-- 1. TRIP KINEMATICS
-- =========================================================

-- 1.1 Descriptive statistics and dispersion percentiles across duration, distance, and speed
WITH kinematics_summary AS (
    -- Yellow Taxi
    SELECT
        1 AS sort_order,
        'Yellow Taxi' AS dataset,
        metric,
        COUNT(*) AS total_records,
        COUNT(metric_value) AS non_null_count,
        COUNT(*) - COUNT(metric_value) AS null_count,
        COUNT(*) FILTER (WHERE metric_value = 0) AS zero_count,
        COUNT(*) FILTER (WHERE metric_value < 0) AS negative_count,
        MIN(metric_value) AS min_value,
        MAX(metric_value) AS max_value,
        AVG(metric_value) AS average,
        MEDIAN(metric_value) AS median,
        STDDEV_SAMP(metric_value) AS standard_deviation,
        QUANTILE_CONT(metric_value, 0.25) AS percentile_25,
        QUANTILE_CONT(metric_value, 0.75) AS percentile_75,
        QUANTILE_CONT(metric_value, 0.90) AS percentile_90,
        QUANTILE_CONT(metric_value, 0.95) AS percentile_95
    FROM (
        SELECT
            CAST(trip_duration_minutes AS DOUBLE) AS trip_duration_minutes,
            CAST(trip_distance AS DOUBLE) AS trip_distance_miles,
            CAST(average_speed_mph AS DOUBLE) AS average_speed_mph
        FROM yellow_taxi_transformed
    )
    UNPIVOT INCLUDE NULLS (
        metric_value FOR metric IN (
            trip_duration_minutes,
            trip_distance_miles,
            average_speed_mph
        )
    )
    GROUP BY metric

    UNION ALL

    -- Green Taxi
    SELECT
        2 AS sort_order,
        'Green Taxi' AS dataset,
        metric,
        COUNT(*) AS total_records,
        COUNT(metric_value) AS non_null_count,
        COUNT(*) - COUNT(metric_value) AS null_count,
        COUNT(*) FILTER (WHERE metric_value = 0) AS zero_count,
        COUNT(*) FILTER (WHERE metric_value < 0) AS negative_count,
        MIN(metric_value) AS min_value,
        MAX(metric_value) AS max_value,
        AVG(metric_value) AS average,
        MEDIAN(metric_value) AS median,
        STDDEV_SAMP(metric_value) AS standard_deviation,
        QUANTILE_CONT(metric_value, 0.25) AS percentile_25,
        QUANTILE_CONT(metric_value, 0.75) AS percentile_75,
        QUANTILE_CONT(metric_value, 0.90) AS percentile_90,
        QUANTILE_CONT(metric_value, 0.95) AS percentile_95
    FROM (
        SELECT
            CAST(trip_duration_minutes AS DOUBLE) AS trip_duration_minutes,
            CAST(trip_distance AS DOUBLE) AS trip_distance_miles,
            CAST(average_speed_mph AS DOUBLE) AS average_speed_mph
        FROM green_taxi_transformed
    )
    UNPIVOT INCLUDE NULLS (
        metric_value FOR metric IN (
            trip_duration_minutes,
            trip_distance_miles,
            average_speed_mph
        )
    )
    GROUP BY metric

    UNION ALL

    -- For-Hire Vehicle (duration only)
    SELECT
        3 AS sort_order,
        'For-Hire Vehicle' AS dataset,
        'trip_duration_minutes' AS metric,
        COUNT(*) AS total_records,
        COUNT(trip_duration_minutes) AS non_null_count,
        COUNT(*) - COUNT(trip_duration_minutes) AS null_count,
        COUNT(*) FILTER (WHERE trip_duration_minutes = 0) AS zero_count,
        COUNT(*) FILTER (WHERE trip_duration_minutes < 0) AS negative_count,
        MIN(trip_duration_minutes) AS min_value,
        MAX(trip_duration_minutes) AS max_value,
        AVG(trip_duration_minutes) AS average,
        MEDIAN(trip_duration_minutes) AS median,
        STDDEV_SAMP(trip_duration_minutes) AS standard_deviation,
        QUANTILE_CONT(trip_duration_minutes, 0.25) AS percentile_25,
        QUANTILE_CONT(trip_duration_minutes, 0.75) AS percentile_75,
        QUANTILE_CONT(trip_duration_minutes, 0.90) AS percentile_90,
        QUANTILE_CONT(trip_duration_minutes, 0.95) AS percentile_95
    FROM for_hire_vehicle_transformed

    UNION ALL

    -- High-Volume For-Hire Vehicle
    SELECT
        4 AS sort_order,
        'High-Volume For-Hire Vehicle' AS dataset,
        metric,
        COUNT(*) AS total_records,
        COUNT(metric_value) AS non_null_count,
        COUNT(*) - COUNT(metric_value) AS null_count,
        COUNT(*) FILTER (WHERE metric_value = 0) AS zero_count,
        COUNT(*) FILTER (WHERE metric_value < 0) AS negative_count,
        MIN(metric_value) AS min_value,
        MAX(metric_value) AS max_value,
        AVG(metric_value) AS average,
        MEDIAN(metric_value) AS median,
        STDDEV_SAMP(metric_value) AS standard_deviation,
        QUANTILE_CONT(metric_value, 0.25) AS percentile_25,
        QUANTILE_CONT(metric_value, 0.75) AS percentile_75,
        QUANTILE_CONT(metric_value, 0.90) AS percentile_90,
        QUANTILE_CONT(metric_value, 0.95) AS percentile_95
    FROM (
        SELECT
            CAST(trip_duration_minutes AS DOUBLE) AS trip_duration_minutes,
            CAST(trip_miles AS DOUBLE) AS trip_distance_miles,
            CAST(average_speed_mph AS DOUBLE) AS average_speed_mph
        FROM high_volume_for_hire_vehicle_transformed
    )
    UNPIVOT INCLUDE NULLS (
        metric_value FOR metric IN (
            trip_duration_minutes,
            trip_distance_miles,
            average_speed_mph
        )
    )
    GROUP BY metric
)
SELECT
    dataset,
    metric,
    total_records,
    non_null_count,
    null_count,
    zero_count,
    negative_count,
    ROUND(min_value, 4) AS min_value,
    ROUND(max_value, 4) AS max_value,
    ROUND(average, 4) AS average,
    ROUND(median, 4) AS median,
    ROUND(standard_deviation, 4) AS standard_deviation,
    ROUND(percentile_25, 4) AS percentile_25,
    ROUND(percentile_75, 4) AS percentile_75,
    ROUND(percentile_90, 4) AS percentile_90,
    ROUND(percentile_95, 4) AS percentile_95
FROM kinematics_summary
ORDER BY
    sort_order,
    CASE metric
        WHEN 'trip_duration_minutes' THEN 1
        WHEN 'trip_distance_miles' THEN 2
        WHEN 'average_speed_mph' THEN 3
    END;