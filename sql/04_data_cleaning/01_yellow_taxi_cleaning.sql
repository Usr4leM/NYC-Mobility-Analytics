/*
=================================================================
 PROJECT: NYC-Mobility-Analytics
 PHASE:   04 - DATA CLEANING
 SCRIPT:  01_yellow_taxi_cleaning.sql
 ENGINE:  DuckDB

 DESCRIPTION:
 Cleans the Yellow Taxi dataset by applying conservative
 record-level filtering rules and removing exact duplicates.

 CLEANING RULES:
 - Removes exact duplicate records.
 - Removes records with negative trip duration.
 - Removes records outside the target pickup year (2026).

 PRESERVATION RULES:
 - Retains NULL values.
 - Retains zero-duration trips.
 - Retains unusual trip distances and speeds.
 - Retains zero-distance trips.
 - Retains negative monetary values.
 - Does not perform arbitrary value imputation.

 OUTPUT:
 TEMP TABLE yellow_taxi_clean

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
 ./run.sh sql/04_data_cleaning/01_yellow_taxi_cleaning.sql
=================================================================
*/

-- =========================================================
-- 1. YELLOW TAXI: DATA CLEANING
-- =========================================================

-- 1.1 Materialize cleaned dataset in memory (temp table)
CREATE OR REPLACE TEMP TABLE yellow_taxi_clean AS
SELECT DISTINCT *
FROM main.yellow_taxi_raw
WHERE
    -- Remove records with negative trip duration
    (
        tpep_pickup_datetime IS NULL
        OR tpep_dropoff_datetime IS NULL
        OR tpep_dropoff_datetime >= tpep_pickup_datetime
    )
    -- Keep records within the target pickup year
    AND (
        tpep_pickup_datetime IS NULL
        OR YEAR(tpep_pickup_datetime) = 2026
    );

-- =========================================================
-- 2. CONSOLIDATED AUDIT: SUMMARY, BREAKDOWN & VALIDATION
-- =========================================================

-- 2.1 Verify row counts, deduplication impact, and rule compliance
WITH raw_metrics AS (
    SELECT
        COUNT(*) AS original_records,

        -- Count records passing temporal rules before deduplication
        COUNT(*) FILTER (
            WHERE (
                tpep_pickup_datetime IS NULL
                OR tpep_dropoff_datetime IS NULL
                OR tpep_dropoff_datetime >= tpep_pickup_datetime
            )
              AND (
                tpep_pickup_datetime IS NULL
                OR YEAR(tpep_pickup_datetime) = 2026
            )
        ) AS eligible_records
    FROM main.yellow_taxi_raw
)
SELECT
    'Yellow Taxi' AS dataset,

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

    -- Validation checks
    COUNT(*) FILTER (
        WHERE tpep_dropoff_datetime < tpep_pickup_datetime
    ) AS negative_duration_records,
    COUNT(*) FILTER (
        WHERE tpep_pickup_datetime IS NOT NULL
          AND YEAR(tpep_pickup_datetime) <> 2026
    ) AS outside_target_year_records
FROM yellow_taxi_clean
CROSS JOIN raw_metrics AS r
GROUP BY
    r.original_records,
    r.eligible_records;