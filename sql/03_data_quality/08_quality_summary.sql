/*
=================================================================
 PROJECT: NYC-Mobility-Analytics
 PHASE:   03 - DATA QUALITY
 SCRIPT:  08_quality_summary.sql
 ENGINE:  DuckDB

 DESCRIPTION:
 Consolidates key data quality indicators identified across the
 profiling and validation phase into a single structured summary
 for the Yellow Taxi, Green Taxi, FHV, and HVFHV datasets.

 SCOPE:
 - Summarizes selected temporal, physical, financial, spatial,
   and completeness indicators.
 - Quantifies affected record counts and percentages.
 - Classifies indicators as CLEAR or REVIEW.
 - Provides a dataset-level overview of quality findings.

 NOTES:
 - REVIEW does not necessarily mean INVALID.
 - Some indicators represent unusual but potentially legitimate
   business scenarios.
 - Flagged records may overlap across different indicators.
 - The summary supports further investigation and does not
   establish final data-cleaning decisions.

 EXECUTION:
 ./run.sh sql/03_data_quality/08_quality_summary.sql
=================================================================
*/

-- =========================================================
-- 1. QUALITY SUMMARY TABLE GENERATION (SINGLE-PASS PER DATASET)
-- =========================================================

-- 1.1 Materialize consolidated quality indicators into temp table
CREATE OR REPLACE TEMP TABLE temp_data_quality_summary AS
WITH single_pass_counts AS (
    -- Yellow Taxi (1 scan)
    SELECT
        'Yellow Taxi' AS dataset,
        COUNT(*) AS total_records,
        COUNT(*) FILTER (
            WHERE tpep_dropoff_datetime < tpep_pickup_datetime
        ) AS neg_dur,
        COUNT(*) FILTER (
            WHERE tpep_dropoff_datetime = tpep_pickup_datetime
        ) AS zero_dur,
        COUNT(*) FILTER (
            WHERE tpep_pickup_datetime IS NOT NULL
              AND YEAR(tpep_pickup_datetime) <> 2026
        ) AS outside_year,
        COUNT(*) FILTER (
            WHERE trip_distance > 0
              AND tpep_dropoff_datetime > tpep_pickup_datetime
              AND trip_distance / (DATE_DIFF('second', tpep_pickup_datetime, tpep_dropoff_datetime) / 3600.0) > 100
        ) AS speed_over_100,
        COUNT(*) FILTER (
            WHERE trip_distance = 0 AND fare_amount > 0
        ) AS zero_dist_pos_fare,
        CAST(NULL AS BIGINT) AS null_pu,
        CAST(NULL AS BIGINT) AS null_do,
        CAST(NULL AS BIGINT) AS dur_over_24h,
        CAST(NULL AS BIGINT) AS dropoff_after_2100,
        CAST(NULL AS BIGINT) AS null_on_scene,
        CAST(NULL AS BIGINT) AS scene_before_req,
        CAST(NULL AS BIGINT) AS pick_before_scene,
        CAST(NULL AS BIGINT) AS time_diff_over_60
    FROM main.yellow_taxi_raw

    UNION ALL

    -- Green Taxi (1 scan)
    SELECT
        'Green Taxi' AS dataset,
        COUNT(*) AS total_records,
        COUNT(*) FILTER (
            WHERE lpep_dropoff_datetime < lpep_pickup_datetime
        ) AS neg_dur,
        COUNT(*) FILTER (
            WHERE lpep_dropoff_datetime = lpep_pickup_datetime
        ) AS zero_dur,
        COUNT(*) FILTER (
            WHERE lpep_pickup_datetime IS NOT NULL
              AND YEAR(lpep_pickup_datetime) <> 2026
        ) AS outside_year,
        COUNT(*) FILTER (
            WHERE trip_distance > 0
              AND lpep_dropoff_datetime > lpep_pickup_datetime
              AND trip_distance / (DATE_DIFF('second', lpep_pickup_datetime, lpep_dropoff_datetime) / 3600.0) > 100
        ) AS speed_over_100,
        COUNT(*) FILTER (
            WHERE trip_distance = 0 AND fare_amount > 0
        ) AS zero_dist_pos_fare,
        CAST(NULL AS BIGINT) AS null_pu,
        CAST(NULL AS BIGINT) AS null_do,
        CAST(NULL AS BIGINT) AS dur_over_24h,
        CAST(NULL AS BIGINT) AS dropoff_after_2100,
        CAST(NULL AS BIGINT) AS null_on_scene,
        CAST(NULL AS BIGINT) AS scene_before_req,
        CAST(NULL AS BIGINT) AS pick_before_scene,
        CAST(NULL AS BIGINT) AS time_diff_over_60
    FROM main.green_taxi_raw

    UNION ALL

    -- For-Hire Vehicle (1 scan)
    SELECT
        'For-Hire Vehicle' AS dataset,
        COUNT(*) AS total_records,
        CAST(NULL AS BIGINT) AS neg_dur,
        CAST(NULL AS BIGINT) AS zero_dur,
        CAST(NULL AS BIGINT) AS outside_year,
        CAST(NULL AS BIGINT) AS speed_over_100,
        CAST(NULL AS BIGINT) AS zero_dist_pos_fare,
        COUNT(*) FILTER (
            WHERE PUlocationID IS NULL
        ) AS null_pu,
        COUNT(*) FILTER (
            WHERE DOlocationID IS NULL
        ) AS null_do,
        COUNT(*) FILTER (
            WHERE pickup_datetime IS NOT NULL
              AND dropoff_datetime IS NOT NULL
              AND DATE_DIFF('second', pickup_datetime, dropoff_datetime) > 86400
        ) AS dur_over_24h,
        COUNT(*) FILTER (
            WHERE dropoff_datetime >= TIMESTAMP '2100-01-01'
        ) AS dropoff_after_2100,
        CAST(NULL AS BIGINT) AS null_on_scene,
        CAST(NULL AS BIGINT) AS scene_before_req,
        CAST(NULL AS BIGINT) AS pick_before_scene,
        CAST(NULL AS BIGINT) AS time_diff_over_60
    FROM main.for_hire_vehicle_raw

    UNION ALL

    -- High-Volume For-Hire Vehicle (1 scan)
    SELECT
        'High-Volume For-Hire Vehicle' AS dataset,
        COUNT(*) AS total_records,
        CAST(NULL AS BIGINT) AS neg_dur,
        CAST(NULL AS BIGINT) AS zero_dur,
        CAST(NULL AS BIGINT) AS outside_year,
        COUNT(*) FILTER (
            WHERE trip_miles > 0
              AND dropoff_datetime > pickup_datetime
              AND trip_miles / (DATE_DIFF('second', pickup_datetime, dropoff_datetime) / 3600.0) > 100
        ) AS speed_over_100,
        COUNT(*) FILTER (
            WHERE trip_miles = 0 AND base_passenger_fare > 0
        ) AS zero_dist_pos_fare,
        CAST(NULL AS BIGINT) AS null_pu,
        CAST(NULL AS BIGINT) AS null_do,
        CAST(NULL AS BIGINT) AS dur_over_24h,
        CAST(NULL AS BIGINT) AS dropoff_after_2100,
        COUNT(*) FILTER (
            WHERE on_scene_datetime IS NULL
        ) AS null_on_scene,
        COUNT(*) FILTER (
            WHERE request_datetime IS NOT NULL
              AND on_scene_datetime IS NOT NULL
              AND on_scene_datetime < request_datetime
        ) AS scene_before_req,
        COUNT(*) FILTER (
            WHERE on_scene_datetime IS NOT NULL
              AND pickup_datetime IS NOT NULL
              AND pickup_datetime < on_scene_datetime
        ) AS pick_before_scene,
        COUNT(*) FILTER (
            WHERE pickup_datetime IS NOT NULL
              AND dropoff_datetime IS NOT NULL
              AND trip_time IS NOT NULL
              AND ABS(trip_time - DATE_DIFF('second', pickup_datetime, dropoff_datetime)) > 60
        ) AS time_diff_over_60
    FROM main.high_volume_for_hire_vehicle_raw
),

