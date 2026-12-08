/*
=================================================================
 PROJECT: NYC-Mobility-Analytics
 PHASE:   06 - EXPLORATORY DATA ANALYSIS
 SECTION: 05 - MAGNITUDE
 SCRIPT:  02_financial_totals.sql
 ENGINE:  DuckDB

 DESCRIPTION:
 Calculates the overall financial magnitude of Yellow Taxi,
 Green Taxi, and High-Volume For-Hire Vehicle datasets.

 ANALYSIS:
 - Total fare amounts.
 - Total tips.
 - Total tolls.
 - Total amounts or driver payments.
 - NULL and negative value counts.
 - Average financial amount per record.

 INPUT:
 - yellow_taxi_transformed
 - green_taxi_transformed
 - high_volume_for_hire_vehicle_transformed

 NOTES:
 - Uses transformed datasets as the analytical starting point.
 - No additional filtering or record exclusion is applied.
 - Financial measures retain their original dataset definitions.
 - Financial totals are not directly comparable across
   different service types.
 - Negative values are preserved and included in the totals.
 - Does not modify source or intermediate datasets.

 EXECUTION:
 ./run.sh sql/06_exploratory_data_analysis/05_magnitude/02_financial_totals.sql
=================================================================
*/

-- =========================================================
-- 1. FINANCIAL TOTALS
-- =========================================================

-- 1.1 Aggregated financial magnitudes, averages, and negative/NULL counts
WITH financial_totals AS (
    -- Yellow Taxi
    SELECT
        1 AS sort_order,
        'Yellow Taxi' AS dataset,
        metric,
        COUNT(*) AS total_records,
        COUNT(metric_value) AS non_null_count,
        COUNT(*) - COUNT(metric_value) AS null_count,
        COUNT(*) FILTER (WHERE metric_value < 0) AS negative_count,
        SUM(metric_value) AS total_amount,
        AVG(metric_value) AS average_amount
    FROM (
        SELECT
            CAST(fare_amount AS DOUBLE) AS fare_amount,
            CAST(tip_amount AS DOUBLE) AS tip_amount,
            CAST(tolls_amount AS DOUBLE) AS tolls_amount,
            CAST(total_amount AS DOUBLE) AS total_amount
        FROM yellow_taxi_transformed
    )
    UNPIVOT INCLUDE NULLS (
        metric_value FOR metric IN (
            fare_amount,
            tip_amount,
            tolls_amount,
            total_amount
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
        COUNT(*) FILTER (WHERE metric_value < 0) AS negative_count,
        SUM(metric_value) AS total_amount,
        AVG(metric_value) AS average_amount
    FROM (
        SELECT
            CAST(fare_amount AS DOUBLE) AS fare_amount,
            CAST(tip_amount AS DOUBLE) AS tip_amount,
            CAST(tolls_amount AS DOUBLE) AS tolls_amount,
            CAST(total_amount AS DOUBLE) AS total_amount
        FROM green_taxi_transformed
    )
    UNPIVOT INCLUDE NULLS (
        metric_value FOR metric IN (
            fare_amount,
            tip_amount,
            tolls_amount,
            total_amount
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
        COUNT(*) FILTER (WHERE metric_value < 0) AS negative_count,
        SUM(metric_value) AS total_amount,
        AVG(metric_value) AS average_amount
    FROM (
        SELECT
            CAST(base_passenger_fare AS DOUBLE) AS base_passenger_fare,
            CAST(tips AS DOUBLE) AS tips,
            CAST(tolls AS DOUBLE) AS tolls,
            CAST(driver_pay AS DOUBLE) AS driver_pay
        FROM high_volume_for_hire_vehicle_transformed
    )
    UNPIVOT INCLUDE NULLS (
        metric_value FOR metric IN (
            base_passenger_fare,
            tips,
            tolls,
            driver_pay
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
    negative_count,
    ROUND(total_amount, 2) AS total_amount,
    ROUND(average_amount, 4) AS average_amount
FROM financial_totals
ORDER BY
    sort_order,
    metric;