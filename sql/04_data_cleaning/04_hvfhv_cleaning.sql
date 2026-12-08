/*
=================================================================
 PROJECT: NYC-Mobility-Analytics
 PHASE:   04 - DATA CLEANING
 SCRIPT:  04_hvfhv_cleaning.sql
 ENGINE:  DuckDB

 DESCRIPTION:
 Cleans the High-Volume For-Hire Vehicle dataset by applying
 conservative record-level filtering rules.

 CLEANING RULES:
 - Removes records outside the target pickup year (2026).

 PRESERVATION RULES:
 - Retains NULL values.
 - Retains temporal inconsistencies for further investigation.
 - Retains discrepancies between trip_time and calculated
   trip duration.
 - Retains zero-mile trips with positive duration.
 - Retains unusual trip distances and speeds.
 - Retains negative monetary values.
 - Does not perform arbitrary value imputation.

 OUTPUT:
 TEMP TABLE high_volume_for_hire_vehicle_clean

 NOTES:
 - Original source data remains unchanged.
 - Cleaning decisions are based on findings from Phase 03
   (which confirmed zero exact duplicate records in HVFHV,
   avoiding a costly full-table DISTINCT operation).
 - Temporal anomalies are retained unless their exclusion
   is justified by the defined cleaning rules.
 - Consolidated audit query verifies row counts,
   retention rates, and temporal boundary compliance.
 - The cleaned dataset is stored temporarily for downstream
   analysis within the same DuckDB connection.

 EXECUTION:
 ./run.sh sql/04_data_cleaning/04_hvfhv_cleaning.sql
=================================================================
*/

-- =========================================================
-- 1. HIGH-VOLUME FOR-HIRE VEHICLE (HVFHV): DATA CLEANING
-- =========================================================

-- 1.1 Materialize cleaned dataset in memory (temp table)
CREATE OR REPLACE TEMP TABLE high_volume_for_hire_vehicle_clean AS
SELECT *
FROM main.high_volume_for_hire_vehicle_raw
WHERE
    -- Keep records within the target pickup year
    -- Explicit timestamp boundaries enable Parquet row-group pruning
    -- and avoid applying YEAR() to every record during filtering
    pickup_datetime IS NULL
    OR (
        pickup_datetime >= TIMESTAMP '2026-01-01 00:00:00'
        AND pickup_datetime < TIMESTAMP '2027-01-01 00:00:00'
    );

-- =========================================================
-- 2. CONSOLIDATED AUDIT: SUMMARY & VALIDATION
-- =========================================================

-- 2.1 Verify row counts, retention rates, and boundary compliance
WITH raw_count AS (
    SELECT COUNT(*) AS original_records
    FROM main.high_volume_for_hire_vehicle_raw
)
SELECT
    'High-Volume For-Hire Vehicle' AS dataset,

    -- Summary metrics
    r.original_records,
    COUNT(*) AS cleaned_records,
    r.original_records - COUNT(*) AS removed_records,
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

    -- Validation check: verify no records outside target year remain
    COUNT(*) FILTER (
        WHERE pickup_datetime IS NOT NULL
          AND (
              pickup_datetime < TIMESTAMP '2026-01-01 00:00:00'
              OR pickup_datetime >= TIMESTAMP '2027-01-01 00:00:00'
          )
    ) AS outside_target_year_records
FROM high_volume_for_hire_vehicle_clean
CROSS JOIN raw_count AS r
GROUP BY r.original_records;