# Phase 01 - Data Ingestion

## Overview

This phase establishes direct access to the original **NYC Taxi & Limousine Commission (TLC)** trip datasets stored in Apache Parquet format using **DuckDB**.

Instead of copying or converting raw files into intermediate formats, this layer exposes logical SQL views over the source files to guarantee zero physical data duplication and complete immutability of the original datasets.

---

## Data Sources

All source files reside in `data/raw/` and are queried directly via DuckDB's native Parquet reader (`read_parquet`):

| Service Category | Source Path | Raw View Created | Columns |
| :--- | :--- | :--- | :---: |
| **Yellow Taxi** | `data/raw/yellow_taxi/*.parquet` | `main.yellow_taxi_raw` | 21 |
| **Green Taxi** | `data/raw/green_taxi/*.parquet` | `main.green_taxi_raw` | 22 |
| **For-Hire Vehicle (FHV)** | `data/raw/for_hire_vehicle/*.parquet` | `main.for_hire_vehicle_raw` | 7 |
| **High-Volume For-Hire Vehicle (HVFHV)** | `data/raw/high_volume_for_hire_vehicle/*.parquet` | `main.high_volume_for_hire_vehicle_raw` | 25 |

---

## Scripts

### `01_read_parquet_files.sql`
Validates file accessibility and inspects column structures and sample records (`LIMIT 10`) across all four Parquet directories directly from disk.
* **Execution:** `./run.sh sql/01_data_ingestion/01_read_parquet_files.sql`

### `02_create_raw_views.sql`
Creates or replaces logical SQL views (`CREATE OR REPLACE VIEW`) over each Parquet dataset and validates their registration against `information_schema.tables`.
* **Execution:** `./run.sh sql/01_data_ingestion/02_create_raw_views.sql`

---

## Execution Results & Validation

Both scripts executed cleanly in sub-second time, confirming initial accessibility and successful metadata registration:

* **Parquet Inspection (`01_read_parquet_files.sql`):** All four datasets returned valid sample records in **< 0.06s per query** (Yellow Taxi: `0.038s`, Green Taxi: `0.007s`, FHV: `0.020s`, HVFHV: `0.054s`).
* **Catalog Verification (`02_create_raw_views.sql`):** All four objects were confirmed as `VIEW` entries in `information_schema.tables` (`for_hire_vehicle_raw`, `green_taxi_raw`, `high_volume_for_hire_vehicle_raw`, `yellow_taxi_raw`) in **< 0.01s**.

---

## Notes

* **Zero Data Movement:** Logical views query Parquet files on demand without duplicating storage.
* **Read-Only Raw Layer:** No filtering, casting, or value imputation occurs during ingestion.