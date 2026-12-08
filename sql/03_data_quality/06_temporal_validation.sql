/*
=================================================================
 PROJECT: NYC-Mobility-Analytics
 PHASE:   03 - DATA QUALITY
 SCRIPT:  06_temporal_validation.sql
 ENGINE:  DuckDB

 DESCRIPTION:
 Performs temporal validation and timestamp profiling across
 the Yellow Taxi, Green Taxi, FHV, and HVFHV datasets.

 - Evaluates timestamp completeness and temporal coverage.
 - Validates chronological ordering of timestamps.
 - Identifies zero-duration and negative-duration records.
 - Profiles trip duration using descriptive statistics.
 - Identifies zero-duration and unusually long trip durations.

 Notes:
 - Temporal thresholds are preliminary project-level screening
   rules, not official NYC TLC business rules.
 - HVFHV percentiles use APPROX_QUANTILE and are approximate.
 - Extreme durations are flagged for investigation rather
   than automatically classified as invalid.
 - Cross-column plausibility checks belong in consistency
   validation.

 EXECUTION:
 ./run.sh sql/03_data_quality/06_temporal_validation.sql
=================================================================
*/

-- =========================================================
-- 1. YELLOW TAXI: TEMPORAL VALIDATION & TIMESTAMP PROFILING
-- =========================================================

-- 1.1 Completeness, coverage & positive duration profile
-- Evaluates timestamp completeness, temporal coverage, positive
-- trip duration distribution, and extreme-duration counts.
WITH base AS (
    SELECT
        tpep_pickup_datetime AS pickup_ts,
        tpep_dropoff_datetime AS dropoff_ts,
        EPOCH(tpep_dropoff_datetime) - EPOCH(tpep_pickup_datetime) AS dur_sec
    FROM main.yellow_taxi_raw
)
SELECT
    COUNT(*) AS total_records,
    COUNT(*) FILTER (WHERE pickup_ts IS NULL) AS null_pickup_records,
    COUNT(*) FILTER (WHERE dropoff_ts IS NULL) AS null_dropoff_records,
    MIN(pickup_ts) AS earliest_pickup,
    MAX(pickup_ts) AS latest_pickup,
    MIN(dropoff_ts) AS earliest_dropoff,
    MAX(dropoff_ts) AS latest_dropoff,

    -- Positive duration distribution
    COUNT(*) FILTER (WHERE dur_sec > 0) AS positive_records,
    MIN(dur_sec) FILTER (WHERE dur_sec > 0) AS min_sec,
    ROUND(MEDIAN(dur_sec) FILTER (WHERE dur_sec > 0), 2) AS median_sec,
    ROUND(QUANTILE_CONT(dur_sec, 0.01) FILTER (WHERE dur_sec > 0), 2) AS p01_sec,
    ROUND(QUANTILE_CONT(dur_sec, 0.95) FILTER (WHERE dur_sec > 0), 2) AS p95_sec,
    ROUND(QUANTILE_CONT(dur_sec, 0.99) FILTER (WHERE dur_sec > 0), 2) AS p99_sec,
    MAX(dur_sec) FILTER (WHERE dur_sec > 0) AS max_sec,

    -- Extreme positive-duration counts (cumulative thresholds)
    COUNT(*) FILTER (WHERE dur_sec > 3600) AS over_1_hour,
    COUNT(*) FILTER (WHERE dur_sec > 7200) AS over_2_hours,
    COUNT(*) FILTER (WHERE dur_sec > 14400) AS over_4_hours,
    COUNT(*) FILTER (WHERE dur_sec > 28800) AS over_8_hours,
    COUNT(*) FILTER (WHERE dur_sec > 86400) AS over_24_hours
FROM base;

