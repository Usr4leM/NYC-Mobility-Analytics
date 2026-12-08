/*
=================================================================
 PROJECT: NYC-Mobility-Analytics
 PHASE:   03 - DATA QUALITY
 SCRIPT:  03_potential_duplicate_analysis.sql
 ENGINE:  DuckDB

 DESCRIPTION:
 Identifies and evaluates potential business duplicates across
 the four NYC TLC mobility datasets.

 - Materializes candidate rows to avoid repeating full-table scans.
 - Compares operational and financial attributes within candidate groups.
 - Separates exact duplicates from non-identical candidate records.
 - Evaluates NULL differences and dataset-specific candidate keys.
 - Does not modify or remove source records.

 EXECUTION:
 ./run.sh sql/03_data_quality/03_potential_duplicate_analysis.sql
=================================================================
*/

-- =========================================================
-- 1. YELLOW TAXI: POTENTIAL DUPLICATE ANALYSIS
-- =========================================================

-- 1.1 Materialize candidate rows (single scan)
CREATE OR REPLACE TEMP TABLE yellow_candidates_raw AS
SELECT *
FROM main.yellow_taxi_raw
QUALIFY COUNT(*) OVER (
    PARTITION BY
        tpep_pickup_datetime,
        tpep_dropoff_datetime,
        PULocationID,
        DOLocationID
) > 1;

-- 1.2 Initial candidate group aggregation
CREATE OR REPLACE TEMP TABLE yellow_initial_groups AS
SELECT
    tpep_pickup_datetime,
    tpep_dropoff_datetime,
    PULocationID,
    DOLocationID,
    COUNT(*) AS record_count,
    COALESCE(MIN(VendorID) <> MAX(VendorID), FALSE) AS diff_vendor,
    COALESCE(MIN(fare_amount) <> MAX(fare_amount), FALSE) AS diff_fare,
    COALESCE(MIN(total_amount) <> MAX(total_amount), FALSE) AS diff_total
FROM yellow_candidates_raw
GROUP BY
    tpep_pickup_datetime,
    tpep_dropoff_datetime,
    PULocationID,
    DOLocationID;

-- 1.3 Candidate group identification (top 20 largest groups)
SELECT
    tpep_pickup_datetime,
    tpep_dropoff_datetime,
    PULocationID,
    DOLocationID,
    record_count,
    diff_vendor,
    diff_fare,
    diff_total
FROM yellow_initial_groups
ORDER BY record_count DESC
LIMIT 20;

-- 1.4 Candidate group summary
SELECT
    COUNT(*) AS candidate_groups,
    SUM(record_count) AS records_in_candidate_groups,
    SUM(record_count - 1) AS excess_candidate_records,
    MAX(record_count) AS maximum_group_size,
    COUNT(*) FILTER (WHERE diff_vendor) AS groups_with_different_vendors,
    COUNT(*) FILTER (WHERE diff_fare) AS groups_with_different_fares,
    COUNT(*) FILTER (WHERE diff_total) AS groups_with_different_total_amounts
FROM yellow_initial_groups;

-- 1.5 Candidate group classification
SELECT
    CASE
        WHEN diff_vendor THEN 'Different Vendors'
        WHEN diff_fare AND diff_total THEN 'Different Fares and Total Amounts'
        WHEN diff_fare THEN 'Different Fares'
        WHEN diff_total THEN 'Different Total Amounts'
        ELSE 'No Differences in Non-NULL Compared Values'
    END AS comparison_category,
    COUNT(*) AS group_count
FROM yellow_initial_groups
GROUP BY comparison_category
ORDER BY group_count DESC;

-- 1.6 Exact vs. non-identical reconciliation
WITH distinct_records AS (
    SELECT
        *,
        COUNT(*) AS copies_of_record
    FROM yellow_candidates_raw
    GROUP BY ALL
),
candidate_groups AS (
    SELECT
        tpep_pickup_datetime,
        tpep_dropoff_datetime,
        PULocationID,
        DOLocationID,
        SUM(copies_of_record) AS record_count,
        COUNT(*) AS distinct_records
    FROM distinct_records
    GROUP BY
        tpep_pickup_datetime,
        tpep_dropoff_datetime,
        PULocationID,
        DOLocationID
)
SELECT
    COUNT(*) AS candidate_groups,
    COUNT(*) FILTER (WHERE distinct_records = 1) AS groups_with_only_exact_duplicates,
    COUNT(*) FILTER (WHERE distinct_records > 1) AS groups_with_non_identical_records,
    SUM(record_count) FILTER (WHERE distinct_records = 1) AS records_in_exact_only_groups,
    SUM(record_count) FILTER (WHERE distinct_records > 1) AS records_in_non_identical_groups,
    SUM(record_count - distinct_records) AS excess_exact_duplicate_records
