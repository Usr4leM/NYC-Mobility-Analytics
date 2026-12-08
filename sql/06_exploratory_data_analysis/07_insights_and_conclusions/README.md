# Phase 06 / Section 07 - Insights & Conclusions

## Overview

This section consolidates the core operational, temporal, and kinematic findings obtained throughout **Phase 06 - Exploratory Data Analysis** into an executive-level reference in **DuckDB**.

Operating directly on the `*_transformed` tables created in **Phase 05 - Data Transformation** (`26,255,988` records), this summary brings together dataset volume contributions, date coverage, cumulative hours, trip durations, distances, average speeds, and recorded passenger counts across all four NYC TLC mobility services.

---

## Scope & Evaluated KPIs

| Service Category | Transformed Table | KPIs Evaluated |
| :--- | :--- | :--- |
| **Yellow Taxi** | `yellow_taxi_transformed` | Volume & Share, Coverage Dates, Duration, Distance, Speed, Passengers |
| **Green Taxi** | `green_taxi_transformed` | Volume & Share, Coverage Dates, Duration, Distance, Speed, Passengers |
| **For-Hire Vehicle** | `for_hire_vehicle_transformed` | Volume & Share, Coverage Dates, Duration (distance/speed/passengers `NULL`) |
| **High-Volume For-Hire Vehicle** | `high_volume_for_hire_vehicle_transformed` | Volume & Share, Coverage Dates, Duration, Distance, Speed (passengers `NULL`) |

---

## Scripts

### `01_executive_kpis.sql`

Aggregates all core operational, temporal, kinematic, and passenger KPIs across the four transformed datasets in a single pass per service and computes dataset volume shares via window functions.

* **Execution:** `./run.sh sql/06_exploratory_data_analysis/07_insights_and_conclusions/01_executive_kpis.sql`

---

## Execution Results & Key Findings

The executive KPI consolidation executed successfully in **3.198s** across all 26.26M transformed records:

### 1. Executive Operational Summary (`01_executive_kpis.sql` — `3.198s`)

| Dataset | Total Trips | Share (%) | Pickup Coverage | Total Duration (hrs) | Avg / Median Duration (min) | Total Distance (mi) | Avg / Median Distance (mi) | Avg / Median Speed (mph) | Recorded Passengers |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **Yellow Taxi** | 3,336,705 | 12.7084% | 2026-07-31 to 2026-08-31 | 956,328.67 | 17.20 / 14.18 | 16,363,969.70 | 4.90 / 1.99 | 16.03 / 9.64 | 3,065,296 |
| **Green Taxi** | 40,685 | 0.1550% | 2026-07-25 to 2026-08-31 | 12,848.59 | 18.95 / 12.98 | 365,073.84 | 8.97 / 2.17 | 34.87 / 10.31 | 42,450 |
| **For-Hire Vehicle** | 2,385,118 | 9.0841% | 2026-08-01 to 2026-08-31 | 1,448,128.42 | 36.43 / 19.00 | `NULL` | `NULL` | `NULL` | `NULL` |
| **High-Volume For-Hire Vehicle** | 20,493,480 | 78.0526% | 2026-08-01 to 2026-08-31 | 6,584,446.51 | 19.28 / 15.62 | 102,445,887.95 | 5.00 / 2.94 | 13.74 / 11.64 | `NULL` |
| **TOTAL** | **26,255,988** | **100.0000%** | — | **9,001,752.19** | — | **119,174,931.49** | — | — | **3,107,746** |

### 2. Executive Synthesis & Analytical Conclusions

* **High-Volume Service Dominance:** High-Volume For-Hire Vehicle accounts for **78.05%** (`20.49M` trips) of total trip volume and **85.96%** (`102.45M` miles) of recorded distance. This dataset contributes the largest share of the recorded trip volume among the four services. The distance share is calculated from datasets with available distance information, since For-Hire Vehicle does not provide trip distance.

* **Distinct Service Profiles:** For-Hire Vehicle records the longest trips (**19.00 min** median, **36.43 min** mean), generating **16.09%** (`1.45M` hours) of total recorded trip duration from **9.08%** of trips. High-Volume For-Hire Vehicle has the highest median speed (**11.64 mph**) and the longest median distance (**2.94 mi**) among the datasets with available distance and speed metrics.

* **Importance of Robust Statistics:** Arithmetic means exceed medians across the reported duration, distance, and speed metrics, suggesting positively skewed distributions. This difference is particularly visible in Green Taxi speed (**34.87 mph** mean vs. **10.31 mph** median) and distance (**8.97 mi** mean vs. **2.17 mi** median). Medians therefore provide a useful complementary measure when interpreting typical trip characteristics.

---

## Notes

* **Unfiltered Transformed Scope:** All KPIs are computed across 100% of records in `*_transformed` without additional outlier trimming; unavailable attributes are preserved as `NULL` rather than coerced to zero.
* **Metric Availability:** For-Hire Vehicle does not provide trip distance or speed, while passenger count is available only for Yellow and Green Taxi. Consequently, aggregate distance and speed comparisons cover only datasets with available metrics.
* **Passenger Metric Definition:** `total_recorded_passengers` (`3,107,746`) reflects the sum of trip-level `passenger_count` entries for Yellow and Green Taxi rather than unique individuals.