-- 1.2 Chronological validation
-- Classifies records according to pickup/dropoff ordering and
-- identifies NULL, negative, zero, and positive durations.
WITH duration_data AS (
    SELECT
        EPOCH(tpep_dropoff_datetime) - EPOCH(tpep_pickup_datetime) AS dur_sec
    FROM main.yellow_taxi_raw
)
SELECT
    CASE
        WHEN dur_sec IS NULL THEN 'NULL'
        WHEN dur_sec < 0 THEN 'NEGATIVE DURATION'
        WHEN dur_sec = 0 THEN 'ZERO DURATION'
        ELSE 'POSITIVE DURATION'
    END AS validation_status,
    COUNT(*) AS record_count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS percentage,
    MIN(dur_sec) AS min_duration_seconds,
    MAX(dur_sec) AS max_duration_seconds
FROM duration_data
GROUP BY validation_status
ORDER BY
    CASE validation_status
        WHEN 'NEGATIVE DURATION' THEN 1
        WHEN 'ZERO DURATION' THEN 2
        WHEN 'POSITIVE DURATION' THEN 3
        WHEN 'NULL' THEN 4
    END;

-- 1.3 Negative duration record inspection
-- Inspects all records where dropoff occurs before pickup.
SELECT
    tpep_pickup_datetime,
    tpep_dropoff_datetime,
    EPOCH(tpep_dropoff_datetime) - EPOCH(tpep_pickup_datetime) AS trip_duration_seconds,
    passenger_count,
    trip_distance,
    PULocationID,
    DOLocationID,
    fare_amount,
    total_amount
FROM main.yellow_taxi_raw
WHERE tpep_dropoff_datetime < tpep_pickup_datetime
ORDER BY trip_duration_seconds;

-- 1.4 Pickup year distribution
-- Examines pickup records by year to identify unexpected
-- temporal coverage or isolated historical records.
SELECT
    YEAR(tpep_pickup_datetime) AS pickup_year,
    COUNT(*) AS record_count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 4) AS percentage
FROM main.yellow_taxi_raw
WHERE tpep_pickup_datetime IS NOT NULL
GROUP BY pickup_year
ORDER BY pickup_year;

-- =========================================================
-- 2. GREEN TAXI: TEMPORAL VALIDATION & TIMESTAMP PROFILING
-- =========================================================

-- 2.1 Completeness, coverage & positive duration profile
-- Evaluates timestamp completeness, temporal coverage, positive
-- trip duration distribution, and extreme-duration counts.
WITH base AS (
    SELECT
        lpep_pickup_datetime AS pickup_ts,
        lpep_dropoff_datetime AS dropoff_ts,
        EPOCH(lpep_dropoff_datetime) - EPOCH(lpep_pickup_datetime) AS dur_sec
    FROM main.green_taxi_raw
)
SELECT
    COUNT(*) AS total_records,
    COUNT(*) FILTER (WHERE pickup_ts IS NULL) AS null_pickup_records,
    COUNT(*) FILTER (WHERE dropoff_ts IS NULL) AS null_dropoff_records,
    MIN(pickup_ts) AS earliest_pickup,
    MAX(pickup_ts) AS latest_pickup,
    MIN(dropoff_ts) AS earliest_dropoff,
    MAX(dropoff_ts) AS latest_dropoff,

    -- Positive duration distribution
    COUNT(*) FILTER (WHERE dur_sec > 0) AS positive_records,
    MIN(dur_sec) FILTER (WHERE dur_sec > 0) AS min_sec,
    ROUND(MEDIAN(dur_sec) FILTER (WHERE dur_sec > 0), 2) AS median_sec,
    ROUND(QUANTILE_CONT(dur_sec, 0.01) FILTER (WHERE dur_sec > 0), 2) AS p01_sec,
    ROUND(QUANTILE_CONT(dur_sec, 0.95) FILTER (WHERE dur_sec > 0), 2) AS p95_sec,
    ROUND(QUANTILE_CONT(dur_sec, 0.99) FILTER (WHERE dur_sec > 0), 2) AS p99_sec,
    MAX(dur_sec) FILTER (WHERE dur_sec > 0) AS max_sec,

    -- Extreme positive-duration counts (cumulative thresholds)
    COUNT(*) FILTER (WHERE dur_sec > 3600) AS over_1_hour,
    COUNT(*) FILTER (WHERE dur_sec > 7200) AS over_2_hours,
    COUNT(*) FILTER (WHERE dur_sec > 14400) AS over_4_hours,
    COUNT(*) FILTER (WHERE dur_sec > 28800) AS over_8_hours,
    COUNT(*) FILTER (WHERE dur_sec > 86400) AS over_24_hours
