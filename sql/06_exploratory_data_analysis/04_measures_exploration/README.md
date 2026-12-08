# Phase 06 / Section 04 - Measures Exploration

## Overview

This section explores the quantitative distributions of the cleaned and transformed NYC TLC datasets in **DuckDB**, evaluating trip kinematics, fare/tip structures, and High-Volume For-Hire Vehicle dispatch and waiting intervals.

Operating on the `*_transformed` tables created in **Phase 05 - Data Transformation** (`26,255,988` records), these scripts compute descriptive statistics (`mean`, `median`, `stddev`, `P25`, `P75`, `P90`, `P95`) while explicitly quantifying `NULL`, zero, and negative observations without modifying underlying records.

---

## Scope & Evaluated Measures

| Service Category | Transformed Table | Kinematic Measures | Financial & Operational Measures |
| :--- | :--- | :--- | :--- |
| **Yellow Taxi** | `yellow_taxi_transformed` | `trip_duration_minutes`, `trip_distance_miles`, `average_speed_mph` | `fare_amount`, `tip_amount`, `total_amount`, `tolls_amount` |
| **Green Taxi** | `green_taxi_transformed` | `trip_duration_minutes`, `trip_distance_miles`, `average_speed_mph` | `fare_amount`, `tip_amount`, `total_amount`, `tolls_amount` |
| **For-Hire Vehicle** | `for_hire_vehicle_transformed` | `trip_duration_minutes` (distance/speed N/A) | — (no comparable financial or dispatch measures) |
| **High-Volume For-Hire Vehicle** | `high_volume_for_hire_vehicle_transformed` | `trip_duration_minutes`, `trip_distance_miles`, `average_speed_mph` | `base_passenger_fare`, `tips`, `driver_pay`, `tolls`; `request_to_pickup_minutes`, `request_to_on_scene_minutes`, `on_scene_to_pickup_minutes` |

---

## Scripts

### `01_trip_kinematics.sql`

Computes descriptive statistics, dispersion percentiles, and zero/negative/NULL counts for trip duration, distance, and average speed across all applicable datasets.

* **Execution:** `./run.sh sql/06_exploratory_data_analysis/04_measures_exploration/01_trip_kinematics.sql`

### `02_fare_and_tip_structure.sql`

Analyzes fare, tip, toll, and driver pay distributions across Yellow Taxi, Green Taxi, and High-Volume For-Hire Vehicle using `UNPIVOT INCLUDE NULLS`.

* **Execution:** `./run.sh sql/06_exploratory_data_analysis/04_measures_exploration/02_fare_and_tip_structure.sql`

### `03_hvfhv_operational_times.sql`

Profiles request-to-pickup, request-to-on-scene, and on-scene-to-pickup intervals for High-Volume For-Hire Vehicle, quantifying zero and negative interval values.

* **Execution:** `./run.sh sql/06_exploratory_data_analysis/04_measures_exploration/03_hvfhv_operational_times.sql`

---

## Execution Results & Key Findings

All three scripts executed cleanly in **~31.44s** combined runtime:

### 1. Trip Kinematics (`01_trip_kinematics.sql` — `10.724s`)

| Dataset | Metric | Average | Median | P90 | P95 | Zero Count |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| **Yellow Taxi** | Duration (min) | 17.20 | 14.18 | 31.85 | 40.58 | 43,175 |
| **Yellow Taxi** | Distance (mi) | 4.90 | 1.99 | 8.85 | 12.54 | 119,050 |
| **Yellow Taxi** | Speed (mph) | 16.03 | 9.64 | 20.21 | 25.02 | 115,954 |
| **Green Taxi** | Duration (min) | 18.95 | 12.98 | 31.42 | 41.73 | 24 |
| **Green Taxi** | Distance (mi) | 8.97 | 2.17 | 7.73 | 10.78 | 1,800 |
| **Green Taxi** | Speed (mph) | 34.87 | 10.31 | 19.57 | 24.09 | 1,777 |
| **For-Hire Vehicle** | Duration (min) | 36.43 | 19.00 | 54.92 | 77.02 | 0 |
| **High-Volume For-Hire Vehicle** | Duration (min) | 19.28 | 15.62 | 36.88 | 46.27 | 0 |
| **High-Volume For-Hire Vehicle** | Distance (mi) | 5.00 | 2.94 | 11.45 | 16.32 | 2,266 |
| **High-Volume For-Hire Vehicle** | Speed (mph) | 13.74 | 11.64 | 23.73 | 28.25 | 2,266 |

