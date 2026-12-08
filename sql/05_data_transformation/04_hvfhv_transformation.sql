/*
=================================================================
 PROJECT: NYC-Mobility-Analytics
 PHASE:   05 - DATA TRANSFORMATION
 SCRIPT:  04_hvfhv_transformation.sql
 ENGINE:  DuckDB

 DESCRIPTION:
 Transforms the cleaned High-Volume For-Hire Vehicle dataset by
 deriving temporal, trip duration, request, waiting time, and
 speed-related analytical variables.

 TRANSFORMATIONS:
 - Extracts temporal attributes from pickup timestamps.
 - Calculates trip duration in minutes.
 - Calculates request-to-pickup time in minutes.
 - Calculates request-to-on-scene time in minutes.
 - Calculates on-scene-to-pickup time in minutes.
 - Calculates average trip speed in miles per hour.

 PRESERVATION RULES:
 - Preserves all original attributes.
 - Preserves all records from the cleaned dataset.
 - Retains NULL values.
 - Does not modify original source data.
 - Does not perform additional record filtering.

 INPUT:
 high_volume_for_hire_vehicle_clean

 OUTPUT:
 TEMP TABLE high_volume_for_hire_vehicle_transformed

 NOTES:
 - Derived variables are created for subsequent exploratory
   data analysis.
 - Original attributes remain available for comparison
   (e.g., trip_time vs. trip_duration_minutes).
 - Consolidated audit query verifies record preservation,
   variable availability, and selected temporal conditions.
 - The transformed dataset is stored temporarily within
   the same DuckDB connection.

 EXECUTION:
 ./run.sh sql/05_data_transformation/04_hvfhv_transformation.sql
=================================================================
*/

-- =========================================================
-- 1. HIGH-VOLUME FOR-HIRE VEHICLE (HVFHV): DATA TRANSFORMATION
-- =========================================================

-- 1.1 Materialize transformed dataset with derived features in memory
CREATE OR REPLACE TEMP TABLE high_volume_for_hire_vehicle_transformed AS
WITH base_data AS (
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
            dropoff_datetime
        ) / 60000000.0 AS trip_duration_minutes,

        -- Calculate request-to-pickup time in minutes
        DATE_DIFF(
            'microsecond',
            request_datetime,
            pickup_datetime
        ) / 60000000.0 AS request_to_pickup_minutes,

        -- Calculate request-to-on-scene time in minutes
        DATE_DIFF(
            'microsecond',
            request_datetime,
            on_scene_datetime
        ) / 60000000.0 AS request_to_on_scene_minutes,

        -- Calculate on-scene-to-pickup time in minutes
        DATE_DIFF(
            'microsecond',
            on_scene_datetime,
            pickup_datetime
        ) / 60000000.0 AS on_scene_to_pickup_minutes
    FROM high_volume_for_hire_vehicle_clean
)
SELECT
    *,

    -- Calculate average trip speed in miles per hour
    CASE
        WHEN trip_duration_minutes > 0
         AND trip_miles >= 0
            THEN trip_miles / (trip_duration_minutes / 60.0)
        ELSE NULL
    END AS average_speed_mph
FROM base_data;

-- =========================================================
-- 2. CONSOLIDATED AUDIT: SUMMARY, BREAKDOWN & VALIDATION
-- =========================================================

-- 2.1 Verify record preservation, feature completeness, and stage consistency
WITH clean_count AS (
    SELECT COUNT(*) AS cleaned_records
    FROM high_volume_for_hire_vehicle_clean
)
SELECT
    'High-Volume For-Hire Vehicle' AS dataset,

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

    -- Request and waiting time availability & anomalies
    COUNT(request_to_pickup_minutes) AS records_with_request_to_pickup,
    COUNT(*) FILTER (WHERE request_to_pickup_minutes < 0) AS negative_request_to_pickup_records,
    COUNT(request_to_on_scene_minutes) AS records_with_request_to_on_scene,
    COUNT(*) FILTER (WHERE request_to_on_scene_minutes < 0) AS negative_request_to_on_scene_records,
    COUNT(on_scene_to_pickup_minutes) AS records_with_on_scene_to_pickup,
    COUNT(*) FILTER (WHERE on_scene_to_pickup_minutes < 0) AS negative_on_scene_to_pickup_records,

    -- Validate temporal consistency across waiting stages (1e-9 float tolerance)
    COUNT(*) FILTER (
        WHERE request_to_pickup_minutes IS NOT NULL
          AND request_to_on_scene_minutes IS NOT NULL
          AND on_scene_to_pickup_minutes IS NOT NULL
          AND ABS(
              request_to_pickup_minutes
              - (request_to_on_scene_minutes + on_scene_to_pickup_minutes)
          ) > 1e-9
    ) AS waiting_stage_inconsistent_records,

    -- Average speed availability
    COUNT(average_speed_mph) AS records_with_average_speed,
    COUNT(*) FILTER (WHERE average_speed_mph IS NULL) AS records_without_average_speed
FROM high_volume_for_hire_vehicle_transformed
CROSS JOIN clean_count AS c
GROUP BY c.cleaned_records;