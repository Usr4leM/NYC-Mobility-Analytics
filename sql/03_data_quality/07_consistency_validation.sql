/*
=================================================================
 PROJECT: NYC-Mobility-Analytics
 PHASE:   03 - DATA QUALITY
 SCRIPT:  07_consistency_validation.sql
 ENGINE:  DuckDB

 DESCRIPTION:
 Evaluates cross-column consistency across the Yellow Taxi,
 Green Taxi, FHV, and HVFHV datasets.

 - Examines relationships between trip distance, duration,
   passenger count, and fare.
 - Screens implied trip speeds for potentially unusual values.
 - Reconciles recorded total amounts with available financial
   components in Yellow and Green Taxi.
 - Evaluates pickup/dropoff location and base-affiliation
   relationships in FHV.
 - Compares reported and timestamp-derived trip durations
   and evaluates financial relationships in HVFHV.

 Notes:
 - Screening thresholds are exploratory project criteria, not
   official TLC validity rules.
 - Unusual combinations are flagged for investigation and are
   not automatically classified as invalid records.
 - Financial reconciliation results should be interpreted
   alongside component completeness and TLC field definitions.

 EXECUTION:
 ./run.sh sql/03_data_quality/07_consistency_validation.sql
=================================================================
*/

-- =========================================================
-- 1. YELLOW TAXI: CROSS-COLUMN CONSISTENCY
-- =========================================================

-- 1.1 Trip, fare & financial consistency (by vendor & total)
-- Unifies overall consistency screening and vendor breakdown in a
-- single pass. The two reconciliation counts show the effect of
-- including cbd_congestion_fee in the calculated component sum.
WITH base AS (
    SELECT
        VendorID,
        passenger_count,
        trip_distance,
        fare_amount,
        extra,
        mta_tax,
        tip_amount,
        tolls_amount,
        improvement_surcharge,
        congestion_surcharge,
        airport_fee,
        cbd_congestion_fee,
        total_amount,
        EPOCH(tpep_dropoff_datetime) - EPOCH(tpep_pickup_datetime) AS duration_seconds,
        COALESCE(fare_amount, 0)
            + COALESCE(extra, 0)
            + COALESCE(mta_tax, 0)
            + COALESCE(tip_amount, 0)
            + COALESCE(tolls_amount, 0)
            + COALESCE(improvement_surcharge, 0)
            + COALESCE(congestion_surcharge, 0)
            + COALESCE(airport_fee, 0) AS calculated_total_without_cbd,
        COALESCE(fare_amount, 0)
            + COALESCE(extra, 0)
            + COALESCE(mta_tax, 0)
            + COALESCE(tip_amount, 0)
            + COALESCE(tolls_amount, 0)
            + COALESCE(improvement_surcharge, 0)
            + COALESCE(congestion_surcharge, 0)
            + COALESCE(airport_fee, 0)
            + COALESCE(cbd_congestion_fee, 0) AS calculated_total_with_cbd
    FROM main.yellow_taxi_raw
)
SELECT
    CASE
        WHEN GROUPING(VendorID) = 1 THEN 'TOTAL'
        ELSE COALESCE(CAST(VendorID AS VARCHAR), 'NULL')
    END AS vendor_id,
    COUNT(*) AS total_records,

    -- Distance vs. timestamp duration
    COUNT(*) FILTER (
        WHERE trip_distance > 0 AND duration_seconds = 0
    ) AS distance_gt_0_duration_eq_0,
    COUNT(*) FILTER (
        WHERE trip_distance > 0 AND duration_seconds < 0
    ) AS distance_gt_0_duration_lt_0,
    COUNT(*) FILTER (
        WHERE trip_distance = 0 AND duration_seconds > 0
    ) AS distance_eq_0_duration_gt_0,
    COUNT(*) FILTER (
        WHERE trip_distance = 0 AND duration_seconds = 0
    ) AS distance_eq_0_duration_eq_0,
    COUNT(*) FILTER (
        WHERE trip_distance > 0
          AND duration_seconds > 0
          AND trip_distance / (duration_seconds / 3600.0) > 100
    ) AS implied_speed_over_100_mph,

    -- Passenger vs. trip consistency
    COUNT(*) FILTER (
        WHERE passenger_count = 0 AND trip_distance > 0
    ) AS zero_passengers_with_distance,

    -- Zero-distance vs. positive fare
    COUNT(*) FILTER (
        WHERE trip_distance = 0 AND fare_amount > 0
    ) AS zero_dist_positive_fare,
    ROUND(
        MEDIAN(fare_amount) FILTER (
            WHERE trip_distance = 0 AND fare_amount > 0
        ),
        2
    ) AS zero_dist_median_fare,
    MAX(fare_amount) FILTER (
        WHERE trip_distance = 0 AND fare_amount > 0
    ) AS zero_dist_max_fare,
    COUNT(*) FILTER (
        WHERE trip_distance = 0 AND total_amount > 0
    ) AS zero_dist_positive_total,

    -- Zero-duration vs. positive distance and fare
    COUNT(*) FILTER (
        WHERE duration_seconds = 0
          AND trip_distance > 0
          AND fare_amount > 0
    ) AS zero_dur_pos_dist_pos_fare,

    -- Total amount reconciliation (two formula variants)
    COUNT(*) FILTER (
        WHERE total_amount IS NULL
    ) AS null_total_amount,
    COUNT(*) FILTER (
        WHERE ABS(total_amount - calculated_total_without_cbd) > 0.02
    ) AS total_amount_mismatches_without_cbd,
    COUNT(*) FILTER (
        WHERE ABS(total_amount - calculated_total_with_cbd) > 0.02
    ) AS total_amount_mismatches_with_cbd,
    COUNT(*) FILTER (
        WHERE cbd_congestion_fee > 0
    ) AS records_with_cbd_congestion_fee