FROM candidate_groups;

-- 1.7 Candidate record inspection (refined key sample)
SELECT
    tpep_pickup_datetime,
    tpep_dropoff_datetime,
    PULocationID,
    DOLocationID,
    VendorID,
    passenger_count,
    trip_distance,
    RatecodeID,
    store_and_fwd_flag,
    payment_type,
    fare_amount,
    extra,
    mta_tax,
    tip_amount,
    tolls_amount,
    improvement_surcharge,
    total_amount,
    congestion_surcharge,
    Airport_fee
FROM yellow_candidates_raw
QUALIFY COUNT(*) OVER (
    PARTITION BY
        tpep_pickup_datetime,
        tpep_dropoff_datetime,
        PULocationID,
        DOLocationID,
        trip_distance
) > 1
ORDER BY
    tpep_pickup_datetime,
    tpep_dropoff_datetime
LIMIT 20;

-- 1.8 Refined key summary, attribute differences, and NULL analysis
WITH refined_groups AS (
    SELECT
        tpep_pickup_datetime,
        tpep_dropoff_datetime,
        PULocationID,
        DOLocationID,
        trip_distance,
        COUNT(*) AS record_count,

        -- Operational attribute differences (non-NULL values)
        COALESCE(MIN(passenger_count) <> MAX(passenger_count), FALSE) AS diff_passenger_count,
        COALESCE(MIN(RatecodeID) <> MAX(RatecodeID), FALSE) AS diff_ratecode,
        COALESCE(MIN(payment_type) <> MAX(payment_type), FALSE) AS diff_payment_type,

        -- Financial attribute differences (non-NULL values)
        COALESCE(MIN(fare_amount) <> MAX(fare_amount), FALSE) AS diff_fare_amount,
        COALESCE(MIN(extra) <> MAX(extra), FALSE) AS diff_extra,
        COALESCE(MIN(mta_tax) <> MAX(mta_tax), FALSE) AS diff_mta_tax,
        COALESCE(MIN(tip_amount) <> MAX(tip_amount), FALSE) AS diff_tip_amount,
        COALESCE(MIN(tolls_amount) <> MAX(tolls_amount), FALSE) AS diff_tolls_amount,
        COALESCE(MIN(improvement_surcharge) <> MAX(improvement_surcharge), FALSE) AS diff_improvement_surcharge,
        COALESCE(MIN(total_amount) <> MAX(total_amount), FALSE) AS diff_total_amount,
        COALESCE(MIN(congestion_surcharge) <> MAX(congestion_surcharge), FALSE) AS diff_congestion_surcharge,
        COALESCE(MIN(Airport_fee) <> MAX(Airport_fee), FALSE) AS diff_airport_fee,

        COUNT(*) FILTER (WHERE fare_amount < 0 OR total_amount < 0) AS negative_amount_records,

        -- NULL counts
        COUNT(*) FILTER (WHERE passenger_count IS NULL) AS null_passenger_count,
        COUNT(*) FILTER (WHERE RatecodeID IS NULL) AS null_ratecode,
        COUNT(*) FILTER (WHERE payment_type IS NULL) AS null_payment_type,
        COUNT(*) FILTER (WHERE fare_amount IS NULL) AS null_fare_amount,
        COUNT(*) FILTER (WHERE extra IS NULL) AS null_extra,
        COUNT(*) FILTER (WHERE mta_tax IS NULL) AS null_mta_tax,
        COUNT(*) FILTER (WHERE tip_amount IS NULL) AS null_tip_amount,
        COUNT(*) FILTER (WHERE tolls_amount IS NULL) AS null_tolls_amount,
        COUNT(*) FILTER (WHERE improvement_surcharge IS NULL) AS null_improvement_surcharge,
        COUNT(*) FILTER (WHERE total_amount IS NULL) AS null_total_amount,
        COUNT(*) FILTER (WHERE congestion_surcharge IS NULL) AS null_congestion_surcharge,
        COUNT(*) FILTER (WHERE Airport_fee IS NULL) AS null_airport_fee
    FROM yellow_candidates_raw
    GROUP BY
        tpep_pickup_datetime,
        tpep_dropoff_datetime,
        PULocationID,
        DOLocationID,
        trip_distance
    HAVING COUNT(*) > 1
)
SELECT
    -- Refined key summary
    COUNT(*) AS candidate_groups,
    SUM(record_count) AS records_in_candidate_groups,
    SUM(record_count - 1) AS excess_candidate_records,
    MAX(record_count) AS maximum_group_size,

    -- Operational & financial differences
    COUNT(*) FILTER (
        WHERE diff_passenger_count OR diff_ratecode OR diff_payment_type
    ) AS groups_with_operational_differences,
    COUNT(*) FILTER (
        WHERE diff_fare_amount OR diff_extra OR diff_mta_tax
           OR diff_tip_amount OR diff_tolls_amount
           OR diff_improvement_surcharge OR diff_total_amount
           OR diff_congestion_surcharge OR diff_airport_fee
    ) AS groups_with_financial_differences,
    COUNT(*) FILTER (
        WHERE negative_amount_records > 0
    ) AS groups_with_negative_amount_records,

    -- Operational NULL differences
    COUNT(*) FILTER (
        WHERE (null_passenger_count > 0 AND null_passenger_count < record_count)
           OR (null_ratecode > 0 AND null_ratecode < record_count)
           OR (null_payment_type > 0 AND null_payment_type < record_count)
    ) AS groups_with_operational_null_differences,
    COUNT(*) FILTER (
        WHERE null_passenger_count > 0 AND null_passenger_count < record_count
    ) AS groups_with_passenger_count_null_difference,
    COUNT(*) FILTER (
        WHERE null_ratecode > 0 AND null_ratecode < record_count
    ) AS groups_with_ratecode_null_difference,
    COUNT(*) FILTER (
        WHERE null_payment_type > 0 AND null_payment_type < record_count
    ) AS groups_with_payment_type_null_difference,

    -- Financial NULL differences
    COUNT(*) FILTER (
        WHERE (null_fare_amount > 0 AND null_fare_amount < record_count)
           OR (null_extra > 0 AND null_extra < record_count)
           OR (null_mta_tax > 0 AND null_mta_tax < record_count)
           OR (null_tip_amount > 0 AND null_tip_amount < record_count)
           OR (null_tolls_amount > 0 AND null_tolls_amount < record_count)
           OR (null_improvement_surcharge > 0 AND null_improvement_surcharge < record_count)
           OR (null_total_amount > 0 AND null_total_amount < record_count)
           OR (null_congestion_surcharge > 0 AND null_congestion_surcharge < record_count)
           OR (null_airport_fee > 0 AND null_airport_fee < record_count)
    ) AS groups_with_financial_null_differences,
    COUNT(*) FILTER (
        WHERE null_fare_amount > 0 AND null_fare_amount < record_count
    ) AS groups_with_fare_amount_null_difference,
    COUNT(*) FILTER (
        WHERE null_extra > 0 AND null_extra < record_count
    ) AS groups_with_extra_null_difference,
    COUNT(*) FILTER (
        WHERE null_mta_tax > 0 AND null_mta_tax < record_count
    ) AS groups_with_mta_tax_null_difference,
    COUNT(*) FILTER (
        WHERE null_tip_amount > 0 AND null_tip_amount < record_count
    ) AS groups_with_tip_amount_null_difference,
    COUNT(*) FILTER (
        WHERE null_tolls_amount > 0 AND null_tolls_amount < record_count
    ) AS groups_with_tolls_amount_null_difference,
    COUNT(*) FILTER (
        WHERE null_improvement_surcharge > 0 AND null_improvement_surcharge < record_count
    ) AS groups_with_improvement_surcharge_null_difference,
    COUNT(*) FILTER (
        WHERE null_total_amount > 0 AND null_total_amount < record_count
    ) AS groups_with_total_amount_null_difference,
    COUNT(*) FILTER (
        WHERE null_congestion_surcharge > 0 AND null_congestion_surcharge < record_count
    ) AS groups_with_congestion_surcharge_null_difference,
    COUNT(*) FILTER (
        WHERE null_airport_fee > 0 AND null_airport_fee < record_count
    ) AS groups_with_airport_fee_null_difference
