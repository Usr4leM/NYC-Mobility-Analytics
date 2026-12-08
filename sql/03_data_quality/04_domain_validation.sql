/*
=================================================================
 PROJECT: NYC-Mobility-Analytics
 PHASE:   03 - DATA QUALITY
 SCRIPT:  04_domain_validation.sql
 ENGINE:  DuckDB

 DESCRIPTION:
 Inspects categorical values and validates dataset-specific domains
 across the four NYC TLC mobility datasets.

 Validation rules:
 - Enumerated code fields are checked against documented code domains.
 - Base identifiers are checked against the structural pattern B[0-9]{5}.
 - Flag fields are checked against the Y/N domain.
 - NULL values are counted separately and are not classified as
   out-of-domain values.
 - VALID means all non-NULL values belong to the expected domain;
   it does not imply that the column contains no NULL values.
 - FHV affiliated-base anomalies are further classified for review.

 Execution strategy:
 - Each dataset is scanned once into a temporary frequency table
   (column_name, column_value, record_count).
 - Downstream inspections, domain validations, and pattern diagnostics
   run against the pre-aggregated temporary tables in memory.

 IMPORTANT:
 The base identifier pattern is a structural validation rule used
 in this project. It is not presented as an official TLC rule.

 EXECUTION:
 ./run.sh sql/03_data_quality/04_domain_validation.sql
=================================================================
*/

-- =========================================================
-- 1. YELLOW TAXI: DOMAIN VALUE INSPECTION & VALIDATION
-- =========================================================

-- 1.1 Materialize categorical frequency table (single scan)
CREATE OR REPLACE TEMP TABLE tmp_yellow_counts AS
WITH prepared_data AS (
    SELECT
        CAST(VendorID AS VARCHAR) AS VendorID,
        CAST(RatecodeID AS VARCHAR) AS RatecodeID,
        CAST(payment_type AS VARCHAR) AS payment_type,
        CAST(store_and_fwd_flag AS VARCHAR) AS store_and_fwd_flag
    FROM main.yellow_taxi_raw
),
unpivoted_data AS (
    SELECT
        column_name,
        column_value
    FROM prepared_data
    UNPIVOT INCLUDE NULLS (
        column_value FOR column_name IN (
            VendorID,
            RatecodeID,
            payment_type,
            store_and_fwd_flag
        )
    )
)
SELECT
    column_name,
    column_value,
    COUNT(*) AS record_count
FROM unpivoted_data
GROUP BY
    column_name,
    column_value;

-- 1.2 Domain value inspection
SELECT
    column_name,
    column_value,
    record_count
FROM tmp_yellow_counts
ORDER BY
    column_name,
    record_count DESC;

-- 1.3 Domain validation
WITH domain_evaluation AS (
    SELECT
        column_name,
        column_value,
        record_count,
        CASE
            WHEN column_value IS NULL THEN NULL
            WHEN column_name = 'VendorID'
                 AND column_value IN ('1', '2', '6', '7')
                THEN TRUE
            WHEN column_name = 'RatecodeID'
                 AND column_value IN ('1', '2', '3', '4', '5', '6', '99')
                THEN TRUE
            WHEN column_name = 'payment_type'
                 AND column_value IN ('0', '1', '2', '3', '4', '5', '6')
                THEN TRUE
            WHEN column_name = 'store_and_fwd_flag'
                 AND column_value IN ('Y', 'N')
                THEN TRUE
            ELSE FALSE
        END AS is_valid
    FROM tmp_yellow_counts
)
SELECT
    column_name,
    CAST(SUM(record_count) AS BIGINT) AS total_records,
    CAST(COALESCE(SUM(record_count) FILTER (WHERE is_valid = TRUE), 0) AS BIGINT) AS valid_records,
    CAST(COALESCE(SUM(record_count) FILTER (WHERE is_valid = FALSE), 0) AS BIGINT) AS invalid_records,
    CAST(COALESCE(SUM(record_count) FILTER (WHERE column_value IS NULL), 0) AS BIGINT) AS null_records,
    ROUND(
        100.0 * COALESCE(SUM(record_count) FILTER (WHERE is_valid = FALSE), 0)
        / NULLIF(SUM(record_count) FILTER (WHERE column_value IS NOT NULL), 0),
        2
    ) AS invalid_percentage,
    CASE
        WHEN COALESCE(SUM(record_count) FILTER (WHERE is_valid = FALSE), 0) = 0 THEN 'VALID'
        ELSE 'INVALID'
    END AS domain_validation_status
