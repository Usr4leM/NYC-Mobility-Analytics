# Phase 06 / Section 02 - Dimensions Exploration

## Overview

This section explores the categorical dimensions of the cleaned and transformed NYC TLC datasets in **DuckDB**, examining how operational attributes, payment methods, provider identifiers, and service flags are distributed across mobility services.

Operating directly on the `*_transformed` tables created in **Phase 05 - Data Transformation** (`26,255,988` records), these scripts quantify category frequencies and relative shares while preserving `NULL` values as explicit categories and grouping high-cardinality base identifiers (`< 1%`) into `OTHER (<1%)` for readability.

---

## Scope & Evaluated Dimensions

| Service Category | Transformed Table | Dimensions Evaluated |
| :--- | :--- | :--- |
| **Yellow Taxi** | `yellow_taxi_transformed` | `VendorID`, `RatecodeID`, `passenger_count`, `payment_type` |
| **Green Taxi** | `green_taxi_transformed` | `VendorID`, `RatecodeID`, `passenger_count`, `payment_type` |
| **For-Hire Vehicle** | `for_hire_vehicle_transformed` | `dispatching_base_num`, `Affiliated_base_number` |
| **High-Volume For-Hire Vehicle** | `high_volume_for_hire_vehicle_transformed` | `hvfhs_license_num`, `dispatching_base_num`, `originating_base_num`, `shared_request_flag`, `shared_match_flag`, `access_a_ride_flag`, `wav_request_flag`, `wav_match_flag` |

---

## Scripts

### `01_taxi_operational_dimensions.sql`

Computes record counts and relative shares across `VendorID`, `RatecodeID`, and `passenger_count` in a single pass per taxi dataset via `GROUPING SETS`.

* **Execution:** `./run.sh sql/06_exploratory_data_analysis/02_dimensions_exploration/01_taxi_operational_dimensions.sql`

### `02_payment_methods_analysis.sql`

Evaluates payment method frequencies and percentages across Yellow Taxi and Green Taxi while keeping `NULL` and explicit zero codes distinct.

* **Execution:** `./run.sh sql/06_exploratory_data_analysis/02_dimensions_exploration/02_payment_methods_analysis.sql`

### `03_fhv_hvfhv_characteristics.sql`

Profiles provider licenses, dispatching/affiliated/originating bases, and accessibility/shared-ride flags across FHV and HVFHV, collapsing bases with `< 1%` share into `OTHER (<1%)`.

* **Execution:** `./run.sh sql/06_exploratory_data_analysis/02_dimensions_exploration/03_fhv_hvfhv_characteristics.sql`

---

## Execution Results & Key Findings

All three scripts executed successfully in **~2.09s** combined runtime.

### 1. Taxi Operational Dimensions (`01_taxi_operational_dimensions.sql` — `0.206s`)

* **Vendor Concentration:** `VendorID = 2` dominates both **Yellow Taxi** (`81.23%`, `2,710,493` trips) and **Green Taxi** (`83.20%`, `33,849` trips). `VendorID = 7` appears exclusively in Yellow Taxi (`1.22%`, `40,800` trips), while `VendorID = 6` has a substantially higher share in Green Taxi (`8.95%`) than in Yellow Taxi (`0.20%`).
* **Rate Codes & Passenger Counts:** `RatecodeID = 1` accounts for **66.11%** of Yellow Taxi and **77.51%** of Green Taxi trips. Single-passenger trips (`passenger_count = 1`) lead both services (**58.91%** Yellow, **70.62%** Green).
* **Structured Missingness:** Both `RatecodeID` and `passenger_count` are `NULL` in **27.61%** (`921,180` rows) of Yellow Taxi records and **15.52%** (`6,313` rows) of Green Taxi records.

### 2. Payment Methods (`02_payment_methods_analysis.sql` — `0.033s`)

* **Card vs. Cash Split:** `payment_type = 1` leads both **Yellow Taxi** (`61.50%`, `2,052,103` trips) and **Green Taxi** (`64.04%`, `26,055` trips), whereas `payment_type = 2` (cash) is more prevalent in Green Taxi (**19.78%**) than in Yellow Taxi (**9.87%**).
* **Explicit `0` vs. `NULL`:** Yellow Taxi records `payment_type = 0` (`27.61%`, `921,180` rows), whereas Green Taxi records `NULL` (`15.52%`, `6,313` rows).

### 3. FHV & HVFHV Characteristics (`03_fhv_hvfhv_characteristics.sql` — `1.853s`)

* **For-Hire Vehicle Fragmentation:** `dispatching_base_num` is distributed across multiple bases, with the combined `OTHER (<1%)` category accounting for **40.04%** of records and the leading base, `B03284`, accounting for **7.88%**. In contrast, `Affiliated_base_number` concentrates heavily in `B03404` (**43.11%**, `1,028,128` trips), with **12.34%** (`294,275` records) containing `NULL`.
* **High-Volume For-Hire Vehicle Duopoly:** Two licenses/bases account for **100%** of HVFHV volume: `HV0003` / `B03404` (**72.22%**, `14,800,058` trips) and `HV0005` / `B03406` (**27.78%**, `5,693,422` trips). `originating_base_num` is dominated by `B03404` (**72.22%**, `14,800,024` records), while **27.66%** (`5,669,045` records) are `NULL` and the remaining **0.12%** (`24,411` records) are grouped into `OTHER (<1%)`.
* **Service & Accessibility Flags:** Shared rides remain uncommon (`shared_request_flag = Y` at **1.33%**, `shared_match_flag = Y` at **0.80%`). The `wav_match_flag = Y` category accounts for **10.41%** of records, compared with **0.33%** for `wav_request_flag = Y`.

---

## Notes

* **Independent Denominators:** All percentages are calculated within each dataset and dimension independently.
* **Read-Only Grouping:** Collapsing low-frequency bases (`< 1%`) into `OTHER (<1%)` applies solely to query presentation; `NULL` values are never merged into `OTHER (<1%)`.
* **Categorical Treatment:** Dimension values are converted to `VARCHAR` to standardize output across attributes with different underlying data types.
* **NULL vs. Zero:** Explicit zero values and `NULL` values are retained as distinct categories; they are not treated as interchangeable.