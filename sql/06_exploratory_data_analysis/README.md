# Phase 06 - Exploratory Data Analysis

## Overview

This phase explores the transformed NYC TLC mobility datasets in **DuckDB** to identify operational patterns, temporal rhythms, service characteristics, and executive performance indicators.

Operating directly on the session-scoped `*_transformed` tables produced in **Phase 05 - Data Transformation** (`26,255,988` records), the 18 modular SQL scripts across seven analytical sections examine each mobility service independently and comparatively while preserving the full integrity and limitations of the underlying data.

---

## Scope & Analytical Structure

### 1. Dataset Baseline

| Service Category | Transformed Table | Total Records | Volume Share |
| :--- | :--- | :---: | :---: |
| **High-Volume For-Hire Vehicle** | `high_volume_for_hire_vehicle_transformed` | 20,493,480 | 78.0526% |
| **Yellow Taxi** | `yellow_taxi_transformed` | 3,336,705 | 12.7084% |
| **For-Hire Vehicle** | `for_hire_vehicle_transformed` | 2,385,118 | 9.0841% |
| **Green Taxi** | `green_taxi_transformed` | 40,685 | 0.1550% |
| **TOTAL** | — | **26,255,988** | **100.0000%** |

### 2. Directory Structure

```text
sql/06_exploratory_data_analysis/
│
├── 01_database_exploration/
│   ├── 01_dataset_overview.sql
│   ├── 02_temporal_coverage.sql
│   ├── 03_dataset_comparison.sql
│   └── README.md
│
├── 02_dimensions_exploration/
│   ├── 01_taxi_operational_dimensions.sql
│   ├── 02_payment_methods_analysis.sql
│   ├── 03_fhv_hvfhv_characteristics.sql
│   └── README.md
│
├── 03_date_exploration/
│   ├── 01_calendar_distribution.sql
│   ├── 02_weekday_vs_weekend.sql
│   ├── 03_hourly_demand_patterns.sql
│   └── README.md
│
├── 04_measures_exploration/
│   ├── 01_trip_kinematics.sql
│   ├── 02_fare_and_tip_structure.sql
│   ├── 03_hvfhv_operational_times.sql
│   └── README.md
│
├── 05_magnitude/
│   ├── 01_operational_totals.sql
│   ├── 02_financial_totals.sql
│   └── README.md
│
├── 06_ranking/
│   ├── 01_top_locations_and_routes.sql
│   ├── 02_top_providers_and_bases.sql
│   ├── 03_peak_activity_windows.sql
│   └── README.md
│
├── 07_insights_and_conclusions/
│   ├── 01_executive_kpis.sql
│   └── README.md
│
└── README.md
```

---

## Analytical Sections

### `01_database_exploration/`

Establishes the structural and operational baseline across all four transformed datasets: record volumes, pickup/dropoff timestamp boundaries, active pickup days, and positive-value duration/distance comparisons (`3` scripts).

### `02_dimensions_exploration/`

Examines categorical operational attributes, payment methods, vendor/base concentrations, and shared-ride/accessibility flags while preserving `NULL` categories (`3` scripts).

### `03_date_exploration/`

Evaluates daily calendar distributions, calendar-normalized weekday vs. weekend shifts using average daily trip volumes, and 24-hour activity profiles during August 2026 (`3` scripts).

### `04_measures_exploration/`

Computes parametric and non-parametric distributions (`mean`, `median`, `stddev`, `P25`–`P95`) across trip kinematics, fare/tip/driver-pay structures, and High-Volume For-Hire Vehicle dispatch/waiting stages (`3` scripts).

### `05_magnitude/`

Quantifies cumulative operational totals (trips, vehicle hours, miles, passengers) and monetary totals across applicable service schemas (`2` scripts).

### `06_ranking/`

Identifies Top 10 pickup/dropoff zones, directional origin-destination routes, vendors/bases, and normalized recurring weekday-hour activity windows via `GROUPING SETS` and `QUALIFY` (`3` scripts).

### `07_insights_and_conclusions/`

Consolidates all core operational, temporal, kinematic, and passenger metrics into an executive KPI reference table (`1` script).

---

## Execution Results & Key Findings

All 18 exploratory queries executed successfully within a single shared DuckDB session orchestrated via `./run.sh` (combined phase runtime **~48.3s** across **26.26M records**):

* **HVFHV Dataset Share:** High-Volume For-Hire Vehicle represents **78.05%** (`20.49M` trips) of total trip volume and **73.15%** (`6.58M` hours) of cumulative duration out of **9.00M total vehicle hours**. It also accounts for **85.96%** (`102.45M` miles) of recorded distance among datasets with available distance metrics, since For-Hire Vehicle does not provide trip distance.

* **Distinct Duration & Distribution Profiles:** For-Hire Vehicle records the longest trips (**19.00 min** median vs. **36.43 min** mean), generating **16.09%** (`1.45M` hours) of total vehicle duration from **9.08%** of trips. Arithmetic means exceed medians across the reported duration, distance, and speed metrics, suggesting positively skewed distributions. This difference is particularly visible in Green Taxi speed (**34.87 mph** mean vs. **10.31 mph** median).

* **Contrasting Temporal Rhythms:** Yellow Taxi (**+2.84%**) and High-Volume For-Hire Vehicle (**+11.44%**) record higher average daily trip volumes on weekends than on weekdays. For-Hire Vehicle (**-30.56%**) and Green Taxi (**-18.81%**) show lower weekend averages. These percentages represent differences in average daily trip volumes, not total monthly volumes. In the hourly analysis, Yellow Taxi, Green Taxi, and High-Volume For-Hire Vehicle peak at **18:00**, while For-Hire Vehicle peaks at **09:00**.

* **Spatial & Provider Concentration:** Green Taxi pickups show the strongest concentration in a single pickup zone: Zone `74` accounts for **26.16%** of all Green Taxi trips. For High-Volume For-Hire Vehicle, dispatching activity is concentrated between two bases: `B03404` (**72.22%**) and `B03406` (**27.78%**). Zone identifiers are treated as categorical codes without external geographic lookup joins.

* **HVFHV Operational Timing:** The median request-to-pickup interval is **4.37 minutes**, while the median request-to-on-scene interval is **3.32 minutes** and the median on-scene-to-pickup interval is **0.70 minutes**. These are independently calculated medians and should not be interpreted as additive components. Negative intervals are retained and quantified as temporal anomalies; their underlying causes are not established by this analysis.

---

## Notes

* **Schema Compatibility:** Metrics are compared strictly where definitions align—FHV lacks distance and financial fields, passenger counts apply only to Yellow and Green Taxi, and HVFHV separates `base_passenger_fare` from `driver_pay`.
* **Non-Destructive Exploration:** All queries read from session-scoped `*_transformed` tables without modifying source Parquet files or dropping preserved edge cases.
* **Temporal Scope:** Some analyses use the complete temporal coverage of the transformed datasets, including July records present in Yellow and Green Taxi. Other analyses explicitly restrict their scope to August 2026. The applicable date range is determined by each analytical script.