* **Mean vs. Median Differences:** Green Taxi (`34.87 mph` mean vs. `10.31 mph` median) and Yellow Taxi (`16.03 mph` mean vs. `9.64 mph` median) show substantial differences between average and median speed. High-Volume For-Hire Vehicle has the highest median speed (`11.64 mph`) and the longest median trip distance (`2.94 mi`).
* **Extreme Values:** The distributions include unusually high maximum values. Yellow Taxi and Green Taxi reach maximum trip distances of `223,198.74` and `120,076.43` miles, respectively. Their maximum calculated speeds are `1,035,372.71 mph` and `439,217.86 mph`. These observations highlight the presence of extreme values that can substantially affect descriptive statistics such as the mean and standard deviation.

### 2. Fare and Tip Structure (`02_fare_and_tip_structure.sql` — `12.925s`)

| Dataset | Measure | Average | Median | P90 | P95 | Zero Count | Negative Count |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **Yellow Taxi** | `fare_amount` | $21.17 | $15.60 | $41.50 | $59.70 | 3,193 | 14,049 |
| **Yellow Taxi** | `tip_amount` | $2.74 | $2.00 | $6.39 | $10.22 | 1,417,312 | 206 |
| **Yellow Taxi** | `total_amount` | $30.07 | $23.58 | $55.01 | $78.37 | 1,327 | 14,493 |
| **Yellow Taxi** | `tolls_amount` | $0.60 | $0.00 | $0.00 | $7.46 | 3,085,000 | 1,213 |
| **Green Taxi** | `fare_amount` | $18.40 | $13.50 | $35.81 | $50.00 | 536 | 150 |
| **Green Taxi** | `tip_amount` | $2.66 | $2.00 | $6.00 | $8.71 | 16,510 | 21 |
| **Green Taxi** | `total_amount` | $26.59 | $20.85 | $48.10 | $63.71 | 49 | 159 |
| **Green Taxi** | `tolls_amount` | $0.34 | $0.00 | $0.00 | $0.00 | 38,869 | 0 |
| **High-Volume For-Hire Vehicle** | `base_passenger_fare` | $26.96 | $19.23 | $53.83 | $73.09 | 386 | 1,142 |
| **High-Volume For-Hire Vehicle** | `driver_pay` | $20.92 | $15.46 | $42.03 | $55.09 | 3,997 | 1 |
| **High-Volume For-Hire Vehicle** | `tips` | $1.23 | $0.00 | $4.49 | $7.37 | 16,541,415 | 0 |
| **High-Volume For-Hire Vehicle** | `tolls` | $1.14 | $0.00 | $7.46 | $7.46 | 18,229,470 | 0 |

* **Tip Distribution:** Yellow and Green Taxis both show a **$2.00** median tip, with zero-tip rates of **42.48%** and **40.58%**, respectively. In High-Volume For-Hire Vehicle, **80.72%** of records (`16,541,415`) have `$0.00` in tips.
* **Toll Distribution:** The median toll value is `$0.00` across all three datasets. The P95 is `$7.46` for Yellow Taxi and High-Volume For-Hire Vehicle, while Green Taxi's P95 is `$0.00`.

### 3. HVFHV Operational Times (`03_hvfhv_operational_times.sql` — `7.787s`)

| Interval Measure | Average (min) | Median (min) | P90 (min) | P95 (min) | Zero Count | Negative Count |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **`request_to_pickup_minutes`** | 5.27 | 4.37 | 10.05 | 12.68 | 362 | 233,555 |
| **`request_to_on_scene_minutes`** | 4.15 | 3.32 | 8.93 | 11.60 | 257 | 356,072 |
| **`on_scene_to_pickup_minutes`** | 1.12 | 0.70 | 2.03 | 2.85 | 878,463 | 227 |

* **Request-to-Pickup Interval:** The median time from request to pickup is **4.37 minutes**. The two component intervals have medians of **3.32 minutes** for request-to-on-scene and **0.70 minutes** for on-scene-to-pickup. These medians are calculated independently and should not be added together to derive the median of the overall interval.
* **Negative Intervals:** The analysis identifies `233,555` negative request-to-pickup intervals, `356,072` negative request-to-on-scene intervals, and `227` negative on-scene-to-pickup intervals. These are treated as potential temporal anomalies; their underlying causes cannot be determined from these aggregate results alone.
* **Zero Intervals:** The on-scene-to-pickup interval contains `878,463` zero-duration records, indicating that both timestamps are equal at the available measurement precision.

---

## Notes

* **All-Record Inclusion:** Unlike Section 01's positive-only service averages, all descriptive statistics in Section 04 include zero and negative observations to preserve full distributional transparency.
* **NULL Handling:** NULL values are counted separately and excluded from statistical calculations. The HVFHV operational interval analysis contains one NULL value in each of `request_to_on_scene_minutes` and `on_scene_to_pickup_minutes`.
* **Independent Quantiles:** Percentiles (`P25`–`P95`) are calculated independently per metric. Medians and other quantiles across component intervals cannot be added to obtain the corresponding statistic for the combined interval.
* **Dataset Availability:** For-Hire Vehicle is included only in the trip-duration analysis because comparable trip-distance, speed, and financial measures are not available in the transformed table.