FROM base;

-- 2.2 Chronological validation
-- Classifies records according to pickup/dropoff ordering and
-- identifies NULL, negative, zero, and positive durations.
WITH duration_data AS (
    SELECT
        EPOCH(lpep_dropoff_datetime) - EPOCH(lpep_pickup_datetime) AS dur_sec
    FROM main.green_taxi_raw
)
SELECT
    CASE
        WHEN dur_sec IS NULL THEN 'NULL'
        WHEN dur_sec < 0 THEN 'NEGATIVE DURATION'
        WHEN dur_sec = 0 THEN 'ZERO DURATION'
        ELSE 'POSITIVE DURATION'
    END AS validation_status,
    COUNT(*) AS record_count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS percentage,
    MIN(dur_sec) AS min_duration_seconds,
    MAX(dur_sec) AS max_duration_seconds
FROM duration_data
GROUP BY validation_status
ORDER BY
    CASE validation_status
        WHEN 'NEGATIVE DURATION' THEN 1
        WHEN 'ZERO DURATION' THEN 2
        WHEN 'POSITIVE DURATION' THEN 3
        WHEN 'NULL' THEN 4
    END;

-- 2.3 Negative duration record inspection
-- Inspects all records where dropoff occurs before pickup.
SELECT
    lpep_pickup_datetime,
    lpep_dropoff_datetime,
    EPOCH(lpep_dropoff_datetime) - EPOCH(lpep_pickup_datetime) AS trip_duration_seconds,
    passenger_count,
    trip_distance,
    PULocationID,
    DOLocationID,
    fare_amount,
    total_amount
FROM main.green_taxi_raw
WHERE lpep_dropoff_datetime < lpep_pickup_datetime
ORDER BY trip_duration_seconds;

-- 2.4 Pickup year distribution
-- Examines pickup records by year to identify unexpected
-- temporal coverage or isolated historical records.
SELECT
    YEAR(lpep_pickup_datetime) AS pickup_year,
    COUNT(*) AS record_count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 4) AS percentage
FROM main.green_taxi_raw
WHERE lpep_pickup_datetime IS NOT NULL
GROUP BY pickup_year
ORDER BY pickup_year;

-- =========================================================
-- 3. FOR-HIRE VEHICLE (FHV): TEMPORAL VALIDATION & TIMESTAMP PROFILING
-- =========================================================

-- 3.1 Completeness, coverage & positive duration profile
-- Evaluates timestamp completeness, temporal coverage, positive
-- trip duration distribution, and extreme-duration counts.
WITH base AS (
    SELECT
        pickup_datetime AS pickup_ts,
        dropOff_datetime AS dropoff_ts,
        EPOCH(dropOff_datetime) - EPOCH(pickup_datetime) AS dur_sec
    FROM main.for_hire_vehicle_raw
)
SELECT
    COUNT(*) AS total_records,
    COUNT(*) FILTER (WHERE pickup_ts IS NULL) AS null_pickup_records,
    COUNT(*) FILTER (WHERE dropoff_ts IS NULL) AS null_dropoff_records,
    MIN(pickup_ts) AS earliest_pickup,
    MAX(pickup_ts) AS latest_pickup,
    MIN(dropoff_ts) AS earliest_dropoff,
    MAX(dropoff_ts) AS latest_dropoff,

    -- Positive duration distribution
    COUNT(*) FILTER (WHERE dur_sec > 0) AS positive_records,
    MIN(dur_sec) FILTER (WHERE dur_sec > 0) AS min_sec,
    ROUND(MEDIAN(dur_sec) FILTER (WHERE dur_sec > 0), 2) AS median_sec,
    ROUND(QUANTILE_CONT(dur_sec, 0.01) FILTER (WHERE dur_sec > 0), 2) AS p01_sec,
    ROUND(QUANTILE_CONT(dur_sec, 0.95) FILTER (WHERE dur_sec > 0), 2) AS p95_sec,
    ROUND(QUANTILE_CONT(dur_sec, 0.99) FILTER (WHERE dur_sec > 0), 2) AS p99_sec,
    MAX(dur_sec) FILTER (WHERE dur_sec > 0) AS max_sec,

    -- Extreme positive-duration counts (cumulative thresholds)
    COUNT(*) FILTER (WHERE dur_sec > 3600) AS over_1_hour,
    COUNT(*) FILTER (WHERE dur_sec > 7200) AS over_2_hours,
    COUNT(*) FILTER (WHERE dur_sec > 14400) AS over_4_hours,
    COUNT(*) FILTER (WHERE dur_sec > 28800) AS over_8_hours,
    COUNT(*) FILTER (WHERE dur_sec > 86400) AS over_24_hours
