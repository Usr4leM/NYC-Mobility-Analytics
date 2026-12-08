/*
=================================================================
 PROJECT: NYC-Mobility-Analytics
 PHASE:   06 - EXPLORATORY DATA ANALYSIS
 SECTION: 06 - RANKING
 SCRIPT:  02_top_providers_and_bases.sql
 ENGINE:  DuckDB

 DESCRIPTION:
 Identifies the providers and operational bases with the
 highest trip volumes across the NYC TLC mobility datasets.

 ANALYSIS:
 - Top 10 Yellow Taxi vendors.
 - Top 10 Green Taxi vendors.
 - Top 10 FHV dispatching bases.
 - Top 10 FHV affiliated bases.
 - Top 10 HVFHV dispatching bases.
 - Top 10 HVFHV originating bases.
 - Trip counts and percentages against total dataset volume.

 INPUT:
 - yellow_taxi_transformed
 - green_taxi_transformed
 - for_hire_vehicle_transformed
 - high_volume_for_hire_vehicle_transformed

 NOTES:
 - Uses transformed datasets as the analytical starting point.
 - Each operational dimension is ranked independently.
 - NULL categories are excluded from rankings while total dataset
   volume includes all records.
 - Percentages are calculated against total dataset records.
 - Does not modify source or intermediate datasets.

 EXECUTION:
 ./run.sh sql/06_exploratory_data_analysis/06_ranking/02_top_providers_and_bases.sql
=================================================================
*/

-- =========================================================
-- 1. PROVIDER AND OPERATIONAL BASE RANKINGS
-- =========================================================

-- 1.1 Single-pass Top-10 ranking across vendors and operational bases
WITH aggregated_categories AS (
    -- Yellow Taxi
    SELECT
        1 AS sort_order,
        'Yellow Taxi' AS dataset,
        'VendorID' AS dimension,
        GROUPING(VendorID) AS is_total,
        CAST(VendorID AS VARCHAR) AS category,
        COUNT(*) AS total_trips
    FROM yellow_taxi_transformed
    GROUP BY GROUPING SETS ((VendorID), ())

    UNION ALL

    -- Green Taxi
    SELECT
        2 AS sort_order,
        'Green Taxi' AS dataset,
        'VendorID' AS dimension,
        GROUPING(VendorID) AS is_total,
        CAST(VendorID AS VARCHAR) AS category,
        COUNT(*) AS total_trips
    FROM green_taxi_transformed
    GROUP BY GROUPING SETS ((VendorID), ())

    UNION ALL

    -- For-Hire Vehicle
    SELECT
        3 AS sort_order,
        'For-Hire Vehicle' AS dataset,
        CASE
            WHEN GROUPING(dispatching_base_num) = 0 THEN 'dispatching_base_num'
            WHEN GROUPING(Affiliated_base_number) = 0 THEN 'Affiliated_base_number'
            ELSE 'TOTAL'
        END AS dimension,
        CASE
            WHEN GROUPING(dispatching_base_num) = 1
             AND GROUPING(Affiliated_base_number) = 1
                THEN 1
            ELSE 0
        END AS is_total,
        COALESCE(
            CAST(dispatching_base_num AS VARCHAR),
            CAST(Affiliated_base_number AS VARCHAR)
        ) AS category,
        COUNT(*) AS total_trips
    FROM for_hire_vehicle_transformed
    GROUP BY GROUPING SETS ((dispatching_base_num), (Affiliated_base_number), ())

    UNION ALL

    -- High-Volume For-Hire Vehicle
    SELECT
        4 AS sort_order,
        'High-Volume For-Hire Vehicle' AS dataset,
        CASE
            WHEN GROUPING(dispatching_base_num) = 0 THEN 'dispatching_base_num'
            WHEN GROUPING(originating_base_num) = 0 THEN 'originating_base_num'
            ELSE 'TOTAL'
        END AS dimension,
        CASE
            WHEN GROUPING(dispatching_base_num) = 1
             AND GROUPING(originating_base_num) = 1
                THEN 1
            ELSE 0
        END AS is_total,
        COALESCE(
            CAST(dispatching_base_num AS VARCHAR),
            CAST(originating_base_num AS VARCHAR)
        ) AS category,
        COUNT(*) AS total_trips
    FROM high_volume_for_hire_vehicle_transformed
    GROUP BY GROUPING SETS ((dispatching_base_num), (originating_base_num), ())
),
enriched_categories AS (
    -- Attach total dataset trips (where is_total = 1) to every dimension row
    SELECT
        sort_order,
        dataset,
        dimension,
        is_total,
        category,
        total_trips,
        MAX(CASE WHEN is_total = 1 THEN total_trips END) OVER (PARTITION BY dataset) AS dataset_total_trips
    FROM aggregated_categories
)
SELECT
    dataset,
    dimension,
    ROW_NUMBER() OVER (
        PARTITION BY dataset, dimension
        ORDER BY total_trips DESC, category
    ) AS ranking,
    category,
    total_trips,
    ROUND(100.0 * total_trips / NULLIF(dataset_total_trips, 0), 4) AS percentage
FROM enriched_categories
WHERE is_total = 0
  AND category IS NOT NULL
QUALIFY ranking <= 10
ORDER BY
    sort_order,
    dimension,
    ranking;