/*
=================================================================
 PROJECT: NYC-Mobility-Analytics
 PHASE:   03 - DATA QUALITY
 SCRIPT:  05_range_validation.sql
 ENGINE:  DuckDB

 DESCRIPTION:
 Performs range validation and numeric-value profiling across
 the Yellow Taxi, Green Taxi, FHV, and HVFHV datasets.

 - Validates passenger-count and trip-distance values.
 - Profiles trip distance and duration in the HVFHV dataset.
 - Profiles monetary attributes across the applicable datasets.
 - Profiles numeric location identifiers and indicators.
 - Identifies NULL, negative, zero, and extreme numeric values.

 Notes:
 - WARNING thresholds are preliminary project-level screening
   rules, not official NYC TLC business rules.
 - Negative monetary values are retained rather than rejected
   immediately, as they may represent financial adjustments.
 - Cross-column checks, financial reconciliation, and temporal
   plausibility checks belong in consistency validation.

 EXECUTION:
 ./run.sh sql/03_data_quality/05_range_validation.sql
=================================================================
*/

-- =========================================================
-- 1. YELLOW TAXI: RANGE VALIDATION & NUMERIC PROFILING
-- =========================================================

-- 1.1 Passenger count validation
-- Negative values are invalid; zero and values > 6 are flagged for review.
SELECT
    CASE
        WHEN passenger_count IS NULL THEN 'NULL'
        WHEN passenger_count < 0 THEN 'INVALID'
        WHEN passenger_count = 0 THEN 'WARNING'
        WHEN passenger_count BETWEEN 1 AND 6 THEN 'VALID'
        ELSE 'WARNING'
    END AS validation_status,
    COUNT(*) AS record_count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS percentage
FROM main.yellow_taxi_raw
GROUP BY validation_status
ORDER BY
    CASE validation_status
        WHEN 'INVALID' THEN 1
        WHEN 'WARNING' THEN 2
        WHEN 'VALID' THEN 3
        WHEN 'NULL' THEN 4
    END;

-- 1.2 Trip distance validation
-- Negative distances are invalid; zero distances are flagged as warnings.
SELECT
    CASE
        WHEN trip_distance IS NULL THEN 'NULL'
        WHEN trip_distance < 0 THEN 'INVALID'
        WHEN trip_distance = 0 THEN 'WARNING'
        ELSE 'VALID'
    END AS validation_status,
    COUNT(*) AS record_count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS percentage,
    ROUND(MIN(trip_distance), 2) AS min_distance,
    ROUND(MAX(trip_distance), 2) AS max_distance
FROM main.yellow_taxi_raw
GROUP BY validation_status
ORDER BY
    CASE validation_status
        WHEN 'INVALID' THEN 1
        WHEN 'WARNING' THEN 2
        WHEN 'VALID' THEN 3
        WHEN 'NULL' THEN 4
    END;

-- 1.3 Monetary attributes range profile
WITH prepared_data AS (
    SELECT
        CAST(fare_amount AS DOUBLE) AS fare_amount,
        CAST(extra AS DOUBLE) AS extra,
        CAST(mta_tax AS DOUBLE) AS mta_tax,
        CAST(improvement_surcharge AS DOUBLE) AS improvement_surcharge,
        CAST(congestion_surcharge AS DOUBLE) AS congestion_surcharge,
        CAST(cbd_congestion_fee AS DOUBLE) AS cbd_congestion_fee,
        CAST(Airport_fee AS DOUBLE) AS Airport_fee,
        CAST(tip_amount AS DOUBLE) AS tip_amount,
        CAST(tolls_amount AS DOUBLE) AS tolls_amount,
        CAST(total_amount AS DOUBLE) AS total_amount
    FROM main.yellow_taxi_raw
),
unpivoted_data AS (
    FROM prepared_data
    UNPIVOT INCLUDE NULLS (
        attribute_value FOR attribute_name IN (
            fare_amount,
            extra,
            mta_tax,
            improvement_surcharge,
            congestion_surcharge,
            cbd_congestion_fee,
            Airport_fee,
            tip_amount,
            tolls_amount,
            total_amount
        )
    )
)
SELECT
    attribute_name,
    COUNT(*) AS total_records,
    COUNT(attribute_value) AS non_null_records,
    COUNT(*) FILTER (WHERE attribute_value IS NULL) AS null_records,
    COUNT(*) FILTER (WHERE attribute_value < 0) AS negative_records,
    COUNT(*) FILTER (WHERE attribute_value = 0) AS zero_records,
    COUNT(*) FILTER (WHERE attribute_value > 0) AS positive_records,
    ROUND(MIN(attribute_value), 2) AS min_value,
    ROUND(QUANTILE_CONT(attribute_value, 0.01), 2) AS p01_value,
    ROUND(MEDIAN(attribute_value), 2) AS median_value,
    ROUND(QUANTILE_CONT(attribute_value, 0.95), 2) AS p95_value,
    ROUND(QUANTILE_CONT(attribute_value, 0.99), 2) AS p99_value,
    ROUND(MAX(attribute_value), 2) AS max_value
