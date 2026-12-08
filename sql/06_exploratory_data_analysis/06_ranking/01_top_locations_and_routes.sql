/*
=================================================================
 PROJECT: NYC-Mobility-Analytics
 PHASE:   06 - EXPLORATORY DATA ANALYSIS
 SECTION: 06 - RANKING
 SCRIPT:  01_top_locations_and_routes.sql
 ENGINE:  DuckDB

 DESCRIPTION:
 Identifies the most frequently used pickup locations,
 dropoff locations, and origin-destination routes across
 the four NYC TLC mobility datasets.

 ANALYSIS:
 - Top 10 pickup locations per dataset.
 - Top 10 dropoff locations per dataset.
 - Top 10 origin-destination routes per dataset.
 - Trip counts and percentages against total dataset volume.
 - Ranking positions.

 INPUT:
 - yellow_taxi_transformed
 - green_taxi_transformed
 - for_hire_vehicle_transformed
 - high_volume_for_hire_vehicle_transformed

 NOTES:
 - Uses transformed datasets as the analytical starting point.
 - NULL location identifiers are excluded from location
   and route rankings, while total dataset volume includes all rows.
 - Percentages are calculated against the total records
   of each dataset.
 - Routes are directional origin-destination combinations.
 - Does not modify source or intermediate datasets.

 EXECUTION:
 ./run.sh sql/06_exploratory_data_analysis/06_ranking/01_top_locations_and_routes.sql
=================================================================
*/

-- =========================================================
-- 1. TOP LOCATIONS AND ORIGIN-DESTINATION ROUTES
-- =========================================================

-- 1.1 Single-pass Top-10 ranking of pickups, dropoffs, and O-D routes per dataset
WITH aggregated_movements AS (
    -- Yellow Taxi
    SELECT
        1 AS sort_order,
        'Yellow Taxi' AS dataset,
        GROUPING(PULocationID) AS g_pu,
        GROUPING(DOLocationID) AS g_do,
        PULocationID,
        DOLocationID,
        COUNT(*) AS total_trips
    FROM yellow_taxi_transformed
    GROUP BY GROUPING SETS ((PULocationID), (DOLocationID), (PULocationID, DOLocationID), ())

    UNION ALL

    -- Green Taxi
    SELECT
        2 AS sort_order,
        'Green Taxi' AS dataset,
        GROUPING(PULocationID) AS g_pu,
        GROUPING(DOLocationID) AS g_do,
        PULocationID,
        DOLocationID,
        COUNT(*) AS total_trips
    FROM green_taxi_transformed
    GROUP BY GROUPING SETS ((PULocationID), (DOLocationID), (PULocationID, DOLocationID), ())

    UNION ALL

    -- For-Hire Vehicle
    SELECT
        3 AS sort_order,
        'For-Hire Vehicle' AS dataset,
        GROUPING(PUlocationID) AS g_pu,
        GROUPING(DOlocationID) AS g_do,
        PUlocationID AS PULocationID,
        DOlocationID AS DOLocationID,
        COUNT(*) AS total_trips
    FROM for_hire_vehicle_transformed
    GROUP BY GROUPING SETS ((PUlocationID), (DOlocationID), (PUlocationID, DOlocationID), ())

    UNION ALL

    -- High-Volume For-Hire Vehicle
    SELECT
        4 AS sort_order,
        'High-Volume For-Hire Vehicle' AS dataset,
        GROUPING(PULocationID) AS g_pu,
        GROUPING(DOLocationID) AS g_do,
        PULocationID,
        DOLocationID,
        COUNT(*) AS total_trips
    FROM high_volume_for_hire_vehicle_transformed
    GROUP BY GROUPING SETS ((PULocationID), (DOLocationID), (PULocationID, DOLocationID), ())
),
enriched_movements AS (
    -- Attach total dataset trips from the grand-total grouping set (g_pu=1, g_do=1) and label categories
    SELECT
        sort_order,
        dataset,
        CASE
            WHEN g_pu = 0 AND g_do = 1 THEN 'Pickup'
            WHEN g_pu = 1 AND g_do = 0 THEN 'Dropoff'
            WHEN g_pu = 0 AND g_do = 0 THEN 'Route'
        END AS analysis_type,
        PULocationID,
        DOLocationID,
        total_trips,
        MAX(CASE WHEN g_pu = 1 AND g_do = 1 THEN total_trips END) OVER (PARTITION BY dataset) AS dataset_total_trips
    FROM aggregated_movements
)
SELECT
    dataset,
    analysis_type,
    ROW_NUMBER() OVER (
        PARTITION BY dataset, analysis_type
        ORDER BY total_trips DESC, PULocationID NULLS LAST, DOLocationID NULLS LAST
    ) AS ranking,
    PULocationID,
    DOLocationID,
    total_trips,
    ROUND(100.0 * total_trips / NULLIF(dataset_total_trips, 0), 4) AS percentage
FROM enriched_movements
WHERE analysis_type IS NOT NULL
  AND (
      (analysis_type = 'Pickup' AND PULocationID IS NOT NULL)
      OR (analysis_type = 'Dropoff' AND DOLocationID IS NOT NULL)
      OR (analysis_type = 'Route' AND PULocationID IS NOT NULL AND DOLocationID IS NOT NULL)
  )
QUALIFY ranking <= 10
ORDER BY
    sort_order,
    CASE analysis_type
        WHEN 'Pickup' THEN 1
        WHEN 'Dropoff' THEN 2
        WHEN 'Route' THEN 3
    END,
    ranking;