FROM refined_groups;

-- 1.9 Cleanup temporary tables before processing the next dataset
DROP TABLE IF EXISTS yellow_initial_groups;
DROP TABLE IF EXISTS yellow_candidates_raw;

-- =========================================================
-- 2. GREEN TAXI: POTENTIAL DUPLICATE ANALYSIS
-- =========================================================

-- 2.1 Materialize candidate rows (single scan)
CREATE OR REPLACE TEMP TABLE green_candidates_raw AS
SELECT *
FROM main.green_taxi_raw
QUALIFY COUNT(*) OVER (
    PARTITION BY
        lpep_pickup_datetime,
        lpep_dropoff_datetime,
        PULocationID,
        DOLocationID
) > 1;

-- 2.2 Initial candidate group aggregation
CREATE OR REPLACE TEMP TABLE green_initial_groups AS
SELECT
    lpep_pickup_datetime,
    lpep_dropoff_datetime,
    PULocationID,
    DOLocationID,
    COUNT(*) AS record_count,
    COALESCE(MIN(VendorID) <> MAX(VendorID), FALSE) AS diff_vendor,
    COALESCE(MIN(fare_amount) <> MAX(fare_amount), FALSE) AS diff_fare,
    COALESCE(MIN(total_amount) <> MAX(total_amount), FALSE) AS diff_total