FROM base;

-- 3.2 Chronological validation
-- Classifies records according to pickup/dropoff ordering and
-- identifies NULL, negative, zero, and positive durations.
WITH duration_data AS (
    SELECT
        EPOCH(dropOff_datetime) - EPOCH(pickup_datetime) AS dur_sec
    FROM main.for_hire_vehicle_raw
)
SELECT
    CASE
        WHEN dur_sec IS NULL THEN 'NULL'
        WHEN dur_sec < 0 THEN 'NEGATIVE DURATION'
        WHEN dur_sec = 0 THEN 'ZERO DURATION'
        ELSE 'POSITIVE DURATION'
    END AS validation_status,
    COUNT(*) AS record_count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS percentage,
    MIN(dur_sec) AS min_duration_seconds,
    MAX(dur_sec) AS max_duration_seconds
FROM duration_data
GROUP BY validation_status
ORDER BY
    CASE validation_status
        WHEN 'NEGATIVE DURATION' THEN 1
        WHEN 'ZERO DURATION' THEN 2
        WHEN 'POSITIVE DURATION' THEN 3
        WHEN 'NULL' THEN 4
    END;

-- 3.3 Negative duration record inspection
-- Inspects all records where dropoff occurs before pickup.
SELECT
    pickup_datetime,
    dropOff_datetime,
    EPOCH(dropOff_datetime) - EPOCH(pickup_datetime) AS trip_duration_seconds,
    dispatching_base_num,
    PUlocationID,
    DOlocationID
FROM main.for_hire_vehicle_raw
WHERE dropOff_datetime < pickup_datetime
ORDER BY trip_duration_seconds;

-- 3.4 Pickup year distribution
-- Examines pickup records by year to identify unexpected
-- temporal coverage or isolated historical records.
SELECT
    YEAR(pickup_datetime) AS pickup_year,
    COUNT(*) AS record_count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 4) AS percentage
FROM main.for_hire_vehicle_raw
WHERE pickup_datetime IS NOT NULL
GROUP BY pickup_year
ORDER BY pickup_year;

-- =========================================================
-- 4. HIGH-VOLUME FOR-HIRE VEHICLE (HVFHV): TEMPORAL VALIDATION & TIMESTAMP PROFILING
-- =========================================================

