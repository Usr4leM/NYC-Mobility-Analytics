/*
=================================================================
 PROJECT: NYC-Mobility-Analytics
 PHASE:   05 - DATA TRANSFORMATION
 SCRIPT:  03_fhv_transformation.sql
 ENGINE:  DuckDB

 DESCRIPTION:
 Transforms the cleaned For-Hire Vehicle dataset by deriving
 temporal attributes and trip duration variables.

 TRANSFORMATIONS:
 - Extracts temporal attributes from pickup timestamps.
 - Calculates trip duration in minutes using pickup and
   dropoff timestamps.

 PRESERVATION RULES:
 - Preserves all original attributes.
 - Preserves all records from the cleaned dataset.
 - Retains NULL values.
 - Does not modify original source data.
 - Does not perform additional record filtering.

 INPUT:
 for_hire_vehicle_clean

 OUTPUT:
 TEMP TABLE for_hire_vehicle_transformed

 NOTES:
 - Derived variables are created for subsequent exploratory
   data analysis.
 - Original attributes remain available for comparison.
 - Average trip speed is not calculated because the FHV
   dataset does not provide a trip distance attribute.
 - Consolidated audit query verifies record preservation,
   variable availability, and selected temporal conditions.
 - The transformed dataset is stored temporarily within
   the same DuckDB connection.

 EXECUTION:
 ./run.sh sql/05_data_transformation/03_fhv_transformation.sql
=================================================================
*/

-- =========================================================
-- 1. FOR-HIRE VEHICLE (FHV): DATA TRANSFORMATION
-- =========================================================

-- 1.1 Materialize transformed dataset with derived features in memory
CREATE OR REPLACE TEMP TABLE for_hire_vehicle_transformed AS
SELECT
    *,

    -- Extract pickup date and calendar components
    CAST(pickup_datetime AS DATE) AS pickup_date,
    YEAR(pickup_datetime) AS pickup_year,
    MONTH(pickup_datetime) AS pickup_month,
    DAY(pickup_datetime) AS pickup_day,
    HOUR(pickup_datetime) AS pickup_hour,

    -- ISO weekday: Monday = 1, Sunday = 7
    EXTRACT(ISODOW FROM pickup_datetime) AS pickup_day_of_week,
    DAYNAME(pickup_datetime) AS pickup_day_name,

    -- Calculate trip duration in minutes
    DATE_DIFF(
        'microsecond',
        pickup_datetime,
        dropOff_datetime
    ) / 60000000.0 AS trip_duration_minutes
FROM for_hire_vehicle_clean;

-- =========================================================
-- 2. CONSOLIDATED AUDIT: SUMMARY, BREAKDOWN & VALIDATION
-- =========================================================

-- 2.1 Verify record preservation and derived feature completeness
WITH clean_count AS (
    SELECT COUNT(*) AS cleaned_records
    FROM for_hire_vehicle_clean
)
SELECT
    'For-Hire Vehicle' AS dataset,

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
    COUNT(*) FILTER (WHERE trip_duration_minutes <= 0) AS non_positive_duration_records
FROM for_hire_vehicle_transformed
CROSS JOIN clean_count AS c
GROUP BY c.cleaned_records;