FROM base
GROUP BY GROUPING SETS ((VendorID), ())
ORDER BY
    GROUPING(VendorID),
    VendorID NULLS LAST;

-- =========================================================
-- 2. GREEN TAXI: CROSS-COLUMN CONSISTENCY
-- =========================================================

-- 2.1 Trip, fare & financial consistency (by vendor & total)
-- Unifies overall consistency screening and vendor breakdown in a
-- single pass.
WITH base AS (
    SELECT
        VendorID,
        passenger_count,
        trip_distance,
        fare_amount,
        extra,
        mta_tax,
        tip_amount,
        tolls_amount,
        ehail_fee,
        improvement_surcharge,
        congestion_surcharge,
        total_amount,
        EPOCH(lpep_dropoff_datetime) - EPOCH(lpep_pickup_datetime) AS duration_seconds,
        COALESCE(fare_amount, 0)
            + COALESCE(extra, 0)
            + COALESCE(mta_tax, 0)
            + COALESCE(tip_amount, 0)
            + COALESCE(tolls_amount, 0)
            + COALESCE(ehail_fee, 0)
            + COALESCE(improvement_surcharge, 0)
            + COALESCE(congestion_surcharge, 0) AS calculated_total
    FROM main.green_taxi_raw
)
SELECT
    CASE
        WHEN GROUPING(VendorID) = 1 THEN 'TOTAL'
        ELSE COALESCE(CAST(VendorID AS VARCHAR), 'NULL')
    END AS vendor_id,
    COUNT(*) AS total_records,

    -- Distance vs. timestamp duration
    COUNT(*) FILTER (
        WHERE trip_distance > 0 AND duration_seconds = 0
    ) AS distance_gt_0_duration_eq_0,
    COUNT(*) FILTER (
        WHERE trip_distance > 0 AND duration_seconds < 0
    ) AS distance_gt_0_duration_lt_0,
    COUNT(*) FILTER (
        WHERE trip_distance = 0 AND duration_seconds > 0
    ) AS distance_eq_0_duration_gt_0,
    COUNT(*) FILTER (
        WHERE trip_distance = 0 AND duration_seconds = 0
    ) AS distance_eq_0_duration_eq_0,
    COUNT(*) FILTER (
        WHERE trip_distance > 0
          AND duration_seconds > 0
          AND trip_distance / (duration_seconds / 3600.0) > 100
    ) AS implied_speed_over_100_mph,

    -- Passenger vs. trip consistency
    COUNT(*) FILTER (
        WHERE passenger_count = 0 AND trip_distance > 0
    ) AS zero_passengers_with_distance,

    -- Zero-distance vs. positive fare
    COUNT(*) FILTER (
        WHERE trip_distance = 0 AND fare_amount > 0
    ) AS zero_dist_positive_fare,
    ROUND(
        MEDIAN(fare_amount) FILTER (
            WHERE trip_distance = 0 AND fare_amount > 0
        ),
        2
    ) AS zero_dist_median_fare,
    MAX(fare_amount) FILTER (
        WHERE trip_distance = 0 AND fare_amount > 0
    ) AS zero_dist_max_fare,
    COUNT(*) FILTER (
        WHERE trip_distance = 0 AND total_amount > 0
    ) AS zero_dist_positive_total,

    -- Zero-duration vs. positive distance and fare
    COUNT(*) FILTER (
        WHERE duration_seconds = 0
          AND trip_distance > 0
          AND fare_amount > 0
    ) AS zero_dur_pos_dist_pos_fare,

    -- Total amount reconciliation
    COUNT(*) FILTER (
        WHERE total_amount IS NULL
    ) AS null_total_amount,
    COUNT(*) FILTER (
        WHERE ABS(total_amount - calculated_total) > 0.02
    ) AS total_amount_mismatches