FROM green_candidates_raw
GROUP BY
    lpep_pickup_datetime,
    lpep_dropoff_datetime,
    PULocationID,
    DOLocationID;

-- 2.3 Candidate group identification (top 20 largest groups)
SELECT
    lpep_pickup_datetime,
    lpep_dropoff_datetime,
    PULocationID,
    DOLocationID,
    record_count,
    diff_vendor,
    diff_fare,
    diff_total
FROM green_initial_groups
ORDER BY record_count DESC
LIMIT 20;

-- 2.4 Candidate group summary
SELECT
    COUNT(*) AS candidate_groups,
    SUM(record_count) AS records_in_candidate_groups,
    SUM(record_count - 1) AS excess_candidate_records,
    MAX(record_count) AS maximum_group_size,
    COUNT(*) FILTER (WHERE diff_vendor) AS groups_with_different_vendors,
    COUNT(*) FILTER (WHERE diff_fare) AS groups_with_different_fares,
    COUNT(*) FILTER (WHERE diff_total) AS groups_with_different_total_amounts
FROM green_initial_groups;

-- 2.5 Candidate group classification
SELECT
    CASE
        WHEN diff_vendor THEN 'Different Vendors'
        WHEN diff_fare AND diff_total THEN 'Different Fares and Total Amounts'
        WHEN diff_fare THEN 'Different Fares'
        WHEN diff_total THEN 'Different Total Amounts'
        ELSE 'No Differences in Non-NULL Compared Values'
    END AS comparison_category,
    COUNT(*) AS group_count
FROM green_initial_groups
GROUP BY comparison_category
ORDER BY group_count DESC;

-- 2.6 Exact vs. non-identical reconciliation
WITH distinct_records AS (
    SELECT
        *,
        COUNT(*) AS copies_of_record
    FROM green_candidates_raw
    GROUP BY ALL
),
candidate_groups AS (
    SELECT
        lpep_pickup_datetime,
        lpep_dropoff_datetime,
        PULocationID,
        DOLocationID,
        SUM(copies_of_record) AS record_count,
        COUNT(*) AS distinct_records
    FROM distinct_records
    GROUP BY
        lpep_pickup_datetime,
        lpep_dropoff_datetime,
        PULocationID,
        DOLocationID
)
SELECT
    COUNT(*) AS candidate_groups,
    COUNT(*) FILTER (WHERE distinct_records = 1) AS groups_with_only_exact_duplicates,
    COUNT(*) FILTER (WHERE distinct_records > 1) AS groups_with_non_identical_records,
    SUM(record_count) FILTER (WHERE distinct_records = 1) AS records_in_exact_only_groups,
    SUM(record_count) FILTER (WHERE distinct_records > 1) AS records_in_non_identical_groups,
    SUM(record_count - distinct_records) AS excess_exact_duplicate_records
FROM candidate_groups;

-- 2.7 Candidate record inspection (refined key sample)
SELECT
    lpep_pickup_datetime,
    lpep_dropoff_datetime,
    PULocationID,
    DOLocationID,
    VendorID,
    passenger_count,
    trip_distance,
    RatecodeID,
    store_and_fwd_flag,
    payment_type,
    trip_type,
    fare_amount,
    extra,
    mta_tax,
    tip_amount,
    tolls_amount,
    ehail_fee,
    improvement_surcharge,
    total_amount,
    congestion_surcharge
