/*
=================================================================
 PROJECT: NYC-Mobility-Analytics
 PHASE:   06 - EXPLORATORY DATA ANALYSIS
 SECTION: 01 - DATABASE EXPLORATION
 SCRIPT:  01_dataset_overview.sql
 ENGINE:  DuckDB

 DESCRIPTION:
 Provides a general overview of the four NYC TLC datasets
 after data cleaning and transformation.

 ANALYSIS:
 - Total records per dataset.
 - Dataset contribution to the overall record volume.
 - Total records across all four datasets.

 INPUT:
 - yellow_taxi_transformed
 - green_taxi_transformed
 - for_hire_vehicle_transformed
 - high_volume_for_hire_vehicle_transformed

 NOTES:
 - Uses the transformed datasets as the analytical starting point.
 - Does not modify source or intermediate datasets.
 - Results are generated directly through SQL queries.

 EXECUTION:
 ./run.sh sql/06_exploratory_data_analysis/01_database_exploration/01_dataset_overview.sql
=================================================================
*/

-- =========================================================
-- 1. DATASET OVERVIEW
-- =========================================================

-- 1.1 Record counts and volume contribution across transformed datasets
WITH dataset_counts AS (
    -- Yellow Taxi
    SELECT
        1 AS sort_order,
        'Yellow Taxi' AS dataset,
        COUNT(*) AS total_records
    FROM yellow_taxi_transformed

    UNION ALL

    -- Green Taxi
    SELECT
        2 AS sort_order,
        'Green Taxi' AS dataset,
        COUNT(*) AS total_records
    FROM green_taxi_transformed

    UNION ALL

    -- For-Hire Vehicle
    SELECT
        3 AS sort_order,
        'For-Hire Vehicle' AS dataset,
        COUNT(*) AS total_records
    FROM for_hire_vehicle_transformed

    UNION ALL

    -- High-Volume For-Hire Vehicle
    SELECT
        4 AS sort_order,
        'High-Volume For-Hire Vehicle' AS dataset,
        COUNT(*) AS total_records
    FROM high_volume_for_hire_vehicle_transformed
),
summary AS (
    -- Calculate relative share per dataset using a window function
    SELECT
        sort_order,
        dataset,
        total_records,
        ROUND(100.0 * total_records / SUM(total_records) OVER (), 4) AS percentage
    FROM dataset_counts

    UNION ALL

    -- Grand total across all datasets
    SELECT
        5 AS sort_order,
        'TOTAL' AS dataset,
        SUM(total_records) AS total_records,
        100.0000 AS percentage
    FROM dataset_counts
)
SELECT
    dataset,
    total_records,
    percentage
FROM summary
ORDER BY sort_order;