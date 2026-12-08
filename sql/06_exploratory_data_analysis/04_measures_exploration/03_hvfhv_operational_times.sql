/*
=================================================================
 PROJECT: NYC-Mobility-Analytics
 PHASE:   06 - EXPLORATORY DATA ANALYSIS
 SECTION: 04 - MEASURES EXPLORATION
 SCRIPT:  03_hvfhv_operational_times.sql
 ENGINE:  DuckDB

 DESCRIPTION:
 Analyzes operational time intervals in the High-Volume
 For-Hire Vehicle (HVFHV) dataset.

 ANALYSIS:
 - Request-to-pickup duration.
 - Request-to-on-scene duration.
 - On-scene-to-pickup duration.
 - NULL, zero, and negative values.
 - Minimum and maximum values.
 - Average, median, and standard deviation.
 - P25, P75, P90, and P95 percentiles.

 INPUT:
 - high_volume_for_hire_vehicle_transformed

 NOTES:
 - Uses the transformed dataset as the analytical starting point.
 - Preserves NULL, zero, and negative values.
 - Does not filter or remove records.
 - Negative intervals are reported as potential temporal
   anomalies, not automatically classified as invalid.
 - Trip duration is excluded because it was analyzed in
   01_trip_kinematics.sql.

 EXECUTION:
 ./run.sh sql/06_exploratory_data_analysis/04_measures_exploration/03_hvfhv_operational_times.sql
=================================================================
*/

-- =========================================================
-- 1. HVFHV OPERATIONAL TIME ANALYSIS
-- =========================================================

-- 1.1 Descriptive statistics and percentiles across dispatch and waiting intervals
WITH operational_summary AS (
    SELECT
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
            CAST(request_to_pickup_minutes AS DOUBLE) AS request_to_pickup_minutes,
            CAST(request_to_on_scene_minutes AS DOUBLE) AS request_to_on_scene_minutes,
            CAST(on_scene_to_pickup_minutes AS DOUBLE) AS on_scene_to_pickup_minutes
        FROM high_volume_for_hire_vehicle_transformed
    )
    UNPIVOT INCLUDE NULLS (
        metric_value FOR metric IN (
            request_to_pickup_minutes,
            request_to_on_scene_minutes,
            on_scene_to_pickup_minutes
        )
    )
    GROUP BY metric
)
SELECT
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
FROM operational_summary
ORDER BY
    CASE metric
        WHEN 'request_to_pickup_minutes' THEN 1
        WHEN 'request_to_on_scene_minutes' THEN 2
        WHEN 'on_scene_to_pickup_minutes' THEN 3
    END;