FROM green_candidates_raw
QUALIFY COUNT(*) OVER (
    PARTITION BY
        lpep_pickup_datetime,
        lpep_dropoff_datetime,
        PULocationID,
        DOLocationID,
        trip_distance
) > 1
ORDER BY
    lpep_pickup_datetime,
    lpep_dropoff_datetime
LIMIT 20;

-- 2.8 Refined key summary, attribute differences, and NULL analysis
WITH refined_groups AS (
    SELECT
        lpep_pickup_datetime,
        lpep_dropoff_datetime,
        PULocationID,
        DOLocationID,
        trip_distance,
        COUNT(*) AS record_count,

        -- Operational attribute differences (non-NULL values)
        COALESCE(MIN(passenger_count) <> MAX(passenger_count), FALSE) AS diff_passenger_count,
        COALESCE(MIN(RatecodeID) <> MAX(RatecodeID), FALSE) AS diff_ratecode,
        COALESCE(MIN(payment_type) <> MAX(payment_type), FALSE) AS diff_payment_type,
        COALESCE(MIN(trip_type) <> MAX(trip_type), FALSE) AS diff_trip_type,

        -- Financial attribute differences (non-NULL values)
        COALESCE(MIN(fare_amount) <> MAX(fare_amount), FALSE) AS diff_fare_amount,
        COALESCE(MIN(extra) <> MAX(extra), FALSE) AS diff_extra,
        COALESCE(MIN(mta_tax) <> MAX(mta_tax), FALSE) AS diff_mta_tax,
        COALESCE(MIN(tip_amount) <> MAX(tip_amount), FALSE) AS diff_tip_amount,
        COALESCE(MIN(tolls_amount) <> MAX(tolls_amount), FALSE) AS diff_tolls_amount,
        COALESCE(MIN(ehail_fee) <> MAX(ehail_fee), FALSE) AS diff_ehail_fee,
        COALESCE(MIN(improvement_surcharge) <> MAX(improvement_surcharge), FALSE) AS diff_improvement_surcharge,
        COALESCE(MIN(total_amount) <> MAX(total_amount), FALSE) AS diff_total_amount,
        COALESCE(MIN(congestion_surcharge) <> MAX(congestion_surcharge), FALSE) AS diff_congestion_surcharge,

        COUNT(*) FILTER (WHERE fare_amount < 0 OR total_amount < 0) AS negative_amount_records,

        -- NULL counts
        COUNT(*) FILTER (WHERE passenger_count IS NULL) AS null_passenger_count,
        COUNT(*) FILTER (WHERE RatecodeID IS NULL) AS null_ratecode,
        COUNT(*) FILTER (WHERE payment_type IS NULL) AS null_payment_type,
        COUNT(*) FILTER (WHERE trip_type IS NULL) AS null_trip_type,
        COUNT(*) FILTER (WHERE fare_amount IS NULL) AS null_fare_amount,
        COUNT(*) FILTER (WHERE extra IS NULL) AS null_extra,
        COUNT(*) FILTER (WHERE mta_tax IS NULL) AS null_mta_tax,
        COUNT(*) FILTER (WHERE tip_amount IS NULL) AS null_tip_amount,
        COUNT(*) FILTER (WHERE tolls_amount IS NULL) AS null_tolls_amount,
        COUNT(*) FILTER (WHERE ehail_fee IS NULL) AS null_ehail_fee,
        COUNT(*) FILTER (WHERE improvement_surcharge IS NULL) AS null_improvement_surcharge,
        COUNT(*) FILTER (WHERE total_amount IS NULL) AS null_total_amount,
        COUNT(*) FILTER (WHERE congestion_surcharge IS NULL) AS null_congestion_surcharge
    FROM green_candidates_raw
    GROUP BY
        lpep_pickup_datetime,
        lpep_dropoff_datetime,
        PULocationID,
        DOLocationID,
        trip_distance
    HAVING COUNT(*) > 1
)
SELECT
    -- Refined key summary
    COUNT(*) AS candidate_groups,
    SUM(record_count) AS records_in_candidate_groups,
    SUM(record_count - 1) AS excess_candidate_records,
    MAX(record_count) AS maximum_group_size,

    -- Operational & financial differences
    COUNT(*) FILTER (
        WHERE diff_passenger_count OR diff_ratecode OR diff_payment_type OR diff_trip_type
    ) AS groups_with_operational_differences,
    COUNT(*) FILTER (
        WHERE diff_fare_amount OR diff_extra OR diff_mta_tax
           OR diff_tip_amount OR diff_tolls_amount OR diff_ehail_fee
           OR diff_improvement_surcharge OR diff_total_amount
           OR diff_congestion_surcharge
    ) AS groups_with_financial_differences,
    COUNT(*) FILTER (
        WHERE negative_amount_records > 0
    ) AS groups_with_negative_amount_records,

    -- Operational NULL differences
    COUNT(*) FILTER (
        WHERE (null_passenger_count > 0 AND null_passenger_count < record_count)
           OR (null_ratecode > 0 AND null_ratecode < record_count)
           OR (null_payment_type > 0 AND null_payment_type < record_count)
           OR (null_trip_type > 0 AND null_trip_type < record_count)
    ) AS groups_with_operational_null_differences,
    COUNT(*) FILTER (
        WHERE null_passenger_count > 0 AND null_passenger_count < record_count
    ) AS groups_with_passenger_count_null_difference,
    COUNT(*) FILTER (
        WHERE null_ratecode > 0 AND null_ratecode < record_count
    ) AS groups_with_ratecode_null_difference,
    COUNT(*) FILTER (
        WHERE null_payment_type > 0 AND null_payment_type < record_count
    ) AS groups_with_payment_type_null_difference,
    COUNT(*) FILTER (
        WHERE null_trip_type > 0 AND null_trip_type < record_count
    ) AS groups_with_trip_type_null_difference,

    -- Financial NULL differences
    COUNT(*) FILTER (
        WHERE (null_fare_amount > 0 AND null_fare_amount < record_count)
           OR (null_extra > 0 AND null_extra < record_count)
           OR (null_mta_tax > 0 AND null_mta_tax < record_count)
           OR (null_tip_amount > 0 AND null_tip_amount < record_count)
           OR (null_tolls_amount > 0 AND null_tolls_amount < record_count)
           OR (null_ehail_fee > 0 AND null_ehail_fee < record_count)
           OR (null_improvement_surcharge > 0 AND null_improvement_surcharge < record_count)
           OR (null_total_amount > 0 AND null_total_amount < record_count)
           OR (null_congestion_surcharge > 0 AND null_congestion_surcharge < record_count)
    ) AS groups_with_financial_null_differences,
    COUNT(*) FILTER (
        WHERE null_fare_amount > 0 AND null_fare_amount < record_count
    ) AS groups_with_fare_amount_null_difference,
    COUNT(*) FILTER (
        WHERE null_extra > 0 AND null_extra < record_count
    ) AS groups_with_extra_null_difference,
    COUNT(*) FILTER (
        WHERE null_mta_tax > 0 AND null_mta_tax < record_count
    ) AS groups_with_mta_tax_null_difference,
    COUNT(*) FILTER (
        WHERE null_tip_amount > 0 AND null_tip_amount < record_count
    ) AS groups_with_tip_amount_null_difference,
    COUNT(*) FILTER (
        WHERE null_tolls_amount > 0 AND null_tolls_amount < record_count
    ) AS groups_with_tolls_amount_null_difference,
    COUNT(*) FILTER (
        WHERE null_ehail_fee > 0 AND null_ehail_fee < record_count
    ) AS groups_with_ehail_fee_null_difference,
    COUNT(*) FILTER (
        WHERE null_improvement_surcharge > 0 AND null_improvement_surcharge < record_count
    ) AS groups_with_improvement_surcharge_null_difference,
    COUNT(*) FILTER (
        WHERE null_total_amount > 0 AND null_total_amount < record_count
    ) AS groups_with_total_amount_null_difference,
    COUNT(*) FILTER (
        WHERE null_congestion_surcharge > 0 AND null_congestion_surcharge < record_count
    ) AS groups_with_congestion_surcharge_null_difference