-- 4.1 Completeness, coverage & positive duration profile
-- Evaluates timestamp completeness, temporal coverage, positive
-- trip duration distribution, and extreme-duration counts.
WITH base AS (
    SELECT
        request_datetime AS request_ts,
        on_scene_datetime AS on_scene_ts,
        pickup_datetime AS pickup_ts,
        dropoff_datetime AS dropoff_ts,
        EPOCH(dropoff_datetime) - EPOCH(pickup_datetime) AS dur_sec
    FROM main.high_volume_for_hire_vehicle_raw
)
SELECT
    COUNT(*) AS total_records,
    COUNT(*) FILTER (WHERE request_ts IS NULL) AS null_request_records,
    COUNT(*) FILTER (WHERE on_scene_ts IS NULL) AS null_on_scene_records,
    COUNT(*) FILTER (WHERE pickup_ts IS NULL) AS null_pickup_records,
    COUNT(*) FILTER (WHERE dropoff_ts IS NULL) AS null_dropoff_records,
    MIN(pickup_ts) AS earliest_pickup,
    MAX(pickup_ts) AS latest_pickup,
    MIN(dropoff_ts) AS earliest_dropoff,
    MAX(dropoff_ts) AS latest_dropoff,

    -- Positive duration distribution (approximate quantiles for large scale)
    COUNT(*) FILTER (WHERE dur_sec > 0) AS positive_records,
    MIN(dur_sec) FILTER (WHERE dur_sec > 0) AS min_sec,
    ROUND(APPROX_QUANTILE(dur_sec, 0.50) FILTER (WHERE dur_sec > 0), 2) AS median_sec,
    ROUND(APPROX_QUANTILE(dur_sec, 0.01) FILTER (WHERE dur_sec > 0), 2) AS p01_sec,
    ROUND(APPROX_QUANTILE(dur_sec, 0.95) FILTER (WHERE dur_sec > 0), 2) AS p95_sec,
    ROUND(APPROX_QUANTILE(dur_sec, 0.99) FILTER (WHERE dur_sec > 0), 2) AS p99_sec,
    MAX(dur_sec) FILTER (WHERE dur_sec > 0) AS max_sec,

    -- Extreme positive-duration counts (cumulative thresholds)
    COUNT(*) FILTER (WHERE dur_sec > 3600) AS over_1_hour,
    COUNT(*) FILTER (WHERE dur_sec > 7200) AS over_2_hours,
    COUNT(*) FILTER (WHERE dur_sec > 14400) AS over_4_hours,
    COUNT(*) FILTER (WHERE dur_sec > 28800) AS over_8_hours,
    COUNT(*) FILTER (WHERE dur_sec > 86400) AS over_24_hours
FROM base;

-- 4.2 Chronological validation
-- Classifies records according to pickup/dropoff ordering and
-- identifies NULL, negative, zero, and positive durations.
WITH duration_data AS (
    SELECT
        EPOCH(dropoff_datetime) - EPOCH(pickup_datetime) AS dur_sec
    FROM main.high_volume_for_hire_vehicle_raw
)
SELECT
    CASE
        WHEN dur_sec IS NULL THEN 'NULL'
        WHEN dur_sec < 0 THEN 'NEGATIVE DURATION'
        WHEN dur_sec = 0 THEN 'ZERO DURATION'
        ELSE 'POSITIVE DURATION'
    END AS validation_status,
    COUNT(*) AS record_count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS percentage,
    MIN(dur_sec) AS min_duration_seconds,
    MAX(dur_sec) AS max_duration_seconds
FROM duration_data
GROUP BY validation_status
ORDER BY
    CASE validation_status
        WHEN 'NEGATIVE DURATION' THEN 1
        WHEN 'ZERO DURATION' THEN 2
        WHEN 'POSITIVE DURATION' THEN 3
        WHEN 'NULL' THEN 4
    END;

-- 4.3 Negative duration record inspection
-- Inspects sample records where dropoff occurs before pickup.
SELECT
    request_datetime,
    on_scene_datetime,
    pickup_datetime,
    dropoff_datetime,
    EPOCH(dropoff_datetime) - EPOCH(pickup_datetime) AS trip_duration_seconds,
    hvfhs_license_num,
    PULocationID,
    DOLocationID,
    trip_miles,
    trip_time
FROM main.high_volume_for_hire_vehicle_raw
WHERE dropoff_datetime < pickup_datetime
ORDER BY trip_duration_seconds
LIMIT 20;

-- 4.4 Pickup year distribution
-- Examines pickup records by year to identify unexpected
-- temporal coverage or isolated historical records.
SELECT
    YEAR(pickup_datetime) AS pickup_year,
    COUNT(*) AS record_count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 4) AS percentage
FROM main.high_volume_for_hire_vehicle_raw
WHERE pickup_datetime IS NOT NULL
GROUP BY pickup_year
ORDER BY pickup_year;