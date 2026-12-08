/*
=================================================================
 PROJECT: NYC-Mobility-Analytics
 PHASE:   04 - DATA CLEANING
 SCRIPT:  03_fhv_cleaning.sql
 ENGINE:  DuckDB

 DESCRIPTION:
 Cleans the For-Hire Vehicle dataset by applying conservative
 record-level filtering rules and removing exact duplicates.

 CLEANING RULES:
 - Removes exact duplicate records.
 - Removes records outside the target pickup year (2026).
 - Removes records with negative trip duration.
 - Removes records with dropoff timestamps after year 2100.

 PRESERVATION RULES:
 - Retains NULL values.
 - Retains missing pickup and dropoff location IDs.
 - Retains trips exceeding 24 hours.
 - Does not perform arbitrary value imputation.

 OUTPUT:
 TEMP TABLE for_hire_vehicle_clean

 NOTES:
 - Original source data remains unchanged.
 - Cleaning decisions are based on findings from Phase 03.
 - Potential anomalies are retained unless their exclusion
   is justified by the defined cleaning rules.
 - Consolidated audit query verifies row counts,
   deduplication breakdown, and temporal boundary compliance.
 - The cleaned dataset is stored temporarily for downstream
   analysis within the same DuckDB connection.

 EXECUTION:
 ./run.sh sql/04_data_cleaning/03_fhv_cleaning.sql
=================================================================
*/

-- =========================================================
-- 1. FOR-HIRE VEHICLE (FHV): DATA CLEANING
-- =========================================================

-- 1.1 Materialize cleaned dataset in memory (temp table)
CREATE OR REPLACE TEMP TABLE for_hire_vehicle_clean AS
SELECT DISTINCT *
FROM main.for_hire_vehicle_raw
WHERE
    -- Keep records within the target pickup year
    (
        pickup_datetime IS NULL
        OR YEAR(pickup_datetime) = 2026
    )
    -- Remove records with negative trip duration
    AND (
        pickup_datetime IS NULL
        OR dropOff_datetime IS NULL
        OR dropOff_datetime >= pickup_datetime
    )
    -- Remove clearly anomalous dropoff timestamps
    AND (
        dropOff_datetime IS NULL
        OR YEAR(dropOff_datetime) <= 2100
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
                pickup_datetime IS NULL
                OR YEAR(pickup_datetime) = 2026
            )
              AND (
                pickup_datetime IS NULL
                OR dropOff_datetime IS NULL
                OR dropOff_datetime >= pickup_datetime
            )
              AND (
                dropOff_datetime IS NULL
                OR YEAR(dropOff_datetime) <= 2100
            )
        ) AS eligible_records
    FROM main.for_hire_vehicle_raw
)
SELECT
    'For-Hire Vehicle' AS dataset,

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
        WHERE pickup_datetime IS NOT NULL
          AND YEAR(pickup_datetime) <> 2026
    ) AS outside_target_year_records,
    COUNT(*) FILTER (
        WHERE pickup_datetime IS NOT NULL
          AND dropOff_datetime IS NOT NULL
          AND dropOff_datetime < pickup_datetime
    ) AS negative_duration_records,
    COUNT(*) FILTER (
        WHERE dropOff_datetime IS NOT NULL
          AND YEAR(dropOff_datetime) > 2100
    ) AS anomalous_dropoff_timestamps
FROM for_hire_vehicle_clean
CROSS JOIN raw_metrics AS r
GROUP BY
    r.original_records,
    r.eligible_records;