FROM refined_groups;

-- 2.9 Cleanup temporary tables before processing the next dataset
DROP TABLE IF EXISTS green_initial_groups;
DROP TABLE IF EXISTS green_candidates_raw;

-- =========================================================
-- 3. FOR-HIRE VEHICLE (FHV): POTENTIAL DUPLICATE ANALYSIS
-- =========================================================

-- 3.1 Materialize candidate rows (single scan)
CREATE OR REPLACE TEMP TABLE fhv_candidates_raw AS
SELECT *
FROM main.for_hire_vehicle_raw
QUALIFY COUNT(*) OVER (
    PARTITION BY
        pickup_datetime,
        dropOff_datetime,
        PUlocationID,
        DOlocationID
) > 1;

-- 3.2 Initial candidate group aggregation
CREATE OR REPLACE TEMP TABLE fhv_initial_groups AS
SELECT
    pickup_datetime,
    dropOff_datetime,
    PUlocationID,
    DOlocationID,
    COUNT(*) AS record_count,
    COALESCE(MIN(dispatching_base_num) <> MAX(dispatching_base_num), FALSE) AS diff_dispatching_base,
    COALESCE(MIN(Affiliated_base_number) <> MAX(Affiliated_base_number), FALSE) AS diff_affiliated_base,
    COALESCE(MIN(SR_Flag) <> MAX(SR_Flag), FALSE) AS diff_sr_flag,
    COUNT(*) FILTER (WHERE dispatching_base_num IS NULL) AS null_dispatching_base,
    COUNT(*) FILTER (WHERE Affiliated_base_number IS NULL) AS null_affiliated_base,
    COUNT(*) FILTER (WHERE SR_Flag IS NULL) AS null_sr_flag
