/*
=================================================================
 PROJECT: NYC-Mobility-Analytics
 PHASE:   02 - DATA PROFILING
 SCRIPT:  01_dataset_overview.sql
 ENGINE:  DuckDB

 DESCRIPTION:
 Analyzes the total number of records and relative volume
 distribution across each raw dataset.

 EXECUTION:
 ./run.sh sql/02_data_profiling/01_dataset_overview.sql
=================================================================
*/

-- =========================================================
-- 1. DATASET RECORD COUNT & VOLUME DISTRIBUTION
-- =========================================================

-- 1.1 Row count comparison across raw views
WITH dataset_counts AS (
    SELECT
        'Yellow Taxi' AS dataset,
        COUNT(*) AS total_records
    FROM yellow_taxi_raw

    UNION ALL

    SELECT
        'Green Taxi' AS dataset,
        COUNT(*) AS total_records
    FROM green_taxi_raw

    UNION ALL

    SELECT
        'For-Hire Vehicle' AS dataset,
        COUNT(*) AS total_records
    FROM for_hire_vehicle_raw

    UNION ALL

    SELECT
        'High-Volume For-Hire Vehicle' AS dataset,
        COUNT(*) AS total_records
    FROM high_volume_for_hire_vehicle_raw
)
SELECT
    dataset,
    total_records,
    ROUND(total_records * 100.0 / SUM(total_records) OVER (), 2) AS pct_of_total
FROM dataset_counts
ORDER BY total_records DESC;