FROM domain_evaluation
GROUP BY column_name
ORDER BY column_name;

-- 1.4 Cleanup temporary table
DROP TABLE IF EXISTS tmp_yellow_counts;

-- =========================================================
-- 2. GREEN TAXI: DOMAIN VALUE INSPECTION & VALIDATION
-- =========================================================

-- 2.1 Materialize categorical frequency table (single scan)
CREATE OR REPLACE TEMP TABLE tmp_green_counts AS
WITH prepared_data AS (
    SELECT
        CAST(VendorID AS VARCHAR) AS VendorID,
        CAST(RatecodeID AS VARCHAR) AS RatecodeID,
        CAST(payment_type AS VARCHAR) AS payment_type,
        CAST(trip_type AS VARCHAR) AS trip_type,
        CAST(store_and_fwd_flag AS VARCHAR) AS store_and_fwd_flag
    FROM main.green_taxi_raw
),
unpivoted_data AS (
    SELECT
        column_name,
        column_value
    FROM prepared_data
    UNPIVOT INCLUDE NULLS (
        column_value FOR column_name IN (
            VendorID,
            RatecodeID,
            payment_type,
            trip_type,
            store_and_fwd_flag
        )
    )
)
SELECT
    column_name,
    column_value,
    COUNT(*) AS record_count
FROM unpivoted_data
GROUP BY
    column_name,
    column_value;

-- 2.2 Domain value inspection
SELECT
    column_name,
    column_value,
    record_count
FROM tmp_green_counts
ORDER BY
    column_name,
    record_count DESC;

-- 2.3 Domain validation
WITH domain_evaluation AS (
    SELECT
        column_name,
        column_value,
        record_count,
        CASE
            WHEN column_value IS NULL THEN NULL
            WHEN column_name = 'VendorID'
                 AND column_value IN ('1', '2', '6')
                THEN TRUE
            WHEN column_name = 'RatecodeID'
                 AND column_value IN ('1', '2', '3', '4', '5', '6', '99')
                THEN TRUE
            WHEN column_name = 'payment_type'
                 AND column_value IN ('0', '1', '2', '3', '4', '5', '6')
                THEN TRUE
            WHEN column_name = 'trip_type'
                 AND column_value IN ('1', '2')
                THEN TRUE
            WHEN column_name = 'store_and_fwd_flag'
                 AND column_value IN ('Y', 'N')
                THEN TRUE
            ELSE FALSE
        END AS is_valid
    FROM tmp_green_counts
)
SELECT
    column_name,
    CAST(SUM(record_count) AS BIGINT) AS total_records,
    CAST(COALESCE(SUM(record_count) FILTER (WHERE is_valid = TRUE), 0) AS BIGINT) AS valid_records,
    CAST(COALESCE(SUM(record_count) FILTER (WHERE is_valid = FALSE), 0) AS BIGINT) AS invalid_records,
    CAST(COALESCE(SUM(record_count) FILTER (WHERE column_value IS NULL), 0) AS BIGINT) AS null_records,
    ROUND(
        100.0 * COALESCE(SUM(record_count) FILTER (WHERE is_valid = FALSE), 0)
        / NULLIF(SUM(record_count) FILTER (WHERE column_value IS NOT NULL), 0),
        2
    ) AS invalid_percentage,
    CASE
        WHEN COALESCE(SUM(record_count) FILTER (WHERE is_valid = FALSE), 0) = 0 THEN 'VALID'
        ELSE 'INVALID'
    END AS domain_validation_status
FROM domain_evaluation
GROUP BY column_name
ORDER BY column_name;

-- 2.4 Cleanup temporary table
DROP TABLE IF EXISTS tmp_green_counts;

