# Phase 06 / Section 01 - Database Exploration

## Overview

This section establishes a structural and operational baseline for the four NYC Taxi & Limousine Commission (TLC) mobility datasets following data cleaning and transformation in **DuckDB**.

Operating on the session-scoped `*_transformed` tables created in **Phase 05 - Data Transformation** (`26,255,988` records), these scripts examine dataset volume distribution, timestamp coverage, active pickup days, and average versus median trip kinematics before exploring categorical dimensions and more granular activity patterns.

---

## Scope & Analytical Inputs

| Service Category | Transformed Table | Cleaned Records | Active Pickup Days |
| :--- | :--- | :---: | :---: |
| **High-Volume For-Hire Vehicle** | `high_volume_for_hire_vehicle_transformed` | 20,493,480 | 31 |
| **Yellow Taxi** | `yellow_taxi_transformed` | 3,336,705 | 32 |
| **For-Hire Vehicle** | `for_hire_vehicle_transformed` | 2,385,118 | 31 |
| **Green Taxi** | `green_taxi_transformed` | 40,685 | 36 |
| **TOTAL** | — | **26,255,988** | — |

---

## Scripts

### `01_dataset_overview.sql`

Calculates total record counts and relative volume shares (`percentage`) across all four transformed datasets.

* **Execution:** `./run.sh sql/06_exploratory_data_analysis/01_database_exploration/01_dataset_overview.sql`

### `02_temporal_coverage.sql`

Examines earliest and latest pickup/dropoff timestamp boundaries and quantifies missing timestamps (`NULL` pickups/dropoffs).

* **Execution:** `./run.sh sql/06_exploratory_data_analysis/01_database_exploration/02_temporal_coverage.sql`

### `03_dataset_comparison.sql`

Compares daily trip volume (`avg_records_per_active_day`), positive trip duration, and positive trip distance across service types, where available.

* **Execution:** `./run.sh sql/06_exploratory_data_analysis/01_database_exploration/03_dataset_comparison.sql`

---

## Execution Results & Key Findings

All three scripts executed successfully in **~3.11s** combined runtime.

### 1. Dataset Volume Distribution (`01_dataset_overview.sql` — `0.021s`)

| Dataset | Total Records | Share (%) |
| :--- | :---: | :---: |
| **Yellow Taxi** | 3,336,705 | 12.7084% |
| **Green Taxi** | 40,685 | 0.1550% |
| **For-Hire Vehicle** | 2,385,118 | 9.0841% |
| **High-Volume For-Hire Vehicle** | 20,493,480 | 78.0526% |
| **TOTAL** | **26,255,988** | **100.0000%** |

* **HVFHV Dataset Share:** High-Volume For-Hire Vehicle accounts for **78.05%** (`20.49M` trips) of all mobility activity, representing nearly six times the combined volume of Yellow and Green Taxi.

### 2. Temporal Coverage Boundaries (`02_temporal_coverage.sql` — `0.259s`)

| Dataset | Earliest Pickup | Latest Pickup | Earliest Dropoff | Latest Dropoff | NULL Pickups | NULL Dropoffs |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **Yellow Taxi** | 2026-07-31 22:08:35 | 2026-08-31 23:59:59 | 2026-07-31 22:13:07 | 2026-09-01 20:16:00 | 0 | 0 |
| **Green Taxi** | 2026-07-25 21:42:42 | 2026-08-31 23:58:28 | 2026-07-25 21:42:44 | 2026-09-02 09:39:37 | 0 | 0 |
| **For-Hire Vehicle** | 2026-08-01 00:00:00 | 2026-08-31 23:59:59 | 2026-08-01 00:04:56 | 2026-09-24 07:40:00 | 0 | 0 |
| **High-Volume For-Hire Vehicle** | 2026-08-01 00:00:00 | 2026-08-31 23:59:59 | 2026-08-01 00:02:31 | 2026-09-01 05:32:27 | 0 | 0 |

* **Complete Timestamp Integrity:** No `NULL` pickup or dropoff timestamps remain across the four transformed datasets.
* **Boundary Spillover:** Yellow Taxi and Green Taxi contain pickup timestamps from July 2026, preceding the target August period. All four datasets also contain dropoff timestamps extending into September 2026.

### 3. Operational Service Comparison (`03_dataset_comparison.sql` — `2.831s`)

| Dataset | Active Pickup Days | Avg. Records / Active Day | Avg. Duration (min) | Median Duration (min) | Avg. Distance (mi) | Median Distance (mi) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **Yellow Taxi** | 32 | 104,272.03 | 17.42 | 14.35 | 5.09 | 2.08 |
| **Green Taxi** | 36 | 1,130.14 | 18.96 | 12.98 | 9.39 | 2.26 |
| **For-Hire Vehicle** | 31 | 76,939.29 | 36.43 | 19.00 | `NULL` | `NULL` |
| **High-Volume For-Hire Vehicle** | 31 | 661,080.00 | 19.28 | 15.62 | 5.00 | 2.94 |

* **Right-Skewed Duration Distributions:** Across all four services, average trip duration exceeds the median, indicating right-skewed duration distributions.
* **Distance Distribution:** For datasets with available distance information, average trip distance also exceeds the median. Green Taxi, for example, reports an average of `9.39 mi` compared with a median of `2.26 mi`, suggesting the presence of longer trips in the upper tail of its distance distribution.

---

## Notes

* **Active Day Denominator:** `avg_records_per_active_day` divides total record volume by all distinct observed pickup dates (`32` for Yellow Taxi and `36` for Green Taxi due to partial July dates). Calendar-normalized comparisons in **Section 03 - Date Exploration** restrict records strictly to `2026-08-01`–`2026-08-31`.
* **Positive-Value Filtering:** Duration and distance averages/medians filter strictly for values `> 0` at query time, without modifying the underlying transformed tables.
* **FHV Distance Availability:** Distance metrics are `NULL` for For-Hire Vehicle because the dataset does not provide a trip-distance attribute.