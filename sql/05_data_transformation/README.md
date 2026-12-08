# Phase 05 - Data Transformation

## Overview

This phase enriches the four cleaned NYC TLC mobility datasets in **DuckDB** by deriving standardized temporal, trip duration, operational waiting-time, and average speed features.

Operating directly on the temporary tables created in **Phase 04 - Data Cleaning** (`*_clean`), these scripts materialize session-scoped analytical tables (`*_transformed`) while preserving 100% of source records, original attributes, and NULL values without performing additional filtering or imputation.

---

## Scope & Derived Feature Matrix

| Service Category | Input Temp Table | Output Temp Table | Derived Columns | Features Added |
| :--- | :--- | :--- | :---: | :--- |
| **Yellow Taxi** | `yellow_taxi_clean` | `yellow_taxi_transformed` | 9 | Calendar attributes (7), `trip_duration_minutes`, `average_speed_mph` |
| **Green Taxi** | `green_taxi_clean` | `green_taxi_transformed` | 9 | Calendar attributes (7), `trip_duration_minutes`, `average_speed_mph` |
| **For-Hire Vehicle** | `for_hire_vehicle_clean` | `for_hire_vehicle_transformed` | 8 | Calendar attributes (7), `trip_duration_minutes` (no distance column in schema) |
| **High-Volume For-Hire Vehicle** | `high_volume_for_hire_vehicle_clean` | `high_volume_for_hire_vehicle_transformed` | 12 | Calendar attributes (7), `trip_duration_minutes`, dispatch/wait intervals (3), `average_speed_mph` |

*Calendar attributes derived across all four schemas: `pickup_date`, `pickup_year`, `pickup_month`, `pickup_day`, `pickup_day_of_week` (ISO 1–7), `pickup_day_name`, and `pickup_hour`.*

---

## Scripts

### `01_yellow_taxi_transformation.sql`

Extracts pickup calendar attributes, computes microsecond-precision `trip_duration_minutes`, and derives `average_speed_mph` (where `trip_duration_minutes > 0` and `trip_distance >= 0`) for Yellow Taxi.

* **Execution:** `./run.sh sql/05_data_transformation/01_yellow_taxi_transformation.sql`

### `02_green_taxi_transformation.sql`

Applies the identical calendar, duration, and speed feature derivations to the cleaned Green Taxi dataset.

* **Execution:** `./run.sh sql/05_data_transformation/02_green_taxi_transformation.sql`

### `03_fhv_transformation.sql`

Extracts pickup calendar attributes and calculates `trip_duration_minutes` for For-Hire Vehicle records, omitting speed calculation due to the absence of a trip distance field.

* **Execution:** `./run.sh sql/05_data_transformation/03_fhv_transformation.sql`

### `04_hvfhv_transformation.sql`

Derives calendar attributes, trip duration, average speed, and three operational dispatch/wait intervals (`request_to_pickup_minutes`, `request_to_on_scene_minutes`, and `on_scene_to_pickup_minutes`), validating additive stage consistency within a `1e-9` floating-point tolerance.

* **Execution:** `./run.sh sql/05_data_transformation/04_hvfhv_transformation.sql`

### `05_transformation_summary.sql`

Consolidates cleaned vs. transformed row counts and derived feature counts across all four datasets into `transformation_summary` and verifies exact record preservation (`PASS`).

* **Execution:** `./run.sh sql/05_data_transformation/05_transformation_summary.sql`

---

## Execution Results & Key Findings

All five transformation and audit scripts executed cleanly within a single DuckDB connection (total runtime **~15.47s** across **26.26M records**):

| Dataset | Cleaned Records | Transformed Records | Record Difference | Derived Variables | Records with Average Speed |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **Yellow Taxi** | 3,336,705 | 3,336,705 | 0 | 9 | 3,293,530 (`43,175` zero-duration NULLs) |
| **Green Taxi** | 40,685 | 40,685 | 0 | 9 | 40,661 (`24` zero-duration NULLs) |
| **For-Hire Vehicle** | 2,385,118 | 2,385,118 | 0 | 8 | — (N/A) |
| **High-Volume For-Hire Vehicle** | 20,493,480 | 20,493,480 | 0 | 12 | 20,493,480 (100.00%) |
| **TOTAL** | **26,255,988** | **26,255,988** | **0** | — (schema-specific) | **23,827,671** |

* **100% Record Preservation (`05_transformation_summary.sql`):** All 4 datasets matched their cleaned row counts (`record_difference = 0`), yielding **`PASS`**.
* **Speed Edge-Case Protection:** Zero-duration trips (`43,175` in Yellow Taxi; `24` in Green Taxi) safely evaluate to `NULL` for `average_speed_mph` rather than raising division-by-zero errors.
* **HVFHV Dispatch Stage Integrity (`04_hvfhv_transformation.sql`):** No inconsistencies were detected among records with all three operational intervals available. The additive relationship (`request_to_pickup = request_to_on_scene + on_scene_to_pickup`) was validated within a `1e-9` floating-point tolerance. Negative intervals (`233,555` request-to-pickup, `356,072` request-to-on-scene, and `227` on-scene-to-pickup) remain preserved for exploratory review. One NULL value was found in each of the latter two intervals.

---

## Notes

* **Session Persistence:** All `*_transformed` tables and `transformation_summary` exist as temporary tables within the active DuckDB connection orchestrated by `./run.sh`.
* **Scope of `PASS` Status:** The `PASS` status in `05_transformation_summary.sql` confirms zero record loss during feature engineering; underlying temporal anomalies identified in Phase 03 remain preserved for **Phase 06 - Exploratory Data Analysis**.