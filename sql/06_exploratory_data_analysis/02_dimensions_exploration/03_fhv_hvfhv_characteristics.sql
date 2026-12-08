/*
=================================================================
 PROJECT: NYC-Mobility-Analytics
 PHASE:   06 - EXPLORATORY DATA ANALYSIS
 SECTION: 02 - DIMENSIONS EXPLORATION
 SCRIPT:  03_fhv_hvfhv_characteristics.sql
 ENGINE:  DuckDB

 DESCRIPTION:
 Analyzes categorical operational characteristics of FHV and
 HVFHV datasets, including dispatching bases, affiliated and
 originating bases, provider licenses, and service flags.

 ANALYSIS:
 - FHV dispatching and affiliated bases.
 - HVFHV provider licenses and operational bases.
 - HVFHV shared ride and accessibility flags.
 - Record counts and percentage distribution per dimension.

 INPUT:
 - for_hire_vehicle_transformed
 - high_volume_for_hire_vehicle_transformed

 NOTES:
 - Uses the transformed datasets as the analytical starting point.
 - High-cardinality base attributes (< 1% share) are grouped into
   'OTHER (<1%)' for readability; low-cardinality licenses and
   service flags retain all explicit values.
 - NULL values remain separate and are never included in OTHER.
 - Percentages are calculated independently per dataset and
   dimension.
 - All dimension values are converted to VARCHAR.
 - Does not modify source or intermediate datasets.

 EXECUTION:
 ./run.sh sql/06_exploratory_data_analysis/02_dimensions_exploration/03_fhv_hvfhv_characteristics.sql
=================================================================
*/

-- =========================================================
-- 1. FHV AND HVFHV CHARACTERISTICS
-- =========================================================

-- 1.1 Single-pass distribution across bases, provider licenses, and service flags
WITH dimension_counts AS (
    -- For-Hire Vehicle
    SELECT
        1 AS sort_order,
        'For-Hire Vehicle' AS dataset,
        CASE
            WHEN GROUPING(dispatching_base_num) = 0 THEN 'dispatching_base_num'
            WHEN GROUPING(Affiliated_base_number) = 0 THEN 'Affiliated_base_number'
        END AS dimension,
        COALESCE(
            CAST(dispatching_base_num AS VARCHAR),
            CAST(Affiliated_base_number AS VARCHAR)
        ) AS dimension_value,
        COUNT(*) AS total_records
    FROM for_hire_vehicle_transformed
    GROUP BY GROUPING SETS (
        (dispatching_base_num),
        (Affiliated_base_number)
    )

    UNION ALL

    -- High-Volume For-Hire Vehicle
    SELECT
        2 AS sort_order,
        'High-Volume For-Hire Vehicle' AS dataset,
        CASE
            WHEN GROUPING(hvfhs_license_num) = 0 THEN 'hvfhs_license_num'
            WHEN GROUPING(dispatching_base_num) = 0 THEN 'dispatching_base_num'
            WHEN GROUPING(originating_base_num) = 0 THEN 'originating_base_num'
            WHEN GROUPING(shared_request_flag) = 0 THEN 'shared_request_flag'
            WHEN GROUPING(shared_match_flag) = 0 THEN 'shared_match_flag'
            WHEN GROUPING(access_a_ride_flag) = 0 THEN 'access_a_ride_flag'
            WHEN GROUPING(wav_request_flag) = 0 THEN 'wav_request_flag'
            WHEN GROUPING(wav_match_flag) = 0 THEN 'wav_match_flag'
        END AS dimension,
        COALESCE(
            CAST(hvfhs_license_num AS VARCHAR),
            CAST(dispatching_base_num AS VARCHAR),
            CAST(originating_base_num AS VARCHAR),
            CAST(shared_request_flag AS VARCHAR),
            CAST(shared_match_flag AS VARCHAR),
            CAST(access_a_ride_flag AS VARCHAR),
            CAST(wav_request_flag AS VARCHAR),
            CAST(wav_match_flag AS VARCHAR)
        ) AS dimension_value,
        COUNT(*) AS total_records
    FROM high_volume_for_hire_vehicle_transformed
    GROUP BY GROUPING SETS (
        (hvfhs_license_num),
        (dispatching_base_num),
        (originating_base_num),
        (shared_request_flag),
        (shared_match_flag),
        (access_a_ride_flag),
        (wav_request_flag),
        (wav_match_flag)
    )
),
dimension_shares AS (
    -- Group low-frequency categories (< 1%) into 'OTHER (<1%)' only for high-cardinality base columns
    SELECT
        sort_order,
        dataset,
        dimension,
        CASE
            WHEN dimension_value IS NULL THEN NULL
            WHEN dimension IN ('dispatching_base_num', 'Affiliated_base_number', 'originating_base_num')
                 AND (100.0 * total_records / SUM(total_records) OVER (PARTITION BY dataset, dimension)) < 1.0
                THEN 'OTHER (<1%)'
            ELSE dimension_value
        END AS grouped_value,
        total_records
    FROM dimension_counts
),
grouped_summary AS (
    -- Consolidate 'OTHER (<1%)' buckets and compute final percentage shares
    SELECT
        sort_order,
        dataset,
        dimension,
        grouped_value AS dimension_value,
        SUM(total_records) AS total_records,
        ROUND(
            100.0 * SUM(total_records) / SUM(SUM(total_records)) OVER (PARTITION BY dataset, dimension),
            4
        ) AS percentage
    FROM dimension_shares
    GROUP BY
        sort_order,
        dataset,
        dimension,
        grouped_value
)
SELECT
    dataset,
    dimension,
    dimension_value,
    total_records,
    percentage
FROM grouped_summary
ORDER BY
    sort_order,
    dimension,
    CASE
        WHEN dimension_value = 'OTHER (<1%)' THEN 1
        ELSE 0
    END,
    total_records DESC NULLS LAST;