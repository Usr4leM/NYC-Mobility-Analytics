# Phase 06 / Section 06 - Ranking

## Overview

This section identifies the top-performing pickup/dropoff zones, origin-destination routes, vendors, operational bases, and recurring weekday-hour activity windows across the four NYC TLC mobility datasets in **DuckDB**.

Operating directly on the `*_transformed` tables created in **Phase 05 - Data Transformation** (`26,255,988` records), these scripts rank operational and temporal categories using `GROUPING SETS` and window functions (`ROW_NUMBER` + `QUALIFY`), preserving complete dataset totals as percentage denominators while excluding `NULL` identifiers from ranked positions.

---

## Scope & Ranking Dimensions

| Service Category | Transformed Table | Spatial & Route Rankings | Provider & Base Rankings | Temporal Window Rankings |
| :--- | :--- | :--- | :--- | :--- |
| **Yellow Taxi** | `yellow_taxi_transformed` | Top 10 Pickups, Dropoffs, O-D Routes | Top 10 `VendorID` | Top 10 Weekday-Hour (Aug 2026) |
| **Green Taxi** | `green_taxi_transformed` | Top 10 Pickups, Dropoffs, O-D Routes | Top 10 `VendorID` | Top 10 Weekday-Hour (Aug 2026) |
| **For-Hire Vehicle** | `for_hire_vehicle_transformed` | Top 10 Pickups, Dropoffs, O-D Routes | Top 10 `dispatching_base_num`, `Affiliated_base_number` | Top 10 Weekday-Hour (Aug 2026) |
| **High-Volume For-Hire Vehicle** | `high_volume_for_hire_vehicle_transformed` | Top 10 Pickups, Dropoffs, O-D Routes | Top 10 `dispatching_base_num`, `originating_base_num` | Top 10 Weekday-Hour (Aug 2026) |

---

## Scripts

### `01_top_locations_and_routes.sql`

Ranks the Top 10 pickup zones, dropoff zones, and directional origin-destination routes per dataset in a single pass via `GROUPING SETS` and `QUALIFY`.

* **Execution:** `./run.sh sql/06_exploratory_data_analysis/06_ranking/01_top_locations_and_routes.sql`

### `02_top_providers_and_bases.sql`

Ranks the Top 10 vendors and dispatching/affiliated/originating bases per dataset independently while retaining full dataset totals in the denominator.

* **Execution:** `./run.sh sql/06_exploratory_data_analysis/06_ranking/02_top_providers_and_bases.sql`

### `03_peak_activity_windows.sql`

Ranks the Top 10 recurring weekday-hour combinations during August 2026, normalizing by `observed_dates` (`avg_trips_per_observed_date`) to account for the unequal number of occurrences of each weekday: 5 Saturdays, Sundays, and Mondays versus 4 Tuesdays through Fridays.

* **Execution:** `./run.sh sql/06_exploratory_data_analysis/06_ranking/03_peak_activity_windows.sql`

---

## Execution Results & Key Findings

All three scripts executed successfully in **~4.44s** combined runtime:

### 1. Top Locations & Origin-Destination Routes (`01_top_locations_and_routes.sql` — `2.162s`)

| Dataset | #1 Pickup Zone (Trips / Share) | #1 Dropoff Zone (Trips / Share) | #1 O-D Route (Trips / Share) |
| :--- | :---: | :---: | :---: |
| **Yellow Taxi** | Zone `132` (`152,581` / `4.57%`) | Zone `161` (`114,369` / `3.43%`) | `237 → 236` (`14,990` / `0.45%`) |
| **Green Taxi** | Zone `74` (`10,645` / `26.16%`) | Zone `75` (`2,284` / `5.61%`) | `74 → 75` (`1,592` / `3.91%`) |
| **For-Hire Vehicle** | Zone `265` (`16,992` / `0.71%`) | Zone `265` (`42,659` / `1.79%`) | `265 → 265` (`6,281` / `0.26%`) |
| **High-Volume For-Hire Vehicle** | Zone `138` (`414,084` / `2.02%`) | Zone `265` (`966,035` / `4.71%`) | `132 → 265` (`85,342` / `0.42%`) |