-- =========================================================
-- 3. FOR-HIRE VEHICLE (FHV): DOMAIN VALUE INSPECTION & VALIDATION
-- =========================================================

-- 3.1 Materialize categorical frequency table (single scan)
CREATE OR REPLACE TEMP TABLE tmp_fhv_counts AS
WITH prepared_data AS (
    SELECT
        CAST(dispatching_base_num AS VARCHAR) AS dispatching_base_num,
        CAST(Affiliated_base_number AS VARCHAR) AS Affiliated_base_number,
        CAST(SR_Flag AS VARCHAR) AS SR_Flag
    FROM main.for_hire_vehicle_raw
),
unpivoted_data AS (
    SELECT
        column_name,
        column_value
    FROM prepared_data
    UNPIVOT INCLUDE NULLS (
        column_value FOR column_name IN (
            dispatching_base_num,
            Affiliated_base_number,
            SR_Flag
        )
    )
)
SELECT
    column_name,
    column_value,
    COUNT(*) AS record_count
FROM unpivoted_data
GROUP BY
    column_name,
    column_value;

-- 3.2 Domain value inspection
SELECT
    column_name,
    column_value,
    record_count
FROM tmp_fhv_counts
ORDER BY
    column_name,
    record_count DESC;

-- 3.3 Domain validation
WITH domain_evaluation AS (
    SELECT
        column_name,
        column_value,
        record_count,
        CASE
            WHEN column_value IS NULL THEN NULL
            WHEN column_name = 'dispatching_base_num'
                 AND REGEXP_FULL_MATCH(column_value, '^B[0-9]{5}$')
                THEN TRUE
            WHEN column_name = 'Affiliated_base_number'
                 AND REGEXP_FULL_MATCH(column_value, '^B[0-9]{5}$')
                THEN TRUE
            WHEN column_name = 'SR_Flag'
                 AND column_value IN ('1')
                THEN TRUE
            ELSE FALSE
        END AS is_valid
    FROM tmp_fhv_counts
)
SELECT
    column_name,
    CAST(SUM(record_count) AS BIGINT) AS total_records,
    CAST(COALESCE(SUM(record_count) FILTER (WHERE is_valid = TRUE), 0) AS BIGINT) AS valid_records,
    CAST(COALESCE(SUM(record_count) FILTER (WHERE is_valid = FALSE), 0) AS BIGINT) AS invalid_records,
    CAST(COALESCE(SUM(record_count) FILTER (WHERE column_value IS NULL), 0) AS BIGINT) AS null_records,
    ROUND(
        100.0 * COALESCE(SUM(record_count) FILTER (WHERE is_valid = FALSE), 0)
        / NULLIF(SUM(record_count) FILTER (WHERE column_value IS NOT NULL), 0),
        2
    ) AS invalid_percentage,
    CASE
        WHEN COALESCE(SUM(record_count) FILTER (WHERE is_valid = FALSE), 0) = 0 THEN 'VALID'
        ELSE 'INVALID'
    END AS domain_validation_status
FROM domain_evaluation
GROUP BY column_name
ORDER BY column_name;

-- 3.4 Affiliated base anomaly diagnostics
SELECT
    CASE
        WHEN TRIM(column_value) = '' THEN 'Blank / Whitespace'
        WHEN column_value <> TRIM(column_value) THEN 'Leading / Trailing Whitespace'
        WHEN column_value <> UPPER(column_value) THEN 'Lowercase Characters'
        ELSE 'Other Non-Standard Pattern'
    END AS anomaly_type,
    COUNT(DISTINCT column_value) AS distinct_values,
    CAST(SUM(record_count) AS BIGINT) AS total_records
FROM tmp_fhv_counts
WHERE column_name = 'Affiliated_base_number'
  AND column_value IS NOT NULL
  AND NOT REGEXP_FULL_MATCH(column_value, '^B[0-9]{5}$')
GROUP BY anomaly_type
ORDER BY total_records DESC;

-- 3.5 Cleanup temporary table
DROP TABLE IF EXISTS tmp_fhv_counts;

