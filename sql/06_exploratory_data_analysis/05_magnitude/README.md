# Phase 06 / Section 05 - Magnitude

## Overview

This section quantifies the cumulative operational and financial scale of the four NYC TLC mobility datasets in **DuckDB**.

Operating directly on the `*_transformed` tables created in **Phase 05 - Data Transformation** (`26,255,988` records), these scripts aggregate total trips, cumulative hours, total miles, passenger counts, and monetary amounts across service categories without applying additional record filtering.

---

## Scope & Measure Coverage

| Service Category | Transformed Table | Operational Metrics | Financial Metrics |
| :--- | :--- | :--- | :--- |
| **Yellow Taxi** | `yellow_taxi_transformed` | Trips, Duration (hrs), Distance (`trip_distance`), Passengers | `fare_amount`, `tip_amount`, `tolls_amount`, `total_amount` |
| **Green Taxi** | `green_taxi_transformed` | Trips, Duration (hrs), Distance (`trip_distance`), Passengers | `fare_amount`, `tip_amount`, `tolls_amount`, `total_amount` |
| **For-Hire Vehicle** | `for_hire_vehicle_transformed` | Trips, Duration (hrs) (distance/passengers N/A) | — (no comparable financial measures) |
| **High-Volume For-Hire Vehicle** | `high_volume_for_hire_vehicle_transformed` | Trips, Duration (hrs), Distance (`trip_miles`) | `base_passenger_fare`, `tips`, `tolls`, `driver_pay` |

---

## Scripts

### `01_operational_totals.sql`

Aggregates cumulative trip volume, duration in hours, distance in miles, and recorded passenger counts across all four datasets alongside a combined `TOTAL` row.

* **Execution:** `./run.sh sql/06_exploratory_data_analysis/05_magnitude/01_operational_totals.sql`

### `02_financial_totals.sql`

Computes cumulative monetary amounts, record-level averages, and negative/NULL counts across Yellow Taxi, Green Taxi, and High-Volume For-Hire Vehicle using `UNPIVOT INCLUDE NULLS`.

* **Execution:** `./run.sh sql/06_exploratory_data_analysis/05_magnitude/02_financial_totals.sql`

---

## Execution Results & Key Findings

Both scripts executed cleanly in **~2.90s** combined runtime:

### 1. Operational Magnitude (`01_operational_totals.sql` — `0.053s`)

| Dataset | Total Trips | Total Duration (hrs) | Total Distance (mi) | Recorded Passengers |
| :--- | :---: | :---: | :---: | :---: |
| **Yellow Taxi** | 3,336,705 | 956,328.67 | 16,363,969.70 | 3,065,296 |
| **Green Taxi** | 40,685 | 12,848.59 | 365,073.84 | 42,450 |
| **For-Hire Vehicle** | 2,385,118 | 1,448,128.42 | `NULL` | `NULL` |
| **High-Volume For-Hire Vehicle** | 20,493,480 | 6,584,446.51 | 102,445,887.95 | `NULL` |
| **TOTAL** | **26,255,988** | **9,001,752.19** | **119,174,931.49** | **3,107,746** |

* **Combined Operational Scale:** Across the analyzed datasets, NYC TLC services recorded **26.26M trips** and **9.00M vehicle hours**. The combined distance total is **119.17M miles**, covering only the datasets that provide distance measures.
* **Service Contributions:** High-Volume For-Hire Vehicle accounts for **78.05%** of trips, **73.15%** of cumulative duration, and **85.96%** of recorded miles. Notably, For-Hire Vehicle contributes **16.09%** of cumulative duration (`1.45M` hours) despite representing only **9.08%** of trip volume.

### 2. Financial Magnitude (`02_financial_totals.sql` — `2.848s`)

| Dataset | Financial Measure | Non-NULL Records | Negative Records | Cumulative Amount ($) | Average per Record ($) |
| :--- | :--- | :---: | :---: | :---: | :---: |
| **Yellow Taxi** | `fare_amount` | 3,336,705 | 14,049 | $70,634,622.89 | $21.17 |
| **Yellow Taxi** | `tip_amount` | 3,336,705 | 206 | $9,141,964.89 | $2.74 |
| **Yellow Taxi** | `tolls_amount` | 3,336,705 | 1,213 | $2,016,855.27 | $0.60 |
| **Yellow Taxi** | `total_amount` | 3,336,705 | 14,493 | $100,346,379.43 | $30.07 |
| **Green Taxi** | `fare_amount` | 40,685 | 150 | $748,423.26 | $18.40 |
| **Green Taxi** | `tip_amount` | 40,685 | 21 | $108,247.40 | $2.66 |
| **Green Taxi** | `tolls_amount` | 40,685 | 0 | $13,962.44 | $0.34 |
| **Green Taxi** | `total_amount` | 40,685 | 159 | $1,081,674.21 | $26.59 |
| **High-Volume For-Hire Vehicle** | `base_passenger_fare` | 20,493,480 | 1,142 | $552,485,334.51 | $26.96 |
| **High-Volume For-Hire Vehicle** | `driver_pay` | 20,493,480 | 1 | $428,705,988.18 | $20.92 |
| **High-Volume For-Hire Vehicle** | `tips` | 20,493,480 | 0 | $25,163,264.66 | $1.23 |
| **High-Volume For-Hire Vehicle** | `tolls` | 20,493,480 | 0 | $23,351,739.63 | $1.14 |

* **Reported Financial Magnitudes:** High-Volume For-Hire Vehicle records `$552.49M` in `base_passenger_fare`, `$428.71M` in `driver_pay`, `$25.16M` in `tips`, and `$23.35M` in `tolls`. Yellow Taxi records `$100.35M` in `total_amount`, while Green Taxi records `$1.08M` in the same measure.
* **Measure Definition Differences:** These amounts retain their original dataset definitions and should not be interpreted as directly equivalent financial indicators. In particular, Yellow and Green Taxi report `total_amount`, whereas HVFHV provides `base_passenger_fare` and `driver_pay` as separate measures.

---

## Notes

* **Schema-Specific Definitions:** Financial measures retain their native TLC definitions. `total_amount` in Yellow and Green Taxi includes surcharges, taxes, tolls, and tips, whereas HVFHV reports `base_passenger_fare` and `driver_pay` separately. These measures are not directly interchangeable across service types.
* **All-Record Inclusion:** Operational and financial totals are calculated using all records in the transformed datasets, without additional date filtering or record exclusion.
* **Measure Availability:** Distance totals include Yellow Taxi, Green Taxi, and HVFHV only. Recorded passenger totals include Yellow Taxi and Green Taxi only. FHV and HVFHV passenger totals are reported as `NULL` because comparable passenger-count measures are not available in the analyzed tables.
* **Inclusion of Adjustments & Outliers:** Negative financial entries and extreme distance/duration observations remain included in cumulative sums. Consequently, the reported totals reflect the unfiltered values present in the transformed datasets.
* **Financial Interpretation:** Cumulative financial amounts represent sums of the available recorded measures, not profit, net revenue, or directly comparable financial performance across service categories.