unpivoted_metrics AS (
    -- Transform wide counts into long format using UNPIVOT
    SELECT
        dataset,
        total_records,
        metric_key,
        affected_records
    FROM single_pass_counts
    UNPIVOT (
        affected_records FOR metric_key IN (
            neg_dur,
            zero_dur,
            outside_year,
            speed_over_100,
            zero_dist_pos_fare,
            null_pu,
            null_do,
            dur_over_24h,
            dropoff_after_2100,
            null_on_scene,
            scene_before_req,
            pick_before_scene,
            time_diff_over_60
        )
    )
),
metric_catalog AS (
    -- Metadata mapping for dimension, indicator name, and deterministic ordering
    SELECT *
    FROM (
        VALUES
            ('neg_dur', 'Temporal', 'Negative trip duration', 1),
            ('zero_dur', 'Temporal', 'Zero trip duration', 2),
            ('outside_year', 'Temporal', 'Pickup year outside 2026', 3),
            ('dur_over_24h', 'Temporal', 'Trip duration over 24 hours', 4),
            ('dropoff_after_2100', 'Temporal', 'Dropoff year >= 2100', 5),
            ('scene_before_req', 'Temporal', 'On-scene before request', 6),
            ('pick_before_scene', 'Temporal', 'Pickup before on-scene', 7),
            ('time_diff_over_60', 'Consistency', 'Reported vs timestamp duration > 60s', 8),
            ('speed_over_100', 'Consistency', 'Implied speed > 100 mph', 9),
            ('zero_dist_pos_fare', 'Consistency', 'Zero distance with positive fare', 10),
            ('null_pu', 'Completeness', 'NULL pickup location ID', 11),
            ('null_do', 'Completeness', 'NULL dropoff location ID', 12),
            ('null_on_scene', 'Completeness', 'NULL on_scene_datetime', 13)
    ) AS t(metric_key, quality_dimension, indicator_name, indicator_order)
)
SELECT
    CASE u.dataset
        WHEN 'Yellow Taxi' THEN 1
        WHEN 'Green Taxi' THEN 2
        WHEN 'For-Hire Vehicle' THEN 3
        WHEN 'High-Volume For-Hire Vehicle' THEN 4
    END AS dataset_order,
    c.indicator_order,
    u.dataset,
    c.quality_dimension,
    c.indicator_name,
    u.total_records,
    u.affected_records,
    ROUND(u.affected_records * 100.0 / u.total_records, 4) AS affected_percentage,
    CASE
        WHEN u.affected_records = 0 THEN 'CLEAR'
        ELSE 'REVIEW'
    END AS status
