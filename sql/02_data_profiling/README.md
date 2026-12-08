# Phase 02 - Data Profiling

## Overview

This phase examines the volume, schema structure, completeness, cardinality, and statistical distributions of the raw NYC TLC mobility datasets in **DuckDB**.

Operating directly on the logical views created in **Phase 01 - Data Ingestion**, this stage establishes an empirical baseline across **26,258,514 raw records** before defining validation rules or filtering criteria.

---

## Scope & Raw Dataset Baseline

| Service Category | Raw View | Raw Records | Share of Total | Columns |
| :--- | :--- | :---: | :---: | :---: |
| **High-Volume For-Hire Vehicle (HVFHV)** | `main.high_volume_for_hire_vehicle_raw` | 20,493,480 | 78.05% | 25 |
| **Yellow Taxi** | `main.yellow_taxi_raw` | 3,336,716 | 12.71% | 21 |
| **For-Hire Vehicle (FHV)** | `main.for_hire_vehicle_raw` | 2,387,631 | 9.09% | 7 |
| **Green Taxi** | `main.green_taxi_raw` | 40,687 | 0.15% | 22 |
| **TOTAL** | — | **26,258,514** | **100.00%** | — |

---

## Scripts

### `01_dataset_overview.sql`
Computes total row counts and relative volume shares (`pct_of_total`) across all four raw views.
* **Execution:** `./run.sh sql/02_data_profiling/01_dataset_overview.sql`

### `02_schema_exploration.sql`
Lists registered metadata objects from `information_schema.tables` and inspects column names, data types, and their schema order via `DESCRIBE`.
* **Execution:** `./run.sh sql/02_data_profiling/02_schema_exploration.sql`

### `03_null_analysis.sql`
Dynamically calculates NULL counts and percentages for every column across all datasets using `COLUMNS(*) IS NULL` and `UNPIVOT`.
* **Execution:** `./run.sh sql/02_data_profiling/03_null_analysis.sql`

### `04_distinct_values.sql`
Measures attribute cardinality using `COUNT(DISTINCT COLUMNS(*))`, calculating distinct-value counts and ratios relative to total records to guide downstream distribution grouping. SQL NULL values are excluded from distinct counts.
* **Execution:** `./run.sh sql/02_data_profiling/04_distinct_values.sql`

### `05_data_distribution.sql`
Generates three complementary statistical profiles in single-pass queries:
* **Frequency Distribution:** Top-10 value rankings with explicit SQL `NULL` preservation and `'Other (Long Tail)'` aggregation.
* **Numerical Distribution:** Min, max, mean, median, sample standard deviation, quartiles/percentiles (`P25`, `P75`, `P90`, `P95`), plus zero and negative counts.
* **Temporal Distribution:** Coverage boundaries (`min`, `P01`, `median`, `P99`, `max`) alongside daily and hourly activity counts via `GROUPING SETS`.
* **Execution:** `./run.sh sql/02_data_profiling/05_data_distribution.sql`

---

## Execution Results & Key Findings

All five profiling scripts executed cleanly against the 26.26M raw records (cumulative runtime **~28.5s**, dominated by full-table statistical and temporal scans in `05_data_distribution.sql`, which took **~25.3s**):

* **Volume Dominance (`01_dataset_overview.sql` — `0.007s`):** HVFHV accounts for **78.05%** of all records (`20.49M`), followed by Yellow Taxi (`12.71%`), FHV (`9.09%`), and Green Taxi (`0.15%`).
* **Structural & Legacy NULLs (`03_null_analysis.sql` — `0.65s` total):**
  * `ehail_fee` (Green Taxi) and `SR_Flag` (FHV) are **100.00% NULL**.
  * `PUlocationID` is missing in **77.43%** of FHV records (`1,848,642` rows) and `DOlocationID` in **17.23%**.
  * Optional/conditional fields show structured missingness: `request_source` (`72.40%` Yellow, `84.49%` Green), `originating_base_num` (`27.66%` HVFHV), and `passenger_count` / `RatecodeID` (`27.61%` Yellow, `15.52%` Green).
* **Temporal Anomalies Detected (`05_data_distribution.sql`):**
  * The P01–P99 timestamp ranges fall within **August 1–31, 2026**, while extreme timestamps appear outside the expected period.
  * Yellow Taxi contains minimum pickup and dropoff timestamps in January 2009.
  * Green Taxi contains a minimum pickup timestamp of `2008-12-31` and a minimum dropoff timestamp in January 2009.
  * FHV contains an extreme dropoff timestamp of `2206-08-09`.
* **Numerical Dispersion & Edge Cases:**
  * Negative monetary values exist in Yellow Taxi (`14,493` negative `total_amount` records), HVFHV (`1,142` negative `base_passenger_fare`), and Green Taxi (`159` negative `total_amount`).
  * Extreme distance outliers appear in Yellow Taxi (`max = 223,198.74 mi`, `median = 1.99 mi`) and Green Taxi (`max = 120,076.43 mi`, `median = 2.17 mi`).

---

## Notes

* **Non-Destructive Profiling:** All anomalies, NULLs, and outliers are documented objectively without modifying raw views; validity assessment is deferred to **Phase 03 - Data Quality**.
* **Consistent Execution:** All commands use `./run.sh` rather than interactive `.read` calls to guarantee reproducible logging.