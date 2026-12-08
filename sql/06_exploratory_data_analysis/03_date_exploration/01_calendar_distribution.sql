/*
=================================================================
 PROJECT: NYC-Mobility-Analytics
 PHASE:   06 - EXPLORATORY DATA ANALYSIS
 SECTION: 03 - DATE EXPLORATION
 SCRIPT:  01_calendar_distribution.sql
 ENGINE:  DuckDB

 DESCRIPTION:
 Analyzes daily pickup activity across all four NYC TLC datasets.

 ANALYSIS:
 - Counts records by pickup date.
 - Identifies calendar attributes: year, month, day, and weekday.
 - Calculates each date's share of total dataset records.
 - Preserves all available pickup dates, including dates outside
   August 2026.

 INPUT:
 - yellow_taxi_transformed
 - green_taxi_transformed
 - for_hire_vehicle_transformed
 - high_volume_for_hire_vehicle_transformed

 NOTES:
 - Uses the transformed datasets as the analytical starting point.
 - Percentages are calculated independently for each dataset.
 - Does not modify source or intermediate datasets.

 EXECUTION:
 ./run.sh sql/06_exploratory_data_analysis/03_date_exploration/01_calendar_distribution.sql
=================================================================
*/

-- =========================================================
-- 1. CALENDAR DISTRIBUTION
-- =========================================================

-- 1.1 Daily trip volume, calendar attributes, and relative share per dataset
WITH daily_records AS (
    -- Yellow Taxi
    SELECT
        1 AS sort_order,
        'Yellow Taxi' AS dataset,
        pickup_date,
        COUNT(*) AS total_records
    FROM yellow_taxi_transformed
    GROUP BY pickup_date

    UNION ALL

    -- Green Taxi
    SELECT
        2 AS sort_order,
        'Green Taxi' AS dataset,
        pickup_date,
        COUNT(*) AS total_records
    FROM green_taxi_transformed
    GROUP BY pickup_date

    UNION ALL

    -- For-Hire Vehicle
    SELECT
        3 AS sort_order,
        'For-Hire Vehicle' AS dataset,
        pickup_date,
        COUNT(*) AS total_records
    FROM for_hire_vehicle_transformed
    GROUP BY pickup_date

    UNION ALL

    -- High-Volume For-Hire Vehicle
    SELECT
        4 AS sort_order,
        'High-Volume For-Hire Vehicle' AS dataset,
        pickup_date,
        COUNT(*) AS total_records
    FROM high_volume_for_hire_vehicle_transformed
    GROUP BY pickup_date
)
SELECT
    dataset,
    pickup_date,
    YEAR(pickup_date) AS pickup_year,
    MONTH(pickup_date) AS pickup_month,
    DAY(pickup_date) AS pickup_day,
    CAST(EXTRACT(ISODOW FROM pickup_date) AS INTEGER) AS pickup_weekday,
    DAYNAME(pickup_date) AS pickup_day_name,
    total_records,
    ROUND(
        100.0 * total_records / SUM(total_records) OVER (PARTITION BY dataset),
        4
    ) AS percentage
FROM daily_records
ORDER BY
    sort_order,
    pickup_date;