/*
=================================================================
 PROJECT: NYC-Mobility-Analytics
 PHASE:   03 - DATA QUALITY
 SCRIPT:  01_null_validation.sql
 ENGINE:  DuckDB

 DESCRIPTION:
 Validates NULL values in required attributes across all four
 NYC TLC mobility datasets.

 - Applies dataset-specific validation rules to essential attributes.
 - Uses UNPIVOT INCLUDE NULLS to evaluate multiple columns
   through a consistent aggregation approach.
 - Calculates total records, NULL counts, and NULL percentages.
 - Assigns a validation status based on the presence of NULL values.

 The validation focuses exclusively on attribute completeness.
 NULL values in optional or conditional attributes are not
 classified as invalid by this script.

 EXECUTION:
 ./run.sh sql/03_data_quality/01_null_validation.sql
=================================================================
*/

-- =========================================================
-- 1. REQUIRED ATTRIBUTE VALIDATION
-- =========================================================

-- 1.1 Completeness audit across essential columns per dataset
WITH null_metrics AS (
    -- Cast selected attributes to VARCHAR to align data types for UNPIVOT

    -- Yellow Taxi
    SELECT
        'Yellow Taxi' AS dataset,
        column_name,
        COUNT(*) AS total_records,
        COUNT(*) - COUNT(column_value) AS null_count
    FROM (
        SELECT
            CAST(VendorID AS VARCHAR) AS VendorID,
            CAST(tpep_pickup_datetime AS VARCHAR) AS tpep_pickup_datetime,
            CAST(tpep_dropoff_datetime AS VARCHAR) AS tpep_dropoff_datetime
        FROM main.yellow_taxi_raw
    )
    UNPIVOT INCLUDE NULLS (
        column_value FOR column_name IN (COLUMNS(*))
    )
    GROUP BY column_name

    UNION ALL

    -- Green Taxi
    SELECT
        'Green Taxi' AS dataset,
        column_name,
        COUNT(*) AS total_records,
        COUNT(*) - COUNT(column_value) AS null_count
    FROM (
        SELECT
            CAST(VendorID AS VARCHAR) AS VendorID,
            CAST(lpep_pickup_datetime AS VARCHAR) AS lpep_pickup_datetime,
            CAST(lpep_dropoff_datetime AS VARCHAR) AS lpep_dropoff_datetime
        FROM main.green_taxi_raw
    )
    UNPIVOT INCLUDE NULLS (
        column_value FOR column_name IN (COLUMNS(*))
    )
    GROUP BY column_name

    UNION ALL

    -- For-Hire Vehicle (FHV)
    SELECT
        'For-Hire Vehicle' AS dataset,
        column_name,
        COUNT(*) AS total_records,
        COUNT(*) - COUNT(column_value) AS null_count
    FROM (
        SELECT
            CAST(dispatching_base_num AS VARCHAR) AS dispatching_base_num,
            CAST(pickup_datetime AS VARCHAR) AS pickup_datetime,
            CAST(dropOff_datetime AS VARCHAR) AS dropOff_datetime
        FROM main.for_hire_vehicle_raw
    )
    UNPIVOT INCLUDE NULLS (
        column_value FOR column_name IN (COLUMNS(*))
    )
    GROUP BY column_name

    UNION ALL

    -- High-Volume For-Hire Vehicle (HVFHV)
    SELECT
        'High-Volume For-Hire Vehicle' AS dataset,
        column_name,
        COUNT(*) AS total_records,
        COUNT(*) - COUNT(column_value) AS null_count
    FROM (
        SELECT
            CAST(hvfhs_license_num AS VARCHAR) AS hvfhs_license_num,
            CAST(dispatching_base_num AS VARCHAR) AS dispatching_base_num,
            CAST(request_datetime AS VARCHAR) AS request_datetime,
            CAST(pickup_datetime AS VARCHAR) AS pickup_datetime,
            CAST(dropoff_datetime AS VARCHAR) AS dropoff_datetime
        FROM main.high_volume_for_hire_vehicle_raw
    )
    UNPIVOT INCLUDE NULLS (
        column_value FOR column_name IN (COLUMNS(*))
    )
    GROUP BY column_name
)
SELECT
    dataset,
    column_name,
    total_records,
    null_count,
    ROUND((null_count * 100.0) / total_records, 4) AS null_percentage,
    CASE
        WHEN null_count = 0 THEN 'VALID'
        ELSE 'INVALID'
    END AS validation_status
FROM null_metrics
ORDER BY
    dataset,
    column_name;