FROM unpivoted_data
GROUP BY attribute_name
ORDER BY
    CASE attribute_name
        WHEN 'fare_amount' THEN 1
        WHEN 'extra' THEN 2
        WHEN 'mta_tax' THEN 3
        WHEN 'improvement_surcharge' THEN 4
        WHEN 'congestion_surcharge' THEN 5
        WHEN 'cbd_congestion_fee' THEN 6
        WHEN 'Airport_fee' THEN 7
        WHEN 'tip_amount' THEN 8
        WHEN 'tolls_amount' THEN 9
        WHEN 'total_amount' THEN 10
    END;

-- =========================================================
-- 2. GREEN TAXI: RANGE VALIDATION & NUMERIC PROFILING
-- =========================================================

-- 2.1 Passenger count validation
-- Negative values are invalid; zero and values > 6 are flagged for review.
SELECT
    CASE
        WHEN passenger_count IS NULL THEN 'NULL'
        WHEN passenger_count < 0 THEN 'INVALID'
        WHEN passenger_count = 0 THEN 'WARNING'
        WHEN passenger_count BETWEEN 1 AND 6 THEN 'VALID'
        ELSE 'WARNING'
    END AS validation_status,
    COUNT(*) AS record_count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS percentage
FROM main.green_taxi_raw
GROUP BY validation_status
ORDER BY
    CASE validation_status
        WHEN 'INVALID' THEN 1
        WHEN 'WARNING' THEN 2
        WHEN 'VALID' THEN 3
        WHEN 'NULL' THEN 4
    END;

-- 2.2 Trip distance validation
-- Negative distances are invalid; zero distances are flagged as warnings.
SELECT
    CASE
        WHEN trip_distance IS NULL THEN 'NULL'
        WHEN trip_distance < 0 THEN 'INVALID'
        WHEN trip_distance = 0 THEN 'WARNING'
        ELSE 'VALID'
    END AS validation_status,
    COUNT(*) AS record_count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS percentage,
    ROUND(MIN(trip_distance), 2) AS min_distance,
    ROUND(MAX(trip_distance), 2) AS max_distance
FROM main.green_taxi_raw
GROUP BY validation_status
ORDER BY
    CASE validation_status
        WHEN 'INVALID' THEN 1
        WHEN 'WARNING' THEN 2
        WHEN 'VALID' THEN 3
        WHEN 'NULL' THEN 4
    END;

