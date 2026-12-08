# Phase 04 - Data Cleaning

## Overview

This phase applies conservative, evidence-driven data cleaning rules to the four NYC TLC mobility datasets in **DuckDB**.

Guided directly by the findings of **Phase 03 - Data Quality**, the scripts apply conservative, evidence-driven cleaning rules. They remove exact duplicate records and records that violate the project's defined temporal criteria, including negative trip durations, pickups outside the target year (2026), and post-2100 dropoff timestamps. NULL values, valid edge cases, and unconfirmed anomalies are preserved for downstream analysis.

All cleaned datasets are materialized as session-scoped temporary tables (`*_clean`), leaving the original Parquet files and raw views untouched.

---

## Scope & Cleaning Rules Matrix

| Service Category | Source View | Output Temp Table | Deduplication (`DISTINCT`) | Temporal & Validity Filters |
| :--- | :--- | :---: | :---: | :--- |
| **Yellow Taxi** | `main.yellow_taxi_raw` | `yellow_taxi_clean` | Yes | `dropoff >= pickup`, `YEAR(pickup) = 2026` (NULLs retained) |
| **Green Taxi** | `main.green_taxi_raw` | `green_taxi_clean` | Yes | `YEAR(pickup) = 2026` (NULLs retained) |
| **For-Hire Vehicle** | `main.for_hire_vehicle_raw` | `for_hire_vehicle_clean` | Yes | `dropoff >= pickup`, `YEAR(pickup) = 2026`, `YEAR(dropoff) <= 2100` |
| **High-Volume For-Hire Vehicle** | `main.high_volume_for_hire_vehicle_raw` | `high_volume_for_hire_vehicle_clean` | Skipped (`0` duplicates in Phase 03) | Explicit range `2026-01-01 <= pickup < 2027-01-01` (NULLs retained) |

---

## Scripts

### `01_yellow_taxi_cleaning.sql`

Deduplicates Yellow Taxi records, filters out negative durations and non-2026 pickups, and audits retention and rule compliance.

* **Execution:** `./run.sh sql/04_data_cleaning/01_yellow_taxi_cleaning.sql`

### `02_green_taxi_cleaning.sql`

Deduplicates Green Taxi records, filters out non-2026 pickups, and audits retention metrics.

* **Execution:** `./run.sh sql/04_data_cleaning/02_green_taxi_cleaning.sql`

### `03_fhv_cleaning.sql`

Deduplicates For-Hire Vehicle records, excludes out-of-year pickups, negative durations, and post-2100 dropoff timestamps, while preserving missing location IDs.

* **Execution:** `./run.sh sql/04_data_cleaning/03_fhv_cleaning.sql`

### `04_hvfhv_cleaning.sql`

Filters High-Volume For-Hire Vehicle records using explicit timestamp boundaries (enabling Parquet row-group pruning) and skips `SELECT DISTINCT *` based on Phase 03 zero-duplicate verification.

* **Execution:** `./run.sh sql/04_data_cleaning/04_hvfhv_cleaning.sql`

### `05_cleaning_summary.sql`

Consolidates original, cleaned, and removed counts across all four datasets into `cleaning_summary` and runs automated `PASS`/`FAIL` reconciliation checks.

* **Execution:** `./run.sh sql/04_data_cleaning/05_cleaning_summary.sql`

---

## Execution Results & Key Findings

All five cleaning and audit scripts executed successfully within a single DuckDB session (total runtime **~6.76s** across **26.26M records**):

| Dataset | Original Records | Rule-Excluded Records | Exact Duplicates Removed | Cleaned Records | Removed (%) | Retained (%) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **Yellow Taxi** | 3,336,716 | 4 | 7 | 3,336,705 | 0.0003% | 99.9997% |
| **Green Taxi** | 40,687 | 2 | 0 | 40,685 | 0.0049% | 99.9951% |
| **For-Hire Vehicle** | 2,387,631 | 1 | 2,512 | 2,385,118 | 0.1053% | 99.8947% |
| **High-Volume For-Hire Vehicle** | 20,493,480 | 0 | 0 | 20,493,480 | 0.0000% | 100.0000% |
| **TOTAL** | **26,258,514** | **7** | **2,519** | **26,255,988** | **0.0096%** | **99.9904%** |

* **High Retention:** **99.9904%** (`26,255,988` rows) of all raw records passed into the clean analytical layer.
* **Primary Removal Driver:** **99.72%** (`2,519` of `2,526` rows) of total removals came from exact duplicate elimination—concentrated in For-Hire Vehicle (`2,512` rows) and Yellow Taxi (`7` rows).
* **Automated Reconciliation (`05_cleaning_summary.sql`):** All five validation checks (`dataset_count`, `original_records`, `cleaned_records`, `removed_records`, and `total_consistency`) returned **`PASS`**.

---

## Notes

* **Session Persistence:** Because temporary tables (`*_clean` and `cleaning_summary`) are connection-scoped in DuckDB, all scripts must run sequentially within the same session orchestrated by `./run.sh`.
* **No Arbitrary Imputation:** Missing attributes (such as FHV location IDs or optional surcharges) and negative financial adjustments are preserved rather than imputed or discarded.