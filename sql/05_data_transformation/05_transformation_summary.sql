/*
=================================================================
 PROJECT: NYC-Mobility-Analytics
 PHASE:   05 - DATA TRANSFORMATION
 SCRIPT:  05_transformation_summary.sql
 ENGINE:  DuckDB

 DESCRIPTION:
 Consolidates the transformation results across all four
 NYC TLC datasets.

 SUMMARY METRICS:
 - Number of records in each cleaned dataset.
 - Number of records in each transformed dataset.
 - Record count difference.
 - Number of derived variables created per dataset.

 INPUT:
 - yellow_taxi_clean
 - green_taxi_clean
 - for_hire_vehicle_clean
 - high_volume_for_hire_vehicle_clean
 - yellow_taxi_transformed
 - green_taxi_transformed
 - for_hire_vehicle_transformed
 - high_volume_for_hire_vehicle_transformed

 OUTPUT:
 TEMP TABLE transformation_summary

 NOTES:
 - The summary provides an overview of the transformation
   process across all four datasets.
 - Dataset-specific attributes are preserved.
 - No additional transformations or record filtering
   are performed.
 - Derived variable counts are reported per dataset; the TOTAL
   row reports NULL because derived attributes overlap across schemas.
 - The summary table is stored temporarily within the
   same DuckDB connection.

 EXECUTION:
 ./run.sh sql/05_data_transformation/05_transformation_summary.sql
=================================================================
*/

-- =========================================================
-- 1. TRANSFORMATION SUMMARY
-- =========================================================

-- 1.1 Materialize consolidated transformation metrics into temp table
CREATE OR REPLACE TEMP TABLE transformation_summary AS
WITH dataset_counts AS (
    -- Yellow Taxi
    SELECT
        1 AS sort_order,
        'Yellow Taxi' AS dataset,
        (SELECT COUNT(*) FROM yellow_taxi_clean) AS cleaned_records,
        (SELECT COUNT(*) FROM yellow_taxi_transformed) AS transformed_records,
        9 AS derived_variables

    UNION ALL

    -- Green Taxi
    SELECT
        2 AS sort_order,
        'Green Taxi' AS dataset,
        (SELECT COUNT(*) FROM green_taxi_clean) AS cleaned_records,
        (SELECT COUNT(*) FROM green_taxi_transformed) AS transformed_records,
        9 AS derived_variables

    UNION ALL

    -- For-Hire Vehicle
    SELECT
        3 AS sort_order,
        'For-Hire Vehicle' AS dataset,
        (SELECT COUNT(*) FROM for_hire_vehicle_clean) AS cleaned_records,
        (SELECT COUNT(*) FROM for_hire_vehicle_transformed) AS transformed_records,
        8 AS derived_variables

    UNION ALL

    -- High-Volume For-Hire Vehicle
    SELECT
        4 AS sort_order,
        'High-Volume For-Hire Vehicle' AS dataset,
        (SELECT COUNT(*) FROM high_volume_for_hire_vehicle_clean) AS cleaned_records,
        (SELECT COUNT(*) FROM high_volume_for_hire_vehicle_transformed) AS transformed_records,
        12 AS derived_variables
)
SELECT
    sort_order,
    dataset,
    cleaned_records,
    transformed_records,
    transformed_records - cleaned_records AS record_difference,
    derived_variables
FROM dataset_counts

UNION ALL

SELECT
    5 AS sort_order,
    'TOTAL' AS dataset,
    SUM(cleaned_records) AS cleaned_records,
    SUM(transformed_records) AS transformed_records,
    SUM(transformed_records - cleaned_records) AS record_difference,
    CAST(NULL AS INTEGER) AS derived_variables
FROM dataset_counts;

-- =========================================================
-- 2. TRANSFORMATION SUMMARY REPORT
-- =========================================================

-- 2.1 Display dataset-level and consolidated transformation summary
SELECT
    dataset,
    cleaned_records,
    transformed_records,
    record_difference,
    derived_variables
FROM transformation_summary
ORDER BY sort_order;

-- =========================================================
-- 3. TRANSFORMATION VALIDATION
-- =========================================================

-- 3.1 Verify all 4 datasets preserved exact record counts
SELECT
    COUNT(*) FILTER (WHERE dataset <> 'TOTAL') AS datasets_processed,
    COUNT(*) FILTER (WHERE dataset <> 'TOTAL' AND record_difference = 0) AS datasets_with_matching_record_counts,
    COUNT(*) FILTER (WHERE dataset <> 'TOTAL' AND record_difference <> 0) AS datasets_with_record_count_differences,
    CASE
        WHEN COUNT(*) FILTER (WHERE dataset <> 'TOTAL') = 4
         AND COUNT(*) FILTER (WHERE dataset <> 'TOTAL' AND record_difference = 0) = 4
            THEN 'PASS'
        ELSE 'REVIEW'
    END AS validation_status
FROM transformation_summary;