FROM fhv_candidates_raw
GROUP BY
    pickup_datetime,
    dropOff_datetime,
    PUlocationID,
    DOlocationID;

-- 3.3 Candidate group identification (top 20 largest groups)
SELECT
    pickup_datetime,
    dropOff_datetime,
    PUlocationID,
    DOlocationID,
    record_count,
    diff_dispatching_base,
    diff_affiliated_base,
    diff_sr_flag
FROM fhv_initial_groups
ORDER BY record_count DESC
LIMIT 20;

-- 3.4 Candidate group summary and NULL analysis
SELECT
    COUNT(*) AS candidate_groups,
    SUM(record_count) AS records_in_candidate_groups,
    SUM(record_count - 1) AS excess_candidate_records,
    MAX(record_count) AS maximum_group_size,
    COUNT(*) FILTER (WHERE diff_dispatching_base) AS groups_with_different_dispatching_bases,
    COUNT(*) FILTER (WHERE diff_affiliated_base) AS groups_with_different_affiliated_bases,
    COUNT(*) FILTER (WHERE diff_sr_flag) AS groups_with_different_sr_flags,
    COUNT(*) FILTER (
        WHERE null_dispatching_base > 0 AND null_dispatching_base < record_count
    ) AS groups_with_dispatching_base_null_difference,
    COUNT(*) FILTER (
        WHERE null_affiliated_base > 0 AND null_affiliated_base < record_count
    ) AS groups_with_affiliated_base_null_difference,
    COUNT(*) FILTER (
        WHERE null_sr_flag > 0 AND null_sr_flag < record_count
    ) AS groups_with_sr_flag_null_difference
FROM fhv_initial_groups;

-- 3.5 Exact vs. non-identical reconciliation
WITH distinct_records AS (
    SELECT
        *,
        COUNT(*) AS copies_of_record
    FROM fhv_candidates_raw
    GROUP BY ALL
),
candidate_groups AS (
    SELECT
        pickup_datetime,
        dropOff_datetime,
        PUlocationID,
        DOlocationID,
        SUM(copies_of_record) AS record_count,
        COUNT(*) AS distinct_records
    FROM distinct_records
    GROUP BY
        pickup_datetime,
        dropOff_datetime,
        PUlocationID,
        DOlocationID
)
SELECT
    COUNT(*) AS candidate_groups,
    COUNT(*) FILTER (WHERE distinct_records = 1) AS groups_with_only_exact_duplicates,
    COUNT(*) FILTER (WHERE distinct_records > 1) AS groups_with_non_identical_records,
    SUM(record_count) FILTER (WHERE distinct_records = 1) AS records_in_exact_only_groups,
    SUM(record_count) FILTER (WHERE distinct_records > 1) AS records_in_non_identical_groups,
    SUM(record_count - distinct_records) AS excess_exact_duplicate_records
FROM candidate_groups;

-- 3.6 Refined key check (including dispatching_base_num)
SELECT
    COUNT(*) AS candidate_groups_with_base,
    COALESCE(SUM(record_count), 0) AS records_in_candidate_groups_with_base,
    COALESCE(SUM(record_count - 1), 0) AS excess_candidate_records_with_base
FROM (
    SELECT COUNT(*) AS record_count
    FROM fhv_candidates_raw
    GROUP BY
        pickup_datetime,
        dropOff_datetime,
        PUlocationID,
        DOlocationID,
        dispatching_base_num
    HAVING COUNT(*) > 1
);

