/*
=================================================================
 PROJECT: NYC-Mobility-Analytics
 PHASE:   03 - DATA QUALITY
 SCRIPT:  02_duplicate_analysis.sql
 ENGINE:  DuckDB

 DESCRIPTION:
 Identifies exact duplicate records across all four NYC TLC
 mobility datasets and analyzes duplicate group size distribution.

 - Step 1 (Materialize Duplicate Group Sizes):
   Groups records by all attributes within each dataset once and
   stores duplicate group sizes in a temporary table to avoid
   repeating full-table grouping operations.

 - Step 2 (Exact Duplicate Summary):
   Calculates duplicate groups, total records in duplicate groups,
   and excess duplicate records per dataset (including zero-duplicate
   datasets via a reference list).

 - Step 3 (Duplicate Group Size Distribution):
   Evaluates the frequency distribution of duplicate group sizes
   (e.g., pairs vs. larger identical groups) across datasets with
   detected duplicates.

 EXECUTION:
 ./run.sh sql/03_data_quality/02_duplicate_analysis.sql
=================================================================
*/

-- =========================================================
-- 1. MATERIALIZE DUPLICATE GROUP SIZES
-- =========================================================

-- 1.1 Compute exact duplicate groups once per dataset into temp table
CREATE OR REPLACE TEMP TABLE all_duplicate_groups AS

-- Yellow Taxi
SELECT
    'Yellow Taxi' AS dataset,
    duplicate_count
FROM (
    SELECT
        COLUMNS(*),
        COUNT(*) AS duplicate_count
    FROM main.yellow_taxi_raw
    GROUP BY ALL
    HAVING COUNT(*) > 1
)

UNION ALL

-- Green Taxi
SELECT
    'Green Taxi' AS dataset,
    duplicate_count
FROM (
    SELECT
        COLUMNS(*),
        COUNT(*) AS duplicate_count
    FROM main.green_taxi_raw
    GROUP BY ALL
    HAVING COUNT(*) > 1
)

UNION ALL

-- For-Hire Vehicle (FHV)
SELECT
    'For-Hire Vehicle' AS dataset,
    duplicate_count
FROM (
    SELECT
        COLUMNS(*),
        COUNT(*) AS duplicate_count
    FROM main.for_hire_vehicle_raw
    GROUP BY ALL
    HAVING COUNT(*) > 1
)

UNION ALL

-- High-Volume For-Hire Vehicle (HVFHV)
SELECT
    'High-Volume For-Hire Vehicle' AS dataset,
    duplicate_count
FROM (
    SELECT
        COLUMNS(*),
        COUNT(*) AS duplicate_count
    FROM main.high_volume_for_hire_vehicle_raw
    GROUP BY ALL
    HAVING COUNT(*) > 1
);

-- =========================================================
-- 2. EXACT DUPLICATE ANALYSIS (SUMMARY REPORT)
-- =========================================================

-- 2.1 Aggregate duplicate metrics across all expected datasets
WITH expected_datasets AS (
    SELECT UNNEST([
        'Yellow Taxi',
        'Green Taxi',
        'For-Hire Vehicle',
        'High-Volume For-Hire Vehicle'
    ]) AS dataset
)
SELECT
    e.dataset,
    COUNT(d.duplicate_count) AS duplicate_groups,
    COALESCE(SUM(d.duplicate_count), 0) AS records_in_duplicate_groups,
    COALESCE(SUM(d.duplicate_count) - COUNT(d.duplicate_count), 0) AS excess_duplicate_records
FROM expected_datasets AS e
LEFT JOIN all_duplicate_groups AS d
    ON e.dataset = d.dataset
GROUP BY e.dataset
ORDER BY e.dataset;

-- =========================================================
-- 3. DUPLICATE GROUP SIZE DISTRIBUTION
-- =========================================================

-- 3.1 Evaluate frequency of duplicate group sizes (pairs, triplets, etc.)
SELECT
    dataset,
    duplicate_count,
    COUNT(*) AS duplicate_groups,
    duplicate_count * COUNT(*) AS records_in_duplicate_groups,
    (duplicate_count - 1) * COUNT(*) AS excess_duplicate_records
FROM all_duplicate_groups
GROUP BY
    dataset,
    duplicate_count
ORDER BY
    dataset,
    duplicate_count;

-- =========================================================
-- 4. RUNTIME ENVIRONMENT CLEANUP
-- =========================================================

-- 4.1 Remove temporary table after completing duplicate analysis
DROP TABLE IF EXISTS all_duplicate_groups;