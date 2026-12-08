/*
=================================================================
 PROJECT: NYC-Mobility-Analytics
 PHASE:   04 - DATA CLEANING
 SCRIPT:  05_cleaning_summary.sql
 ENGINE:  DuckDB

 DESCRIPTION:
 Consolidates the cleaning results from all four TLC datasets
 into a unified summary.

 SCOPE:
 - Summarizes original and cleaned record counts.
 - Calculates removed and retained percentages.
 - Provides individual dataset metrics.
 - Calculates overall cleaning metrics.
 - Validates the consistency of the consolidated results.

 INPUT TABLES:
 - main.yellow_taxi_raw
 - yellow_taxi_clean
 - main.green_taxi_raw
 - green_taxi_clean
 - main.for_hire_vehicle_raw
 - for_hire_vehicle_clean
 - main.high_volume_for_hire_vehicle_raw
 - high_volume_for_hire_vehicle_clean

 OUTPUT:
 TEMP TABLE cleaning_summary

 NOTES:
 - Original source data remains unchanged.
 - Individual cleaning operations are documented in their
   respective scripts.
 - This script consolidates previously generated results
   without repeating individual cleaning operations.
 - The summary is stored temporarily within the same
   DuckDB connection as the cleaned datasets.

 EXECUTION:
 ./run.sh sql/04_data_cleaning/05_cleaning_summary.sql
=================================================================
*/

-- =========================================================
-- 1. CLEANING SUMMARY TABLE GENERATION
-- =========================================================

-- 1.1 Materialize consolidated cleaning metrics into temp table
CREATE OR REPLACE TEMP TABLE cleaning_summary AS
WITH dataset_metrics AS (
    -- Yellow Taxi
    SELECT
        'Yellow Taxi' AS dataset,
        (SELECT COUNT(*) FROM main.yellow_taxi_raw) AS original_records,
        (SELECT COUNT(*) FROM yellow_taxi_clean) AS cleaned_records

    UNION ALL

    -- Green Taxi
    SELECT
        'Green Taxi' AS dataset,
        (SELECT COUNT(*) FROM main.green_taxi_raw) AS original_records,
        (SELECT COUNT(*) FROM green_taxi_clean) AS cleaned_records

    UNION ALL

    -- For-Hire Vehicle
    SELECT
        'For-Hire Vehicle' AS dataset,
        (SELECT COUNT(*) FROM main.for_hire_vehicle_raw) AS original_records,
        (SELECT COUNT(*) FROM for_hire_vehicle_clean) AS cleaned_records

    UNION ALL

    -- High-Volume For-Hire Vehicle
    SELECT
        'High-Volume For-Hire Vehicle' AS dataset,
        (SELECT COUNT(*) FROM main.high_volume_for_hire_vehicle_raw) AS original_records,
        (SELECT COUNT(*) FROM high_volume_for_hire_vehicle_clean) AS cleaned_records
),
summary_metrics AS (
    SELECT
        dataset,
        original_records,
        cleaned_records,
        original_records - cleaned_records AS removed_records
    FROM dataset_metrics
),
final_summary AS (
    -- Individual dataset metrics
    SELECT
        dataset,
        original_records,
        cleaned_records,
        removed_records
    FROM summary_metrics

    UNION ALL

    -- Consolidated metrics across all datasets
    SELECT
        'TOTAL' AS dataset,
        SUM(original_records) AS original_records,
        SUM(cleaned_records) AS cleaned_records,
        SUM(removed_records) AS removed_records
    FROM summary_metrics
)
SELECT
    dataset,
    original_records,
    cleaned_records,
    removed_records,
    ROUND(
        100.0 * removed_records
        / NULLIF(original_records, 0),
        4
    ) AS removed_percentage,
    ROUND(
        100.0 * cleaned_records
        / NULLIF(original_records, 0),
        4
    ) AS retained_percentage
FROM final_summary;

-- =========================================================
-- 2. CLEANING SUMMARY REPORT
-- =========================================================

-- 2.1 Display dataset-level and consolidated cleaning summary
SELECT
    dataset,
    original_records,
    cleaned_records,
    removed_records,
    removed_percentage,
    retained_percentage
FROM cleaning_summary
ORDER BY
    CASE dataset
        WHEN 'Yellow Taxi' THEN 1
        WHEN 'Green Taxi' THEN 2
        WHEN 'For-Hire Vehicle' THEN 3
        WHEN 'High-Volume For-Hire Vehicle' THEN 4
        WHEN 'TOTAL' THEN 5
    END;

-- =========================================================
-- 3. CLEANING SUMMARY VALIDATION
-- =========================================================

-- 3.1 Verify reconciliation between individual rows and TOTAL row
WITH validation_metrics AS (
    SELECT
        COUNT(*) FILTER (WHERE dataset <> 'TOTAL') AS dataset_count,
        SUM(original_records) FILTER (WHERE dataset <> 'TOTAL') AS summed_original_records,
        SUM(cleaned_records) FILTER (WHERE dataset <> 'TOTAL') AS summed_cleaned_records,
        SUM(removed_records) FILTER (WHERE dataset <> 'TOTAL') AS summed_removed_records,
        MAX(original_records) FILTER (WHERE dataset = 'TOTAL') AS total_original_records,
        MAX(cleaned_records) FILTER (WHERE dataset = 'TOTAL') AS total_cleaned_records,
        MAX(removed_records) FILTER (WHERE dataset = 'TOTAL') AS total_removed_records
    FROM cleaning_summary
)
SELECT
    dataset_count,
    CASE
        WHEN dataset_count = 4 THEN 'PASS'
        ELSE 'FAIL'
    END AS dataset_count_validation,
    CASE
        WHEN summed_original_records = total_original_records THEN 'PASS'
        ELSE 'FAIL'
    END AS original_records_validation,
    CASE
        WHEN summed_cleaned_records = total_cleaned_records THEN 'PASS'
        ELSE 'FAIL'
    END AS cleaned_records_validation,
    CASE
        WHEN summed_removed_records = total_removed_records THEN 'PASS'
        ELSE 'FAIL'
    END AS removed_records_validation,
    CASE
        WHEN total_original_records - total_cleaned_records = total_removed_records THEN 'PASS'
        ELSE 'FAIL'
    END AS total_consistency_validation
FROM validation_metrics;