/*
=================================================================
 PROJECT: NYC-Mobility-Analytics
 PHASE:   06 - EXPLORATORY DATA ANALYSIS
 SECTION: 03 - DATE EXPLORATION
 SCRIPT:  02_weekday_vs_weekend.sql
 ENGINE:  DuckDB

 DESCRIPTION:
 Compares daily mobility activity between weekdays and weekends
 across all four NYC TLC datasets.

 ANALYSIS:
 - Aggregates records into weekdays and weekends.
 - Calculates total records and observed days per group.
 - Calculates average daily records.
 - Measures each group's share of monthly activity.
 - Calculates the percentage difference in average daily activity
   between weekdays and weekends.

 INPUT:
 - yellow_taxi_transformed
 - green_taxi_transformed
 - for_hire_vehicle_transformed
 - high_volume_for_hire_vehicle_transformed

 NOTES:
 - Restricts the analysis to August 2026 to prevent partial-day
   distortion from out-of-range July records.
 - Weekdays: Monday through Friday (ISO 1-5).
 - Weekends: Saturday and Sunday (ISO 6-7).
 - Percentages are calculated independently for each dataset.
 - Does not modify source or intermediate datasets.

 EXECUTION:
 ./run.sh sql/06_exploratory_data_analysis/03_date_exploration/02_weekday_vs_weekend.sql
=================================================================
*/

-- =========================================================
-- 1. WEEKDAY VS. WEEKEND ACTIVITY
-- =========================================================

-- 1.1 Daily activity comparison between weekdays and weekends (August 2026)
WITH daily_records AS (
    -- Yellow Taxi
    SELECT
        1 AS sort_order,
        'Yellow Taxi' AS dataset,
        pickup_date,
        COUNT(*) AS total_records
    FROM yellow_taxi_transformed
    WHERE pickup_date >= DATE '2026-08-01'
      AND pickup_date < DATE '2026-09-01'
    GROUP BY pickup_date

    UNION ALL

    -- Green Taxi
    SELECT
        2 AS sort_order,
        'Green Taxi' AS dataset,
        pickup_date,
        COUNT(*) AS total_records
    FROM green_taxi_transformed
    WHERE pickup_date >= DATE '2026-08-01'
      AND pickup_date < DATE '2026-09-01'
    GROUP BY pickup_date

    UNION ALL

    -- For-Hire Vehicle
    SELECT
        3 AS sort_order,
        'For-Hire Vehicle' AS dataset,
        pickup_date,
        COUNT(*) AS total_records
    FROM for_hire_vehicle_transformed
    WHERE pickup_date >= DATE '2026-08-01'
      AND pickup_date < DATE '2026-09-01'
    GROUP BY pickup_date

    UNION ALL

    -- High-Volume For-Hire Vehicle
    SELECT
        4 AS sort_order,
        'High-Volume For-Hire Vehicle' AS dataset,
        pickup_date,
        COUNT(*) AS total_records
    FROM high_volume_for_hire_vehicle_transformed
    WHERE pickup_date >= DATE '2026-08-01'
      AND pickup_date < DATE '2026-09-01'
    GROUP BY pickup_date
),
activity_summary AS (
    -- Classify dates into Weekday/Weekend and compute observed days and volume totals
    SELECT
        sort_order,
        dataset,
        CASE
            WHEN EXTRACT(ISODOW FROM pickup_date) IN (6, 7) THEN 'Weekend'
            ELSE 'Weekday'
        END AS day_type,
        COUNT(*) AS observed_days,
        SUM(total_records) AS total_records,
        CAST(SUM(total_records) AS DOUBLE) / COUNT(*) AS raw_avg_daily_records
    FROM daily_records
    GROUP BY
        sort_order,
        dataset,
        day_type
)
SELECT
    dataset,
    day_type,
    observed_days,
    total_records,
    ROUND(raw_avg_daily_records, 2) AS avg_daily_records,
    ROUND(
        100.0 * total_records / SUM(total_records) OVER (PARTITION BY dataset),
        4
    ) AS percentage,
    ROUND(
        100.0 * (
            MAX(CASE WHEN day_type = 'Weekend' THEN raw_avg_daily_records END) OVER (PARTITION BY dataset)
            / NULLIF(MAX(CASE WHEN day_type = 'Weekday' THEN raw_avg_daily_records END) OVER (PARTITION BY dataset), 0)
            - 1
        ),
        2
    ) AS weekend_vs_weekday_change_pct
FROM activity_summary
ORDER BY
    sort_order,
    CASE day_type
        WHEN 'Weekday' THEN 1
        WHEN 'Weekend' THEN 2
    END;