FROM base
GROUP BY GROUPING SETS ((VendorID), ())
ORDER BY
    GROUPING(VendorID),
    VendorID NULLS LAST;

-- =========================================================
-- 3. FOR-HIRE VEHICLE (FHV): CROSS-COLUMN CONSISTENCY
-- =========================================================

-- 3.1 Location & base-affiliation consistency
SELECT
    COUNT(*) AS total_records,
    COUNT(*) FILTER (
        WHERE PUlocationID IS NOT NULL
          AND DOlocationID IS NOT NULL
          AND PUlocationID = DOlocationID
    ) AS same_pickup_dropoff_location,
    COUNT(*) FILTER (
        WHERE PUlocationID IS NOT NULL
          AND DOlocationID IS NOT NULL
          AND PUlocationID = DOlocationID
          AND EPOCH(dropOff_datetime) - EPOCH(pickup_datetime) = 0
    ) AS same_location_and_zero_duration,
    COUNT(*) FILTER (
        WHERE dispatching_base_num IS NOT NULL
          AND Affiliated_base_number IS NOT NULL
          AND UPPER(TRIM(dispatching_base_num)) = UPPER(TRIM(Affiliated_base_number))
    ) AS matching_dispatching_and_affiliated_base,
    COUNT(*) FILTER (
        WHERE dispatching_base_num IS NOT NULL
          AND Affiliated_base_number IS NOT NULL
          AND UPPER(TRIM(dispatching_base_num)) <> UPPER(TRIM(Affiliated_base_number))
    ) AS different_dispatching_and_affiliated_base,
    COUNT(*) FILTER (
        WHERE dispatching_base_num IS NULL OR Affiliated_base_number IS NULL
    ) AS records_with_missing_base
FROM main.for_hire_vehicle_raw;

-- =========================================================
-- 4. HIGH-VOLUME FOR-HIRE VEHICLE (HVFHV): CROSS-COLUMN CONSISTENCY
-- =========================================================

-- 4.1 Trip, duration & financial consistency
WITH base AS (
    SELECT
        trip_miles,
        trip_time,
        base_passenger_fare,
        driver_pay,
        EPOCH(dropoff_datetime) - EPOCH(pickup_datetime) AS timestamp_duration_seconds
    FROM main.high_volume_for_hire_vehicle_raw
)
SELECT
    COUNT(*) AS total_records,

    -- Distance vs. reported trip_time
    COUNT(*) FILTER (
        WHERE trip_miles > 0 AND trip_time = 0
    ) AS miles_gt_0_time_eq_0,
    COUNT(*) FILTER (
        WHERE trip_miles = 0 AND trip_time > 0
    ) AS miles_eq_0_time_gt_0,
    COUNT(*) FILTER (
        WHERE trip_miles = 0 AND trip_time = 0
    ) AS miles_eq_0_time_eq_0,
    COUNT(*) FILTER (
        WHERE trip_miles > 0
          AND trip_time > 0
          AND trip_miles / (trip_time / 3600.0) > 100
    ) AS implied_speed_over_100_mph,

    -- Reported trip_time vs. timestamp-derived duration
    COUNT(*) FILTER (
        WHERE trip_time IS NOT NULL
          AND timestamp_duration_seconds IS NOT NULL
          AND ABS(trip_time - timestamp_duration_seconds) > 60
    ) AS duration_diff_over_60_sec,
    COUNT(*) FILTER (
        WHERE trip_time IS NOT NULL
          AND timestamp_duration_seconds IS NOT NULL
          AND ABS(trip_time - timestamp_duration_seconds) > 300
    ) AS duration_diff_over_300_sec,

    -- Zero-distance vs. positive fare
    COUNT(*) FILTER (
        WHERE trip_miles = 0 AND base_passenger_fare > 0
    ) AS zero_miles_positive_fare,
    ROUND(
        APPROX_QUANTILE(base_passenger_fare, 0.50) FILTER (
            WHERE trip_miles = 0 AND base_passenger_fare > 0
        ),
        2
    ) AS zero_miles_median_fare,
    MAX(base_passenger_fare) FILTER (
        WHERE trip_miles = 0 AND base_passenger_fare > 0
    ) AS zero_miles_max_fare,

    -- Zero-duration vs. positive distance and fare
    COUNT(*) FILTER (
        WHERE trip_time = 0
          AND trip_miles > 0
          AND base_passenger_fare > 0
    ) AS zero_time_pos_miles_pos_fare,

    -- Driver pay vs. base passenger fare
    COUNT(*) FILTER (
        WHERE driver_pay > base_passenger_fare
          AND base_passenger_fare > 0
    ) AS driver_pay_exceeds_base_fare
FROM base;