# Phase 03 - Data Quality

## Overview

This phase evaluates the completeness, uniqueness, domain integrity, numerical validity, temporal consistency, and cross-column relationships of the four raw NYC TLC mobility datasets in **DuckDB**.

Operating directly on the logical views created in **Phase 01 - Data Ingestion** (`26,258,514` raw records), these eight modular audit scripts quantify data quality anomalies and classify indicators (`CLEAR` vs. `REVIEW`) without modifying or deleting source records.

---

## Scope & Validation Coverage

| Service Category | Raw View | Records Audited | Indicators Evaluated |
| :--- | :--- | :---: | :---: |
| **High-Volume For-Hire Vehicle (HVFHV)** | `main.high_volume_for_hire_vehicle_raw` | 20,493,480 | 6 |
| **Yellow Taxi** | `main.yellow_taxi_raw` | 3,336,716 | 5 |
| **For-Hire Vehicle (FHV)** | `main.for_hire_vehicle_raw` | 2,387,631 | 4 |
| **Green Taxi** | `main.green_taxi_raw` | 40,687 | 5 |
| **TOTAL** | — | **26,258,514** | **20** |

---

## Scripts

### `01_null_validation.sql`

Validates completeness (`null_count = 0`) across selected essential operational and temporal attributes per dataset using `UNPIVOT INCLUDE NULLS`.

* **Execution:** `./run.sh sql/03_data_quality/01_null_validation.sql`

### `02_duplicate_analysis.sql`

Identifies exact full-row duplicates across all four datasets and analyzes duplicate group size distributions (pairs, triplets, etc.).

* **Execution:** `./run.sh sql/03_data_quality/02_duplicate_analysis.sql`

### `03_potential_duplicate_analysis.sql`

Materializes candidate groups sharing pickup/dropoff timestamps and location IDs to distinguish exact copies from non-identical trips. Examines operational and financial differences, NULL patterns, and refined grouping keys to assess whether matching records represent actual duplicates or distinct trip records.

* **Execution:** `./run.sh sql/03_data_quality/03_potential_duplicate_analysis.sql`

### `04_domain_validation.sql`

Validates categorical codes (`VendorID`, `RatecodeID`, `payment_type`, `trip_type`, `hvfhs_license_num`), `Y/N` flags, and base identifiers (`^B[0-9]{5}$`), diagnosing formatting anomalies in `Affiliated_base_number`.

* **Execution:** `./run.sh sql/03_data_quality/04_domain_validation.sql`

### `05_range_validation.sql`

Profiles numerical distributions (`min`, `P01`, `median`, `P95`, `P99`, `max`) and flags negative, zero, and out-of-range values for passenger counts, distances, durations, and monetary fields.

* **Execution:** `./run.sh sql/03_data_quality/05_range_validation.sql`

### `06_temporal_validation.sql`

Evaluates timestamp completeness, pickup year coverage, chronological ordering (`dropoff < pickup`), zero-duration trips, and extreme trip durations.

* **Execution:** `./run.sh sql/03_data_quality/06_temporal_validation.sql`

### `07_consistency_validation.sql`

Screens cross-column consistency rules including implied average speed (`> 100 mph`), zero-distance trips with positive fares, Yellow/Green `total_amount` component reconciliation, and HVFHV `trip_time` vs. timestamp duration discrepancies.

* **Execution:** `./run.sh sql/03_data_quality/07_consistency_validation.sql`

### `08_quality_summary.sql`

Consolidates 20 key quality indicators into a unified summary table (`CLEAR` vs. `REVIEW`) in a single pass per dataset.

* **Execution:** `./run.sh sql/03_data_quality/08_quality_summary.sql`

---

## Execution Results & Key Findings

All eight validation scripts executed successfully against the 26.26M raw records.

* **Required Attribute Completeness (`01_null_validation.sql` — `1.71s`):** All selected essential identifiers and pickup/dropoff timestamps passed validation with `0` NULL values across the four datasets. This result applies only to the attributes explicitly selected for this check, not to every column in the source datasets.

* **Exact Duplicates (`02_duplicate_analysis.sql` — `10.52s`):**
  * **FHV:** `2,151` exact duplicate groups (`2,512` excess records; maximum group size `6`).
  * **Yellow Taxi:** `7` exact duplicate groups (`7` excess records; maximum group size `2`).
  * **Green Taxi & HVFHV:** `0` exact duplicate groups detected.
  
  These results indicate that no full-row duplicates were found in Green Taxi or HVFHV in this extraction.

