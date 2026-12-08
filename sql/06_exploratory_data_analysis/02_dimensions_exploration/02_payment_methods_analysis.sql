/*
=================================================================
 PROJECT: NYC-Mobility-Analytics
 PHASE:   06 - EXPLORATORY DATA ANALYSIS
 SECTION: 02 - DIMENSIONS EXPLORATION
 SCRIPT:  02_payment_methods_analysis.sql
 ENGINE:  DuckDB

 DESCRIPTION:
 Analyzes the distribution of payment methods across the
 Yellow Taxi and Green Taxi datasets.

 ANALYSIS:
 - Record frequency by payment_type.
 - Percentage contribution of each payment method within
   its dataset.
 - Identification and quantification of NULL payment types.

 INPUT:
 - yellow_taxi_transformed
 - green_taxi_transformed

 NOTES:
 - Uses the transformed datasets as the analytical starting point.
 - Payment types are treated as categorical attributes.
 - NULL values are retained and quantified.
 - Percentages are calculated independently for each dataset.
 - Does not modify source or intermediate datasets.

 EXECUTION:
 ./run.sh sql/06_exploratory_data_analysis/02_dimensions_exploration/02_payment_methods_analysis.sql
=================================================================
*/

-- =========================================================
-- 1. PAYMENT METHOD DISTRIBUTION
-- =========================================================

-- 1.1 Record frequency and relative share by payment_type per dataset
WITH payment_counts AS (
    -- Yellow Taxi
    SELECT
        1 AS sort_order,
        'Yellow Taxi' AS dataset,
        CAST(payment_type AS VARCHAR) AS payment_type,
        COUNT(*) AS total_records
    FROM yellow_taxi_transformed
    GROUP BY payment_type

    UNION ALL

    -- Green Taxi
    SELECT
        2 AS sort_order,
        'Green Taxi' AS dataset,
        CAST(payment_type AS VARCHAR) AS payment_type,
        COUNT(*) AS total_records
    FROM green_taxi_transformed
    GROUP BY payment_type
)
SELECT
    dataset,
    payment_type,
    total_records,
    ROUND(
        100.0 * total_records / SUM(total_records) OVER (PARTITION BY dataset),
        4
    ) AS percentage
FROM payment_counts
ORDER BY
    sort_order,
    total_records DESC NULLS LAST;