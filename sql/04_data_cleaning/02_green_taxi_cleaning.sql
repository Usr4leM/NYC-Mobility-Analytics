/*
=================================================================
 PROJECT: NYC-Mobility-Analytics
 PHASE:   04 - DATA CLEANING
 SCRIPT:  02_green_taxi_cleaning.sql
 ENGINE:  DuckDB

 DESCRIPTION:
 Cleans the Green Taxi dataset by applying conservative
 record-level filtering rules.

 CLEANING RULES:
 - Removes records outside the target pickup year (2026).
 - Removes exact duplicate records, if present.

 PRESERVATION RULES:
 - Retains NULL values.
 - Retains zero-duration trips.
 - Retains unusual trip distances and speeds.
 - Retains zero-distance trips.
 - Retains negative monetary values.
 - Does not perform arbitrary value imputation.

 OUTPUT:
 TEMP TABLE green_taxi_clean

 NOTES:
 - Original source data remains unchanged.
 - Cleaning decisions are based on findings from Phase 03.
 - Potential anomalies are retained unless their exclusion
   is justified by the defined cleaning rules.
 - Consolidated audit query verifies row counts,
   deduplication breakdown, and rule compliance.
 - The cleaned dataset is stored temporarily for downstream
   analysis within the same DuckDB connection.

 EXECUTION:
 ./run.sh sql/04_data_cleaning/02_green_taxi_cleaning.sql
=================================================================
*/

-- =========================================================
-- 1. GREEN TAXI: DATA CLEANING
-- =========================================================

-- 1.1 Materialize cleaned dataset in memory (temp table)
CREATE OR REPLACE TEMP TABLE green_taxi_clean AS
SELECT DISTINCT *
FROM main.green_taxi_raw
WHERE
    -- Keep records within the target pickup year
    lpep_pickup_datetime IS NULL
    OR YEAR(lpep_pickup_datetime) = 2026;

-- =========================================================
-- 2. CONSOLIDATED AUDIT: SUMMARY, BREAKDOWN & VALIDATION
-- =========================================================

-- 2.1 Verify row counts, deduplication impact, and rule compliance
WITH raw_metrics AS (
    SELECT
        COUNT(*) AS original_records,

        -- Count records passing the temporal rule before deduplication
        COUNT(*) FILTER (
            WHERE lpep_pickup_datetime IS NULL
               OR YEAR(lpep_pickup_datetime) = 2026
        ) AS eligible_records
    FROM main.green_taxi_raw
)
SELECT
    'Green Taxi' AS dataset,

    -- Summary & breakdown metrics
    r.original_records,
    r.eligible_records,
    COUNT(*) AS cleaned_records,
    r.eligible_records - COUNT(*) AS removed_exact_duplicates,
    r.original_records - COUNT(*) AS total_removed_records,
    ROUND(
        100.0 * (r.original_records - COUNT(*))
        / NULLIF(r.original_records, 0),
        4
    ) AS removed_percentage,
    ROUND(
        100.0 * COUNT(*)
        / NULLIF(r.original_records, 0),
        4
    ) AS retained_percentage,

    -- Validation check
    COUNT(*) FILTER (
        WHERE lpep_pickup_datetime IS NOT NULL
          AND YEAR(lpep_pickup_datetime) <> 2026
    ) AS outside_target_year_records
FROM green_taxi_clean
CROSS JOIN raw_metrics AS r
GROUP BY
    r.original_records,
    r.eligible_records;