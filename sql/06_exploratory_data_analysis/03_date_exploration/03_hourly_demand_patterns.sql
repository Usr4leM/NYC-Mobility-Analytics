/*
=================================================================
 PROJECT: NYC-Mobility-Analytics
 PHASE:   06 - EXPLORATORY DATA ANALYSIS
 SECTION: 03 - DATE EXPLORATION
 SCRIPT:  03_hourly_demand_patterns.sql
 ENGINE:  DuckDB

 DESCRIPTION:
 Analyzes hourly pickup activity across all four NYC TLC datasets.

 ANALYSIS:
 - Counts records by pickup hour.
 - Calculates each hour's share of total dataset activity.
 - Calculates average daily records per hour.
 - Identifies peak and lowest activity hours via ranking.

 INPUT:
 - yellow_taxi_transformed
 - green_taxi_transformed
 - for_hire_vehicle_transformed
 - high_volume_for_hire_vehicle_transformed

 NOTES:
 - Restricts the analysis to August 2026.
 - Uses the pre-derived pickup_hour column from the transformed datasets.
 - Percentages and rankings are calculated independently per dataset.
 - Does not modify source or intermediate datasets.

 EXECUTION:
 ./run.sh sql/06_exploratory_data_analysis/03_date_exploration/03_hourly_demand_patterns.sql
=================================================================
*/

-- =========================================================
-- 1. HOURLY DEMAND DISTRIBUTION
-- =========================================================

-- 1.1 Hourly trip volume, daily average, share, and rank per dataset (August 2026)
WITH hourly_records AS (
    -- Yellow Taxi
    SELECT
        1 AS sort_order,
        'Yellow Taxi' AS dataset,
        pickup_hour,
        COUNT(*) AS total_records,
        COUNT(DISTINCT pickup_date) AS observed_days
    FROM yellow_taxi_transformed
    WHERE pickup_date >= DATE '2026-08-01'
      AND pickup_date < DATE '2026-09-01'
    GROUP BY pickup_hour

    UNION ALL

    -- Green Taxi
    SELECT
        2 AS sort_order,
        'Green Taxi' AS dataset,
        pickup_hour,
        COUNT(*) AS total_records,
        COUNT(DISTINCT pickup_date) AS observed_days
    FROM green_taxi_transformed
    WHERE pickup_date >= DATE '2026-08-01'
      AND pickup_date < DATE '2026-09-01'
    GROUP BY pickup_hour

    UNION ALL

    -- For-Hire Vehicle
    SELECT
        3 AS sort_order,
        'For-Hire Vehicle' AS dataset,
        pickup_hour,
        COUNT(*) AS total_records,
        COUNT(DISTINCT pickup_date) AS observed_days
    FROM for_hire_vehicle_transformed
    WHERE pickup_date >= DATE '2026-08-01'
      AND pickup_date < DATE '2026-09-01'
    GROUP BY pickup_hour

    UNION ALL

    -- High-Volume For-Hire Vehicle
    SELECT
        4 AS sort_order,
        'High-Volume For-Hire Vehicle' AS dataset,
        pickup_hour,
        COUNT(*) AS total_records,
        COUNT(DISTINCT pickup_date) AS observed_days
    FROM high_volume_for_hire_vehicle_transformed
    WHERE pickup_date >= DATE '2026-08-01'
      AND pickup_date < DATE '2026-09-01'
    GROUP BY pickup_hour
)
SELECT
    dataset,
    pickup_hour,
    total_records,
    ROUND(CAST(total_records AS DOUBLE) / NULLIF(observed_days, 0), 2) AS avg_daily_records,
    ROUND(
        100.0 * total_records / SUM(total_records) OVER (PARTITION BY dataset),
        4
    ) AS percentage,
    RANK() OVER (
        PARTITION BY dataset
        ORDER BY total_records DESC
    ) AS activity_rank
FROM hourly_records
ORDER BY
    sort_order,
    pickup_hour;