-- 2.3 Monetary attributes range profile
WITH prepared_data AS (
    SELECT
        CAST(fare_amount AS DOUBLE) AS fare_amount,
        CAST(extra AS DOUBLE) AS extra,
        CAST(mta_tax AS DOUBLE) AS mta_tax,
        CAST(improvement_surcharge AS DOUBLE) AS improvement_surcharge,
        CAST(congestion_surcharge AS DOUBLE) AS congestion_surcharge,
        CAST(cbd_congestion_fee AS DOUBLE) AS cbd_congestion_fee,
        CAST(ehail_fee AS DOUBLE) AS ehail_fee,
        CAST(tip_amount AS DOUBLE) AS tip_amount,
        CAST(tolls_amount AS DOUBLE) AS tolls_amount,
        CAST(total_amount AS DOUBLE) AS total_amount
    FROM main.green_taxi_raw
),
unpivoted_data AS (
    FROM prepared_data
    UNPIVOT INCLUDE NULLS (
        attribute_value FOR attribute_name IN (
            fare_amount,
            extra,
            mta_tax,
            improvement_surcharge,
            congestion_surcharge,
            cbd_congestion_fee,
            ehail_fee,
            tip_amount,
            tolls_amount,
            total_amount
        )
    )
)
SELECT
    attribute_name,
    COUNT(*) AS total_records,
    COUNT(attribute_value) AS non_null_records,
    COUNT(*) FILTER (WHERE attribute_value IS NULL) AS null_records,
    COUNT(*) FILTER (WHERE attribute_value < 0) AS negative_records,
    COUNT(*) FILTER (WHERE attribute_value = 0) AS zero_records,
    COUNT(*) FILTER (WHERE attribute_value > 0) AS positive_records,
    ROUND(MIN(attribute_value), 2) AS min_value,
    ROUND(QUANTILE_CONT(attribute_value, 0.01), 2) AS p01_value,
    ROUND(MEDIAN(attribute_value), 2) AS median_value,
    ROUND(QUANTILE_CONT(attribute_value, 0.95), 2) AS p95_value,
    ROUND(QUANTILE_CONT(attribute_value, 0.99), 2) AS p99_value,
    ROUND(MAX(attribute_value), 2) AS max_value
FROM unpivoted_data
GROUP BY attribute_name
ORDER BY
    CASE attribute_name
        WHEN 'fare_amount' THEN 1
        WHEN 'extra' THEN 2
        WHEN 'mta_tax' THEN 3
        WHEN 'improvement_surcharge' THEN 4
        WHEN 'congestion_surcharge' THEN 5
        WHEN 'cbd_congestion_fee' THEN 6
        WHEN 'ehail_fee' THEN 7
        WHEN 'tip_amount' THEN 8
        WHEN 'tolls_amount' THEN 9
        WHEN 'total_amount' THEN 10
    END;

-- =========================================================
-- 3. FOR-HIRE VEHICLE (FHV): NUMERIC IDENTIFIER PROFILING
-- =========================================================

-- 3.1 Location identifiers and SR_Flag range profile
WITH prepared_data AS (
    SELECT
        CAST(PUlocationID AS DOUBLE) AS PUlocationID,
        CAST(DOlocationID AS DOUBLE) AS DOlocationID,
        CAST(SR_Flag AS DOUBLE) AS SR_Flag
    FROM main.for_hire_vehicle_raw
),
unpivoted_data AS (
    FROM prepared_data
    UNPIVOT INCLUDE NULLS (
        attribute_value FOR attribute_name IN (
            PUlocationID,
            DOlocationID,
            SR_Flag
        )
    )
)
SELECT
    attribute_name,
    COUNT(*) AS total_records,
    COUNT(attribute_value) AS non_null_records,
    COUNT(*) FILTER (WHERE attribute_value IS NULL) AS null_records,
    COUNT(*) FILTER (WHERE attribute_value < 0) AS negative_records,
    COUNT(*) FILTER (WHERE attribute_value = 0) AS zero_records,
    COUNT(*) FILTER (WHERE attribute_value > 0) AS positive_records,
    ROUND(MIN(attribute_value), 2) AS min_value,
    ROUND(MEDIAN(attribute_value), 2) AS median_value,
    ROUND(MAX(attribute_value), 2) AS max_value
FROM unpivoted_data
GROUP BY attribute_name
ORDER BY
    CASE attribute_name
        WHEN 'PUlocationID' THEN 1
        WHEN 'DOlocationID' THEN 2
        WHEN 'SR_Flag' THEN 3
    END;

-- =========================================================
-- 4. HIGH-VOLUME FOR-HIRE VEHICLE (HVFHV): RANGE VALIDATION & NUMERIC PROFILING
-- =========================================================