* **Potential Duplicates (`03_potential_duplicate_analysis.sql` — `2.91s`):** Candidate groups were identified using matching pickup/dropoff timestamps and location IDs. These groups are not automatically classified as duplicates, since records may differ in operational or financial attributes.

  | Dataset | Candidate Groups | Records in Candidate Groups | Excess Candidate Records |
  | :--- | ---: | ---: | ---: |
  | **Yellow Taxi** | 99,706 | 199,412 | 99,706 |
  | **Green Taxi** | 155 | 310 | 155 |
  | **FHV** | 51,928 | 104,685 | 52,757 |
  | **HVFHV** | 39 | 78 | 39 |

  Key observations:
  * **Yellow Taxi:** `86,858` groups showed operational NULL differences, `98,615` showed financial differences, and `12,834` contained negative amount records. The groups frequently reflect differences in payment, surcharge, or operational attributes rather than identical records.
  * **Green Taxi:** All `155` candidate groups showed financial differences; `146` had different fare amounts and all `155` had different total amounts.
  * **FHV:** The initial grouping produced `51,928` candidate groups. Including `dispatching_base_num` in the grouping key reduced the result to `2,578` groups, demonstrating the importance of additional operational attributes when assessing potential duplicates.
  * **HVFHV:** All `39` candidate groups contained non-identical records. Including `request_datetime` in the grouping key resulted in `0` remaining candidate groups.

* **Domain Integrity (`04_domain_validation.sql` — `1.77s`):** All evaluated enumerated codes, flags, and `dispatching_base_num` values passed their defined domain checks (`VALID`). Only FHV `Affiliated_base_number` showed invalid non-NULL values: `15,857` records (`0.76%`). The main formatting anomalies included leading/trailing whitespace (`12,774` rows) and lowercase characters (`1,223` rows).

  The base identifier pattern (`^B[0-9]{5}$`) is a structural validation rule applied in this project. `VALID` indicates that non-NULL values satisfy the expected domain; it does not imply that the column contains no NULL values.

* **Consolidated Quality Indicators (`08_quality_summary.sql` — `0.60s`):**

  | Dataset | Quality Dimension | Indicator Name | Affected Records | Share (%) | Status |
  | :--- | :--- | :--- | :---: | :---: | :---: |
  | **Yellow Taxi** | Temporal | Negative trip duration | 3 | 0.0001% | `REVIEW` |
  | **Yellow Taxi** | Temporal | Zero trip duration | 43,182 | 1.2941% | `REVIEW` |
  | **Yellow Taxi** | Temporal | Pickup year outside 2026 | 1 | 0.0000% | `REVIEW` |
  | **Yellow Taxi** | Consistency | Implied speed > 100 mph | 751 | 0.0225% | `REVIEW` |
  | **Yellow Taxi** | Consistency | Zero distance with positive fare | 116,092 | 3.4792% | `REVIEW` |
  | **Green Taxi** | Temporal | Negative trip duration | 0 | 0.0000% | `CLEAR` |
  | **Green Taxi** | Temporal | Zero trip duration | 24 | 0.0590% | `REVIEW` |
  | **Green Taxi** | Temporal | Pickup year outside 2026 | 2 | 0.0049% | `REVIEW` |
  | **Green Taxi** | Consistency | Implied speed > 100 mph | 104 | 0.2556% | `REVIEW` |
  | **Green Taxi** | Consistency | Zero distance with positive fare | 1,704 | 4.1881% | `REVIEW` |
  | **For-Hire Vehicle** | Temporal | Trip duration over 24 hours | 141 | 0.0059% | `REVIEW` |
  | **For-Hire Vehicle** | Temporal | Dropoff year >= 2100 | 1 | 0.0000% | `REVIEW` |
  | **For-Hire Vehicle** | Completeness | NULL pickup location ID | 1,848,642 | 77.4258% | `REVIEW` |
  | **For-Hire Vehicle** | Completeness | NULL dropoff location ID | 411,477 | 17.2337% | `REVIEW` |
  | **HVFHV** | Temporal | On-scene before request | 356,072 | 1.7375% | `REVIEW` |
  | **HVFHV** | Temporal | Pickup before on-scene | 227 | 0.0011% | `REVIEW` |
  | **HVFHV** | Consistency | Reported vs timestamp duration > 60s | 605,918 | 2.9566% | `REVIEW` |
  | **HVFHV** | Consistency | Implied speed > 100 mph | 565 | 0.0028% | `REVIEW` |
  | **HVFHV** | Consistency | Zero distance with positive fare | 2,094 | 0.0102% | `REVIEW` |
  | **HVFHV** | Completeness | NULL on_scene_datetime | 1 | 0.0000% | `REVIEW` |

---

## Notes

* **`REVIEW` vs. `INVALID`:** A `REVIEW` classification flags records requiring analytical awareness rather than automatic deletion. For example, `40,061` of Yellow Taxi's `43,182` zero-duration trips belong to `VendorID = 7`, and negative fares may represent financial reversals or adjustments.
* **Overlapping Indicators:** Individual records may trigger multiple consistency or temporal indicators simultaneously. Therefore, affected-record counts across indicators should not be summed to calculate a unique count of problematic records.
* **Potential Duplicates:** Matching timestamps and location IDs identify candidate groups, not confirmed duplicates. Differences in operational or financial attributes must be considered before classifying or removing records.
* **Evidence-Driven Cleaning:** Only anomalies selected under the project's conservative cleaning criteria (exact duplicates and specific temporal violations, including negative durations, out-of-year pickups, and post-2100 dropoffs) are considered for removal in **Phase 04 - Data Cleaning**. Other anomalies are retained for analytical awareness.