* **Pickup Concentration:** Green Taxi shows the strongest pickup concentration among the four datasets: Zone `74` accounts for **26.16%** of all Green Taxi trips. By comparison, the leading pickup zone represents **4.57%** for Yellow Taxi, **0.71%** for For-Hire Vehicle, and **2.02%** for High-Volume For-Hire Vehicle.

### 2. Top Providers & Operational Bases (`02_top_providers_and_bases.sql` — `0.614s`)

* **Taxi Vendors:** `VendorID = 2` leads both **Yellow Taxi** (`81.23%`, `2,710,493` trips) and **Green Taxi** (`83.20%`, `33,849` trips).
* **For-Hire Vehicle Bases:** `Affiliated_base_number = B03404` accounts for **43.11%** (`1,028,128` trips) of all FHV records. Among dispatching bases, `B03284` (`7.88%`, `188,054` trips) and `B01717` (`7.69%`, `183,452` trips) have the highest recorded volumes.
* **High-Volume For-Hire Vehicle Bases:** Dispatching activity is concentrated between `B03404` (**72.22%**, `14,800,058` trips) and `B03406` (**27.78%**, `5,693,422` trips). For `originating_base_num`, `B03404` accounts for **72.22%** (`14,800,024` trips), while `B03406` accounts for **0.12%** (`24,377` trips). The remaining non-NULL categories are `B02026` (31 records) and `B00887` (3 records); **27.66%** of records have a NULL originating base.

### 3. Peak Weekday-Hour Activity Windows (`03_peak_activity_windows.sql` — `1.659s`)

| Dataset | #1 Activity Window | Observed Dates | Avg. Trips / Observed Date | Total Trips | August Share (%) |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **Yellow Taxi** | Thursday 18:00 | 4 | 9,732.25 | 38,929 | 1.1667% |
| **Green Taxi** | Thursday 17:00 | 4 | 128.25 | 513 | 1.2613% |
| **For-Hire Vehicle** | Wednesday 09:00 | 4 | 7,581.00 | 30,324 | 1.2714% |
| **High-Volume For-Hire Vehicle** | Friday 18:00 | 4 | 46,115.75 | 184,463 | 0.9001% |

* **Service Activity Patterns:** Yellow Taxi and Green Taxi record their highest average weekday-hour activity on Thursday at 18:00 and 17:00, respectively. For-Hire Vehicle reaches its highest average at Wednesday 09:00. High-Volume For-Hire Vehicle peaks at Friday 18:00, while Saturday activity is also notable at 22:00 and 23:00, averaging **44,519.8** and **44,480.8** trips per observed Saturday, respectively.

---

## Notes

* **Full-Dataset Denominators:** Percentage shares for location, route, vendor, and base rankings use total dataset records rather than the sum of Top-10 rows. For temporal rankings, percentage shares use total August 2026 records.
* **NULL Exclusion:** Records with NULL location or base identifiers are excluded from ranked categories. However, percentage denominators retain the full dataset totals, including records with NULL identifiers. Consequently, category percentages represent shares of the entire dataset.
* **Directional Routes:** Origin-destination routes are directional combinations. For example, `237 → 236` and `236 → 237` are treated as separate routes.
* **Categorical Zone Identifiers:** Location IDs (`PULocationID`, `DOLocationID`) are evaluated as categorical zone codes without external geographic lookup joins. Therefore, no geographic interpretation is assigned to individual zone IDs in this analysis.
* **Temporal Ranking:** Weekday-hour rankings are restricted to August 2026. Average trips per observed date are used to account for the unequal number of occurrences of each weekday during the month.