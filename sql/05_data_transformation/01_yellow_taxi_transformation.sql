/*
=================================================================
 PROJECT: NYC-Mobility-Analytics
 PHASE:   05 - DATA TRANSFORMATION
 SCRIPT:  01_yellow_taxi_transformation.sql
 ENGINE:  DuckDB

 DESCRIPTION:
 Transforms the cleaned Yellow Taxi dataset by deriving
 temporal, trip duration, and speed-related analytical variables.

 TRANSFORMATIONS:
 - Extracts temporal attributes from pickup timestamps.
 - Calculates trip duration in minutes.
 - Calculates average trip speed in miles per hour.

 PRESERVATION RULES:
 - Preserves all original attributes.
 - Preserves all records from the cleaned dataset.
 - Retains NULL values.
 - Does not modify original source data.
 - Does not perform additional record filtering.

 INPUT:
 yellow_taxi_clean

 OUTPUT:
 TEMP TABLE yellow_taxi_transformed

 NOTES:
 - Derived variables are created for subsequent exploratory
   data analysis.
 - Original attributes remain available for comparison.
 - Consolidated audit query verifies record preservation,
   variable availability, and selected temporal conditions.
 - The transformed dataset is stored temporarily within
   the same DuckDB connection.

 EXECUTION:
 ./run.sh sql/05_data_transformation/01_yellow_taxi_transformation.sql
=================================================================
*/

-- =========================================================
-- 1. YELLOW TAXI: DATA TRANSFORMATION
-- =========================================================

-- 1.1 Materialize transformed dataset with derived features in memory
CREATE OR REPLACE TEMP TABLE yellow_taxi_transformed AS
WITH base_data AS (
    SELECT
        *,

        -- Extract pickup date and calendar components
        CAST(tpep_pickup_datetime AS DATE) AS pickup_date,
        YEAR(tpep_pickup_datetime) AS pickup_year,
        MONTH(tpep_pickup_datetime) AS pickup_month,
        DAY(tpep_pickup_datetime) AS pickup_day,
        HOUR(tpep_pickup_datetime) AS pickup_hour,

        -- ISO weekday: Monday = 1, Sunday = 7
        EXTRACT(ISODOW FROM tpep_pickup_datetime) AS pickup_day_of_week,
        DAYNAME(tpep_pickup_datetime) AS pickup_day_name,

        -- Calculate trip duration in minutes
        DATE_DIFF(
            'microsecond',
            tpep_pickup_datetime,
            tpep_dropoff_datetime
        ) / 60000000.0 AS trip_duration_minutes
    FROM yellow_taxi_clean
)
SELECT
    *,

    -- Calculate average trip speed in miles per hour
    CASE
        WHEN trip_duration_minutes > 0
         AND trip_distance >= 0
            THEN trip_distance / (trip_duration_minutes / 60.0)
        ELSE NULL
    END AS average_speed_mph
FROM base_data;

-- =========================================================
-- 2. CONSOLIDATED AUDIT: SUMMARY, BREAKDOWN & VALIDATION
-- =========================================================

-- 2.1 Verify record preservation and derived feature completeness
WITH clean_count AS (
    SELECT COUNT(*) AS cleaned_records
    FROM yellow_taxi_clean
)
SELECT
    'Yellow Taxi' AS dataset,

    -- Record preservation check
    c.cleaned_records,
    COUNT(*) AS transformed_records,
    COUNT(*) - c.cleaned_records AS record_count_difference,

    -- Temporal variable availability
    COUNT(pickup_date) AS records_with_pickup_date,
    COUNT(*) FILTER (WHERE pickup_date IS NULL) AS records_without_pickup_date,

    -- Trip duration availability & edge cases
    COUNT(trip_duration_minutes) AS records_with_trip_duration,
    COUNT(*) FILTER (WHERE trip_duration_minutes IS NULL) AS records_without_trip_duration,
    COUNT(*) FILTER (WHERE trip_duration_minutes <= 0) AS non_positive_duration_records,

    -- Average speed availability
    COUNT(average_speed_mph) AS records_with_average_speed,
    COUNT(*) FILTER (WHERE average_speed_mph IS NULL) AS records_without_average_speed
FROM yellow_taxi_transformed
CROSS JOIN clean_count AS c
GROUP BY c.cleaned_records;