FROM unpivoted_metrics AS u
INNER JOIN metric_catalog AS c
    ON u.metric_key = c.metric_key;

-- =========================================================
-- 2. DETAILED QUALITY SUMMARY REPORT
-- =========================================================

-- 2.1 Indicator-level breakdown across all datasets
SELECT
    dataset,
    quality_dimension,
    indicator_name,
    total_records,
    affected_records,
    affected_percentage,
    status
FROM temp_data_quality_summary
ORDER BY
    dataset_order,
    indicator_order;

-- =========================================================
-- 3. DATASET-LEVEL QUALITY OVERVIEW
-- =========================================================

-- 3.1 Summary of CLEAR vs. REVIEW indicators per dataset
SELECT
    dataset,
    MAX(total_records) AS total_records,
    COUNT(*) AS total_indicators_evaluated,
    COUNT(*) FILTER (WHERE status = 'CLEAR') AS clear_indicators,
    COUNT(*) FILTER (WHERE status = 'REVIEW') AS review_indicators,
    MAX(affected_percentage) AS max_indicator_affected_percentage
FROM temp_data_quality_summary
GROUP BY
    dataset_order,
    dataset
ORDER BY dataset_order;

-- =========================================================
-- 4. RUNTIME ENVIRONMENT CLEANUP
-- =========================================================

-- 4.1 Remove temporary table after completing quality summary
DROP TABLE IF EXISTS temp_data_quality_summary;