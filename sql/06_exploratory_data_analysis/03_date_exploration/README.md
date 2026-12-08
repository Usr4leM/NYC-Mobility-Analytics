# Phase 06 / Section 03 - Date Exploration

## Overview

This section analyzes temporal activity patterns across the four NYC TLC mobility datasets in **DuckDB**, examining how trip demand distributes across calendar dates, weekdays vs. weekends, and hours of the day.

Operating on the `*_transformed` tables created in **Phase 05 - Data Transformation**, the calendar overview preserves full dataset coverage while weekday-vs.-weekend and hourly comparisons restrict records to **August 2026** (21 weekdays and 10 weekend days) to prevent distortion from minor July spillover.

---

## Scope & Observation Windows

| Service Category | Transformed Table | Full Calendar Coverage | August 2026 Records |
| :--- | :--- | :---: | :---: |
| **High-Volume For-Hire Vehicle** | `high_volume_for_hire_vehicle_transformed` | 2026-08-01 to 2026-08-31 (31 days) | 20,493,480 |
| **Yellow Taxi** | `yellow_taxi_transformed` | 2026-07-31 to 2026-08-31 (32 days) | 3,336,691 |
| **For-Hire Vehicle** | `for_hire_vehicle_transformed` | 2026-08-01 to 2026-08-31 (31 days) | 2,385,118 |
| **Green Taxi** | `green_taxi_transformed` | 2026-07-25 to 2026-08-31 (36 days) | 40,673 |
| **TOTAL** | — | — | **26,255,962** |

---

## Scripts

### `01_calendar_distribution.sql`

Aggregates daily pickup volumes, calendar attributes (`year`, `month`, `day`, ISO `weekday`, `day_name`), and daily percentage shares across all available dates.

* **Execution:** `./run.sh sql/06_exploratory_data_analysis/03_date_exploration/01_calendar_distribution.sql`

### `02_weekday_vs_weekend.sql`

Compares August 2026 daily trip averages between weekdays (ISO 1–5) and weekends (ISO 6–7), quantifying the relative percentage shift.

* **Execution:** `./run.sh sql/06_exploratory_data_analysis/03_date_exploration/02_weekday_vs_weekend.sql`

### `03_hourly_demand_patterns.sql`

Profiles August 2026 pickup demand across all 24 hours (`00:00`–`23:00`), computing daily hourly averages, percentage shares, and activity rankings.

* **Execution:** `./run.sh sql/06_exploratory_data_analysis/03_date_exploration/03_hourly_demand_patterns.sql`

---

## Execution Results & Key Findings

All three scripts executed cleanly in **~1.18s** combined runtime:

### 1. Calendar Distribution (`01_calendar_distribution.sql` — `0.072s`)

* **July Spillover:** Yellow Taxi (`14` trips on July 31) and Green Taxi (`12` trips across 5 July dates) contain minor pre-August spillover, whereas For-Hire Vehicle and High-Volume For-Hire Vehicle fall 100% within August 2026.
* **Single-Day Peaks:** Yellow Taxi (`136,607` trips, `4.0941%`) and Green Taxi (`1,556` trips, `3.8245%`) both peak on **Thursday, August 20**. For-Hire Vehicle peaks on **Wednesday, August 12** (`91,426` trips, `3.8332%`), while High-Volume For-Hire Vehicle peaks on **Friday, August 7** (`777,609` trips, `3.7944%`).

### 2. Weekday vs. Weekend Activity (`02_weekday_vs_weekend.sql` — `0.095s`)

| Dataset | Weekday Avg. Daily Records (21d) | Weekend Avg. Daily Records (10d) | Weekend vs. Weekday Change |
| :--- | :---: | :---: | :---: |
| **Yellow Taxi** | 106,658.38 | 109,686.50 | **+2.84%** |
| **Green Taxi** | 1,396.81 | 1,134.00 | **-18.81%** |
| **For-Hire Vehicle** | 85,353.19 | 59,270.10 | **-30.56%** |
| **High-Volume For-Hire Vehicle** | 637,550.62 | 710,491.70 | **+11.44%** |

* **Divergent Weekly Profiles:** The observed weekday/weekend profiles differ across services. High-Volume For-Hire Vehicle (**+11.44%**) and Yellow Taxi (**+2.84%**) have higher average daily volumes on weekends, whereas For-Hire Vehicle (**-30.56%**) and Green Taxi (**-18.81%**) have higher average daily volumes on weekdays.

### 3. Hourly Demand Patterns (`03_hourly_demand_patterns.sql` — `1.012s`)

| Dataset | Peak Hour | Peak Records | Peak Share (%) | Lowest Activity Hour | Lowest Records |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **Yellow Taxi** | 18:00 | 236,667 | 7.0929% | 04:00 | 31,192 |
| **Green Taxi** | 18:00 | 3,139 | 7.7177% | 04:00 | 302 |
| **For-Hire Vehicle** | 09:00 | 187,248 | 7.8507% | 03:00 | 23,762 |
| **High-Volume For-Hire Vehicle** | 18:00 | 1,203,588 | 5.8730% | 03:00 | 323,748 |

* **Evening vs. Morning Peaks:** Yellow Taxi, Green Taxi, and High-Volume For-Hire Vehicle reach their highest hourly volumes at **18:00** (`7.09%`, `7.72%`, and `5.87%` of monthly trips, respectively). Conversely, For-Hire Vehicle reaches its peak at **09:00** (`7.85%`). The lowest hourly volumes in the monthly aggregates occur between **03:00 and 04:00**, depending on the service.

---

## Notes

* **Calendar Normalization:** Because August 2026 contains 21 weekdays and 10 weekend days, average daily records (rather than raw totals) are used to compare weekly activity levels.
* **Observed-Day Denominator:** Hourly daily averages divide each hour's total by the number of dates observed for that specific hour (`observed_days`), accounting for sparse overnight hours in Green Taxi (e.g., `28` observed days at `03:00`).
* **Percentage Denominators:** Daily percentage shares in the calendar distribution use each dataset's full record count, including July spillover where present. Weekday-vs.-weekend and hourly analyses, by contrast, are restricted to August 2026.