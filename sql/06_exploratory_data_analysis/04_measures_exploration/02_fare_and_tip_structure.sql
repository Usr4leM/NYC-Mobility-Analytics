/*
=================================================================
 PROJECT: NYC-Mobility-Analytics
 PHASE:   06 - EXPLORATORY DATA ANALYSIS
 SECTION: 04 - MEASURES EXPLORATION
 SCRIPT:  02_fare_and_tip_structure.sql
 ENGINE:  DuckDB

 DESCRIPTION:
 Analyzes fare, tip, and additional financial measures across
 Yellow Taxi, Green Taxi, and High-Volume For-Hire Vehicle datasets.

 ANALYSIS:
 - Record counts and NULL values.
 - Zero and negative values.
 - Minimum and maximum values.
 - Average, median, and standard deviation.
 - P25, P75, P90, and P95 percentiles.

 INPUT:
 - yellow_taxi_transformed
 - green_taxi_transformed
 - high_volume_for_hire_vehicle_transformed

 NOTES:
 - Uses the transformed datasets as the analytical starting point.
 - FHV is excluded because it does not contain comparable
   financial measures.
 - Financial metrics retain their original dataset definitions.
 - NULL, zero, and negative values are preserved and reported.
 - Does not modify source or intermediate datasets.

 EXECUTION:
 ./run.sh sql/06_exploratory_data_analysis/04_measures_exploration/02_fare_and_tip_structure.sql
=================================================================
*/

-- =========================================================
-- 1. FARE AND TIP STRUCTURE
-- =========================================================

-- 1.1 Descriptive statistics and dispersion percentiles across financial measures
WITH financial_summary AS (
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
            CAST(fare_amount AS DOUBLE) AS fare_amount,
            CAST(tip_amount AS DOUBLE) AS tip_amount,
            CAST(total_amount AS DOUBLE) AS total_amount,
            CAST(tolls_amount AS DOUBLE) AS tolls_amount
        FROM yellow_taxi_transformed
    )
    UNPIVOT INCLUDE NULLS (
        metric_value FOR metric IN (
            fare_amount,
            tip_amount,
            total_amount,
            tolls_amount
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
            CAST(fare_amount AS DOUBLE) AS fare_amount,
            CAST(tip_amount AS DOUBLE) AS tip_amount,
            CAST(total_amount AS DOUBLE) AS total_amount,
            CAST(tolls_amount AS DOUBLE) AS tolls_amount
        FROM green_taxi_transformed
    )
    UNPIVOT INCLUDE NULLS (
        metric_value FOR metric IN (
            fare_amount,
            tip_amount,
            total_amount,
            tolls_amount
        )
    )
    GROUP BY metric

    UNION ALL

    -- High-Volume For-Hire Vehicle
    SELECT
        3 AS sort_order,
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
            CAST(base_passenger_fare AS DOUBLE) AS base_passenger_fare,
            CAST(tips AS DOUBLE) AS tips,
            CAST(driver_pay AS DOUBLE) AS driver_pay,
            CAST(tolls AS DOUBLE) AS tolls
        FROM high_volume_for_hire_vehicle_transformed
    )
    UNPIVOT INCLUDE NULLS (
        metric_value FOR metric IN (
            base_passenger_fare,
            tips,
            driver_pay,
            tolls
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
FROM financial_summary
ORDER BY
    sort_order,
    metric;