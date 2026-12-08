/*
=================================================================
 PROJECT: NYC-Mobility-Analytics
 PHASE:   06 - EXPLORATORY DATA ANALYSIS
 SECTION: 06 - RANKING
 SCRIPT:  03_peak_activity_windows.sql
 ENGINE:  DuckDB

 DESCRIPTION:
 Identifies the recurring weekday-hour combinations with the
 highest pickup activity across the NYC TLC mobility datasets.

 ANALYSIS:
 - Top 10 weekday-hour combinations per dataset.
 - Total trips recorded within each activity window.
 - Number of observed dates for each window.
 - Average trips per observed date.
 - Percentage of total dataset activity.

 INPUT:
 - yellow_taxi_transformed
 - green_taxi_transformed
 - for_hire_vehicle_transformed
 - high_volume_for_hire_vehicle_transformed

 NOTES:
 - Uses transformed datasets as the analytical starting point.
 - Considers pickup activity during August 2026.
 - Weekdays follow ISO numbering (Monday = 1, Sunday = 7).
 - Activity windows are ranked by average trips per observed date
   to normalize unequal weekday counts in August 2026 (5 Sat/Sun/Mon
   vs. 4 Tue-Fri).
 - Percentages are calculated against total August records
   within each dataset.
 - Does not modify source or intermediate datasets.

 EXECUTION:
 ./run.sh sql/06_exploratory_data_analysis/06_ranking/03_peak_activity_windows.sql
=================================================================
*/

-- =========================================================
-- 1. PEAK WEEKDAY-HOUR ACTIVITY WINDOWS
-- =========================================================

-- 1.1 Single-pass Top-10 weekday-hour windows normalized by observed dates (August 2026)
WITH aggregated_activity AS (
    -- Yellow Taxi
    SELECT
        1 AS sort_order,
        'Yellow Taxi' AS dataset,
        pickup_day_of_week,
        pickup_day_name,
        pickup_hour,
        GROUPING(pickup_day_of_week) AS is_total,
        COUNT(*) AS total_trips,
        COUNT(DISTINCT pickup_date) AS observed_dates
    FROM yellow_taxi_transformed
    WHERE pickup_date >= DATE '2026-08-01'
      AND pickup_date < DATE '2026-09-01'
    GROUP BY GROUPING SETS (
        (pickup_day_of_week, pickup_day_name, pickup_hour),
        ()
    )

    UNION ALL

    -- Green Taxi
    SELECT
        2 AS sort_order,
        'Green Taxi' AS dataset,
        pickup_day_of_week,
        pickup_day_name,
        pickup_hour,
        GROUPING(pickup_day_of_week) AS is_total,
        COUNT(*) AS total_trips,
        COUNT(DISTINCT pickup_date) AS observed_dates
    FROM green_taxi_transformed
    WHERE pickup_date >= DATE '2026-08-01'
      AND pickup_date < DATE '2026-09-01'
    GROUP BY GROUPING SETS (
        (pickup_day_of_week, pickup_day_name, pickup_hour),
        ()
    )

    UNION ALL

    -- For-Hire Vehicle
    SELECT
        3 AS sort_order,
        'For-Hire Vehicle' AS dataset,
        pickup_day_of_week,
        pickup_day_name,
        pickup_hour,
        GROUPING(pickup_day_of_week) AS is_total,
        COUNT(*) AS total_trips,
        COUNT(DISTINCT pickup_date) AS observed_dates
    FROM for_hire_vehicle_transformed
    WHERE pickup_date >= DATE '2026-08-01'
      AND pickup_date < DATE '2026-09-01'
    GROUP BY GROUPING SETS (
        (pickup_day_of_week, pickup_day_name, pickup_hour),
        ()
    )

    UNION ALL

    -- High-Volume For-Hire Vehicle
    SELECT
        4 AS sort_order,
        'High-Volume For-Hire Vehicle' AS dataset,
        pickup_day_of_week,
        pickup_day_name,
        pickup_hour,
        GROUPING(pickup_day_of_week) AS is_total,
        COUNT(*) AS total_trips,
        COUNT(DISTINCT pickup_date) AS observed_dates
    FROM high_volume_for_hire_vehicle_transformed
    WHERE pickup_date >= DATE '2026-08-01'
      AND pickup_date < DATE '2026-09-01'
    GROUP BY GROUPING SETS (
        (pickup_day_of_week, pickup_day_name, pickup_hour),
        ()
    )
),
enriched_activity AS (
    -- Attach total August trips (where is_total = 1) to each weekday-hour window
    SELECT
        sort_order,
        dataset,
        pickup_day_of_week,
        pickup_day_name,
        pickup_hour,
        is_total,
        total_trips,
        observed_dates,
        MAX(CASE WHEN is_total = 1 THEN total_trips END) OVER (PARTITION BY dataset) AS dataset_total_trips
    FROM aggregated_activity
)
SELECT
    dataset,
    ROW_NUMBER() OVER (
        PARTITION BY dataset
        ORDER BY
            CAST(total_trips AS DOUBLE) / NULLIF(observed_dates, 0) DESC,
            total_trips DESC,
            pickup_day_of_week,
            pickup_hour
    ) AS ranking,
    pickup_day_of_week,
    pickup_day_name,
    pickup_hour,
    total_trips,
    observed_dates,
    ROUND(CAST(total_trips AS DOUBLE) / NULLIF(observed_dates, 0), 2) AS avg_trips_per_observed_date,
    ROUND(100.0 * total_trips / NULLIF(dataset_total_trips, 0), 4) AS percentage
FROM enriched_activity
WHERE is_total = 0
QUALIFY ranking <= 10
ORDER BY
    sort_order,
    ranking;