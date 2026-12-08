/*
=================================================================
 PROJECT: NYC-Mobility-Analytics
 PHASE:   06 - EXPLORATORY DATA ANALYSIS
 SECTION: 02 - DIMENSIONS EXPLORATION
 SCRIPT:  01_taxi_operational_dimensions.sql
 ENGINE:  DuckDB

 DESCRIPTION:
 Analyzes the distribution of operational dimensions across
 the Yellow Taxi and Green Taxi datasets.

 ANALYSIS:
 - Record frequency by VendorID.
 - Record frequency by RatecodeID.
 - Record frequency by passenger_count.
 - Percentage contribution of each category within its dataset.
 - Identification and quantification of NULL values.

 INPUT:
 - yellow_taxi_transformed
 - green_taxi_transformed

 NOTES:
 - Uses the transformed datasets as the analytical starting point.
 - Operational dimensions are treated as categorical attributes.
 - NULL values are retained and quantified.
 - Percentages are calculated independently for each dataset
   and dimension.
 - FHV and HVFHV are excluded because they have different
   operational attributes.
 - Does not modify source or intermediate datasets.

 EXECUTION:
 ./run.sh sql/06_exploratory_data_analysis/02_dimensions_exploration/01_taxi_operational_dimensions.sql
=================================================================
*/

-- =========================================================
-- 1. TAXI OPERATIONAL DIMENSIONS
-- =========================================================

-- 1.1 Single-pass distribution across VendorID, RatecodeID, and passenger_count
WITH dimension_counts AS (
    -- Yellow Taxi
    SELECT
        1 AS sort_order,
        'Yellow Taxi' AS dataset,
        CASE
            WHEN GROUPING(VendorID) = 0 THEN 'VendorID'
            WHEN GROUPING(RatecodeID) = 0 THEN 'RatecodeID'
            WHEN GROUPING(passenger_count) = 0 THEN 'passenger_count'
        END AS dimension,
        COALESCE(
            CAST(VendorID AS VARCHAR),
            CAST(RatecodeID AS VARCHAR),
            CAST(passenger_count AS VARCHAR)
        ) AS dimension_value,
        COUNT(*) AS total_records
    FROM yellow_taxi_transformed
    GROUP BY GROUPING SETS ((VendorID), (RatecodeID), (passenger_count))

    UNION ALL

    -- Green Taxi
    SELECT
        2 AS sort_order,
        'Green Taxi' AS dataset,
        CASE
            WHEN GROUPING(VendorID) = 0 THEN 'VendorID'
            WHEN GROUPING(RatecodeID) = 0 THEN 'RatecodeID'
            WHEN GROUPING(passenger_count) = 0 THEN 'passenger_count'
        END AS dimension,
        COALESCE(
            CAST(VendorID AS VARCHAR),
            CAST(RatecodeID AS VARCHAR),
            CAST(passenger_count AS VARCHAR)
        ) AS dimension_value,
        COUNT(*) AS total_records
    FROM green_taxi_transformed
    GROUP BY GROUPING SETS ((VendorID), (RatecodeID), (passenger_count))
)
SELECT
    dataset,
    dimension,
    dimension_value,
    total_records,
    ROUND(
        100.0 * total_records / SUM(total_records) OVER (PARTITION BY dataset, dimension),
        4
    ) AS percentage
FROM dimension_counts
ORDER BY
    sort_order,
    dimension,
    total_records DESC NULLS LAST;