-- 4.1 Trip miles validation
-- Negative distances are invalid; zero distances are flagged as warnings.
SELECT
    CASE
        WHEN trip_miles IS NULL THEN 'NULL'
        WHEN trip_miles < 0 THEN 'INVALID'
        WHEN trip_miles = 0 THEN 'WARNING'
        ELSE 'VALID'
    END AS validation_status,
    COUNT(*) AS record_count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS percentage,
    ROUND(MIN(trip_miles), 2) AS min_miles,
    ROUND(MAX(trip_miles), 2) AS max_miles
FROM main.high_volume_for_hire_vehicle_raw
GROUP BY validation_status
ORDER BY
    CASE validation_status
        WHEN 'INVALID' THEN 1
        WHEN 'WARNING' THEN 2
        WHEN 'VALID' THEN 3
        WHEN 'NULL' THEN 4
    END;

-- 4.2 Trip duration validation
-- Negative durations are invalid; zero durations are flagged as warnings.
SELECT
    CASE
        WHEN trip_time IS NULL THEN 'NULL'
        WHEN trip_time < 0 THEN 'INVALID'
        WHEN trip_time = 0 THEN 'WARNING'
        ELSE 'VALID'
    END AS validation_status,
    COUNT(*) AS record_count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS percentage,
    MIN(trip_time) AS min_seconds,
    MAX(trip_time) AS max_seconds
FROM main.high_volume_for_hire_vehicle_raw
GROUP BY validation_status
ORDER BY
    CASE validation_status
        WHEN 'INVALID' THEN 1
        WHEN 'WARNING' THEN 2
        WHEN 'VALID' THEN 3
        WHEN 'NULL' THEN 4
    END;

-- 4.3 Monetary attributes range profile
WITH prepared_data AS (
    SELECT
        CAST(base_passenger_fare AS DOUBLE) AS base_passenger_fare,
        CAST(tolls AS DOUBLE) AS tolls,
        CAST(bcf AS DOUBLE) AS bcf,
        CAST(sales_tax AS DOUBLE) AS sales_tax,
        CAST(congestion_surcharge AS DOUBLE) AS congestion_surcharge,
        CAST(cbd_congestion_fee AS DOUBLE) AS cbd_congestion_fee,
        CAST(airport_fee AS DOUBLE) AS airport_fee,
        CAST(tips AS DOUBLE) AS tips,
        CAST(driver_pay AS DOUBLE) AS driver_pay
    FROM main.high_volume_for_hire_vehicle_raw
),
unpivoted_data AS (
    FROM prepared_data
    UNPIVOT INCLUDE NULLS (
        attribute_value FOR attribute_name IN (
            base_passenger_fare,
            tolls,
            bcf,
            sales_tax,
            congestion_surcharge,
            cbd_congestion_fee,
            airport_fee,
            tips,
            driver_pay
        )
    )
)
SELECT
    attribute_name,
    COUNT(*) AS total_records,
    COUNT(attribute_value) AS non_null_records,
    COUNT(*) FILTER (WHERE attribute_value IS NULL) AS null_records,
    COUNT(*) FILTER (WHERE attribute_value < 0) AS negative_records,
    COUNT(*) FILTER (WHERE attribute_value = 0) AS zero_records,
    COUNT(*) FILTER (WHERE attribute_value > 0) AS positive_records,
    ROUND(MIN(attribute_value), 2) AS min_value,
    ROUND(QUANTILE_CONT(attribute_value, 0.01), 2) AS p01_value,
    ROUND(MEDIAN(attribute_value), 2) AS median_value,
    ROUND(QUANTILE_CONT(attribute_value, 0.95), 2) AS p95_value,
    ROUND(QUANTILE_CONT(attribute_value, 0.99), 2) AS p99_value,
    ROUND(MAX(attribute_value), 2) AS max_value
FROM unpivoted_data
GROUP BY attribute_name
ORDER BY
    CASE attribute_name
        WHEN 'base_passenger_fare' THEN 1
        WHEN 'tolls' THEN 2
        WHEN 'bcf' THEN 3
        WHEN 'sales_tax' THEN 4
        WHEN 'congestion_surcharge' THEN 5
        WHEN 'cbd_congestion_fee' THEN 6
        WHEN 'airport_fee' THEN 7
        WHEN 'tips' THEN 8
        WHEN 'driver_pay' THEN 9
    END;