-- 3.7 Cleanup temporary tables before processing the next dataset
DROP TABLE IF EXISTS fhv_initial_groups;
DROP TABLE IF EXISTS fhv_candidates_raw;

-- =========================================================
-- 4. HIGH-VOLUME FOR-HIRE VEHICLE (HVFHV): POTENTIAL DUPLICATE ANALYSIS
-- =========================================================

-- 4.1 Materialize candidate rows (single scan)
CREATE OR REPLACE TEMP TABLE fhvhv_candidates_raw AS
SELECT *
FROM main.high_volume_for_hire_vehicle_raw
QUALIFY COUNT(*) OVER (
    PARTITION BY
        pickup_datetime,
        dropoff_datetime,
        PULocationID,
        DOLocationID
) > 1;

-- 4.2 Initial candidate group aggregation
CREATE OR REPLACE TEMP TABLE fhvhv_initial_groups AS
SELECT
    pickup_datetime,
    dropoff_datetime,
    PULocationID,
    DOLocationID,
    COUNT(*) AS record_count,
    COALESCE(MIN(hvfhs_license_num) <> MAX(hvfhs_license_num), FALSE) AS diff_license,
    COALESCE(MIN(base_passenger_fare) <> MAX(base_passenger_fare), FALSE) AS diff_base_fare,
    COALESCE(MIN(driver_pay) <> MAX(driver_pay), FALSE) AS diff_driver_pay
FROM fhvhv_candidates_raw
GROUP BY
    pickup_datetime,
    dropoff_datetime,
    PULocationID,
    DOLocationID;

-- 4.3 Candidate group identification (top 20 largest groups)
SELECT
    pickup_datetime,
    dropoff_datetime,
    PULocationID,
    DOLocationID,
    record_count,
    diff_license,
    diff_base_fare,
    diff_driver_pay
FROM fhvhv_initial_groups
ORDER BY record_count DESC
LIMIT 20;

-- 4.4 Candidate group summary
SELECT
    COUNT(*) AS candidate_groups,
    SUM(record_count) AS records_in_candidate_groups,
    SUM(record_count - 1) AS excess_candidate_records,
    MAX(record_count) AS maximum_group_size,
    COUNT(*) FILTER (WHERE diff_license) AS groups_with_different_licenses,
    COUNT(*) FILTER (WHERE diff_base_fare) AS groups_with_different_base_fares,
    COUNT(*) FILTER (WHERE diff_driver_pay) AS groups_with_different_driver_pays
FROM fhvhv_initial_groups;

-- 4.5 Exact vs. non-identical reconciliation
WITH distinct_records AS (
    SELECT
        *,
        COUNT(*) AS copies_of_record
    FROM fhvhv_candidates_raw
    GROUP BY ALL
),
candidate_groups AS (
    SELECT
        pickup_datetime,
        dropoff_datetime,
        PULocationID,
        DOLocationID,
        SUM(copies_of_record) AS record_count,
        COUNT(*) AS distinct_records
    FROM distinct_records
    GROUP BY
        pickup_datetime,
        dropoff_datetime,
        PULocationID,
        DOLocationID
)
SELECT
    COUNT(*) AS candidate_groups,
    COUNT(*) FILTER (WHERE distinct_records = 1) AS groups_with_only_exact_duplicates,
    COUNT(*) FILTER (WHERE distinct_records > 1) AS groups_with_non_identical_records,
    SUM(record_count) FILTER (WHERE distinct_records = 1) AS records_in_exact_only_groups,
    SUM(record_count) FILTER (WHERE distinct_records > 1) AS records_in_non_identical_groups,
    SUM(record_count - distinct_records) AS excess_exact_duplicate_records
FROM candidate_groups;

-- 4.6 Refined key check (including request_datetime)
SELECT
    COUNT(*) AS candidate_groups_with_request_time,
    COALESCE(SUM(record_count), 0) AS records_in_candidate_groups_with_request_time,
    COALESCE(SUM(record_count - 1), 0) AS excess_candidate_records_with_request_time
FROM (
    SELECT COUNT(*) AS record_count
    FROM fhvhv_candidates_raw
    GROUP BY
        request_datetime,
        pickup_datetime,
        dropoff_datetime,
        PULocationID,
        DOLocationID
    HAVING COUNT(*) > 1
);

-- 4.7 Cleanup temporary tables
DROP TABLE IF EXISTS fhvhv_initial_groups;
DROP TABLE IF EXISTS fhvhv_candidates_raw;