-- =========================================================
-- 4. HIGH-VOLUME FOR-HIRE VEHICLE (HVFHV): DOMAIN VALUE INSPECTION & VALIDATION
-- =========================================================

-- 4.1 Materialize categorical frequency table (single scan)
CREATE OR REPLACE TEMP TABLE tmp_fhvhv_counts AS
WITH prepared_data AS (
    SELECT
        CAST(hvfhs_license_num AS VARCHAR) AS hvfhs_license_num,
        CAST(dispatching_base_num AS VARCHAR) AS dispatching_base_num,
        CAST(originating_base_num AS VARCHAR) AS originating_base_num,
        CAST(shared_request_flag AS VARCHAR) AS shared_request_flag,
        CAST(shared_match_flag AS VARCHAR) AS shared_match_flag,
        CAST(access_a_ride_flag AS VARCHAR) AS access_a_ride_flag,
        CAST(wav_request_flag AS VARCHAR) AS wav_request_flag,
        CAST(wav_match_flag AS VARCHAR) AS wav_match_flag
    FROM main.high_volume_for_hire_vehicle_raw
),
unpivoted_data AS (
    SELECT
        column_name,
        column_value
    FROM prepared_data
    UNPIVOT INCLUDE NULLS (
        column_value FOR column_name IN (
            hvfhs_license_num,
            dispatching_base_num,
            originating_base_num,
            shared_request_flag,
            shared_match_flag,
            access_a_ride_flag,
            wav_request_flag,
            wav_match_flag
        )
    )
)
SELECT
    column_name,
    column_value,
    COUNT(*) AS record_count
FROM unpivoted_data
GROUP BY
    column_name,
    column_value;

-- 4.2 Domain value inspection
SELECT
    column_name,
    column_value,
    record_count
FROM tmp_fhvhv_counts
ORDER BY
    column_name,
    record_count DESC;

-- 4.3 Domain validation
WITH domain_evaluation AS (
    SELECT
        column_name,
        column_value,
        record_count,
        CASE
            WHEN column_value IS NULL THEN NULL
            WHEN column_name = 'hvfhs_license_num'
                 AND column_value IN ('HV0002', 'HV0003', 'HV0004', 'HV0005')
                THEN TRUE
            WHEN column_name = 'dispatching_base_num'
                 AND REGEXP_FULL_MATCH(column_value, '^B[0-9]{5}$')
                THEN TRUE
            WHEN column_name = 'originating_base_num'
                 AND REGEXP_FULL_MATCH(column_value, '^B[0-9]{5}$')
                THEN TRUE
            WHEN column_name IN (
                'shared_request_flag',
                'shared_match_flag',
                'access_a_ride_flag',
                'wav_request_flag',
                'wav_match_flag'
            )
                 AND column_value IN ('Y', 'N')
                THEN TRUE
            ELSE FALSE
        END AS is_valid
    FROM tmp_fhvhv_counts
)
SELECT
    column_name,
    CAST(SUM(record_count) AS BIGINT) AS total_records,
    CAST(COALESCE(SUM(record_count) FILTER (WHERE is_valid = TRUE), 0) AS BIGINT) AS valid_records,
    CAST(COALESCE(SUM(record_count) FILTER (WHERE is_valid = FALSE), 0) AS BIGINT) AS invalid_records,
    CAST(COALESCE(SUM(record_count) FILTER (WHERE column_value IS NULL), 0) AS BIGINT) AS null_records,
    ROUND(
        100.0 * COALESCE(SUM(record_count) FILTER (WHERE is_valid = FALSE), 0)
        / NULLIF(SUM(record_count) FILTER (WHERE column_value IS NOT NULL), 0),
        2
    ) AS invalid_percentage,
    CASE
        WHEN COALESCE(SUM(record_count) FILTER (WHERE is_valid = FALSE), 0) = 0 THEN 'VALID'
        ELSE 'INVALID'
    END AS domain_validation_status
FROM domain_evaluation
GROUP BY column_name
ORDER BY column_name;

-- 4.4 Cleanup temporary table
DROP TABLE IF EXISTS tmp_fhvhv_counts;