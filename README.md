# NYC-Mobility-Analytics

End-to-end SQL analytics project built with DuckDB and Apache Parquet, combining data engineering practices, data quality validation, data cleaning, feature engineering, and exploratory data analysis to examine NYC urban mobility patterns.

---

## Executive Summary & Key Findings

Using **26,258,514 raw records** across four NYC Taxi & Limousine Commission (TLC) mobility datasets from the August 2026 release, this project implements a reproducible six-phase analytical pipeline consisting of **43 modular SQL scripts**.

The workflow combines direct Parquet querying, systematic data quality assessments, conservative data cleaning, feature engineering, and exploratory analysis.

### Key Findings

- **High-Volume For-Hire Vehicle (HVFHV) represents the largest dataset:** It accounts for **78.05%** (`20,493,480` trips) of all cleaned records and approximately **73.15%** (`6.58M` hours) of total recorded vehicle duration. It also represents **85.96%** (`102.45M` miles) of recorded distance among the three datasets that provide distance information.

- **High data retention through conservative cleaning:** The pipeline retains **99.9904%** (`26,255,988` records) of the original dataset. Of the `2,526` removed records, `2,519` were exact full-row duplicates and only `7` were excluded by additional cleaning rules. The approach prioritizes preserving valid records and retaining anomalies for transparent analysis.

- **Different weekday and weekend patterns across services:** Yellow Taxi (**+2.84%**) and HVFHV (**+11.44%**) show higher average daily trip volumes on weekends. Green Taxi (**-18.81%**) and For-Hire Vehicle (**-30.56%**) show lower weekend averages. Yellow Taxi, Green Taxi, and HVFHV reach their hourly trip peaks at **18:00**, while FHV peaks at **09:00**.

- **Differences between means and medians in operational metrics:** Several duration and speed measures have arithmetic means substantially above their medians. For example, Green Taxi speed has a mean of `34.87 mph` and a median of `10.31 mph`, while FHV trip duration has a mean of `36.43 minutes` and a median of `19.00 minutes`. These differences indicate positively skewed distributions and support the use of medians and percentiles alongside averages.

### Executive Operational KPIs

*Cleaned and transformed dataset baseline.*

| KPI | Result | Coverage & Scope |
| :--- | :---: | :--- |
| **Total Trips** | 26,255,988 | All four NYC TLC mobility services |
| **Total Trip Duration** | 9,001,752.19 hours | All four NYC TLC mobility services |
| **Total Recorded Distance** | 119,174,931.49 miles | Yellow Taxi, Green Taxi, and HVFHV; FHV does not provide distance |
| **Recorded Passenger Count** | 3,107,746 | Sum of trip-level `passenger_count` in Yellow and Green Taxi; not unique individuals |

---

## Data Source

All datasets originate from the official **[NYC Taxi & Limousine Commission (TLC) Trip Record Data](https://www.nyc.gov/site/tlc/about/tlc-trip-record-data.page)** portal and correspond to the August 2026 release. The source files are provided in compressed Apache Parquet format.

The project analyzes four service categories:

| Dataset | Description | Source File |
| :--- | :--- | :--- |
| **Yellow Taxi** | Medallion taxicabs providing street-hail services | `yellow_tripdata_2026-08.parquet` |
| **Green Taxi** | Street-hail livery vehicles operating under TLC regulations | `green_tripdata_2026-08.parquet` |
| **For-Hire Vehicle (FHV)** | Traditional pre-arranged for-hire vehicle services and affiliated bases | `fhv_tripdata_2026-08.parquet` |
| **High-Volume For-Hire Vehicle (HVFHV)** | High-volume for-hire vehicle services | `fhvhv_tripdata_2026-08.parquet` |

### Direct Dataset Downloads

The following links point directly to the Parquet files used in this project:

- [Yellow Taxi — August 2026](https://d37ci6vzurychx.cloudfront.net/trip-data/yellow_tripdata_2026-08.parquet)
- [Green Taxi — August 2026](https://d37ci6vzurychx.cloudfront.net/trip-data/green_tripdata_2026-08.parquet)
- [For-Hire Vehicle — August 2026](https://d37ci6vzurychx.cloudfront.net/trip-data/fhv_tripdata_2026-08.parquet)
- [High-Volume For-Hire Vehicle — August 2026](https://d37ci6vzurychx.cloudfront.net/trip-data/fhvhv_tripdata_2026-08.parquet)

**Data provenance note:** TLC trip records are submitted by authorized technology providers and bases. The TLC does not guarantee the accuracy or completeness of submitted records. Findings should therefore be interpreted as analysis of reported trip records rather than a complete representation of all NYC mobility activity.

---

## Architecture & Pipeline Design

The project uses DuckDB to query compressed Apache Parquet files directly from disk through persistent logical SQL views. Raw source files are not imported into persistent database tables.

Cleaned and transformed datasets are materialized as session-scoped temporary tables. These temporary tables remain available throughout the corresponding pipeline execution, allowing downstream SQL scripts to reuse intermediate results without permanently storing additional copies.

```text
NYC TLC Trip Record Data
          │
          ▼
   run.sh Orchestrator
   ├── Dependency resolution
   ├── Dataset downloads
   └── Execution logging
          │
          ▼
     data/raw/*.parquet
          │
          ▼
 [Phase 01: Data Ingestion]
          │
          ▼
    Logical SQL Views
       (main.*_raw)
          │
          ▼
 [Phase 02: Data Profiling]
          │
          ▼
 [Phase 03: Data Quality]
          │
          ▼
 [Phase 04: Data Cleaning]
          │
          ▼
    Temporary Tables
       (*_clean)
          │
          ▼
 [Phase 05: Data Transformation]
          │
          ▼
    Temporary Tables
    (*_transformed)
          │
          ▼
 [Phase 06: Exploratory Data Analysis]
          │
          ▼
  Analytical Modules & Executive KPIs
```

### Pipeline Phases

| Phase | Description | SQL Scripts |
| :--- | :--- | :---: |
| **01 - Data Ingestion** | Parquet inspection and creation of logical raw views | 2 |
| **02 - Data Profiling** | Dataset overview, schema exploration, NULL analysis, distinct values, and statistical distributions | 5 |
| **03 - Data Quality** | Duplicate analysis, domain validation, range validation, temporal validation, and consistency checks | 8 |
| **04 - Data Cleaning** | Conservative filtering, exact duplicate removal, and cleaning reconciliation | 5 |
| **05 - Data Transformation** | Calendar attributes, trip duration, operational intervals, and derived speed metrics | 5 |
| **06 - Exploratory Data Analysis** | Database, dimensions, dates, measures, magnitude, ranking, and executive insights | 18 |
| **TOTAL** | **Six phases** | **43** |

### Engineering & Orchestration Highlights

- **Automated workflow orchestration (`run.sh`):** A Bash script supports execution of the full pipeline, individual phase directories, and individual SQL scripts.

- **Dependency resolution:** The orchestrator checks whether the persistent raw views are available and executes the ingestion scripts when necessary. It also resolves the cleaning and transformation prerequisites required by downstream phases and summary scripts.

- **Single-session SQL execution:** All scripts belonging to a selected target and its required dependencies are concatenated and executed through one DuckDB connection. This preserves access to session-scoped temporary tables during that execution.

- **Automated dataset downloads:** Missing or empty source files are downloaded from the TLC distribution endpoint. Existing non-empty files are reused. Downloads use retries and a temporary file before being moved to their destination. The script checks that the downloaded file is non-empty; it does not perform checksum-based integrity verification.

- **Per-script audit logging:** SQL output and execution timings are captured in timestamped log files under `logs/`, organized according to the SQL directory structure.

- **Efficient SQL aggregations:** Uses DuckDB features such as `GROUPING SETS`, `UNPIVOT INCLUDE NULLS`, window functions, and column expressions (`COLUMNS(*)`) to support multi-dimensional analysis and statistical calculations.

- **Schema-aware query design:** Analytical queries account for differences in available fields across datasets. For example, the project avoids unnecessary full-row duplicate scans on HVFHV after the quality assessment identified no exact duplicates in that dataset.

- **Automated reconciliation checks:** Cleaning and transformation summary scripts execute validation queries to verify record counts and consistency across the four datasets.

---

## Dataset Baseline & Pipeline Retention

The following table summarizes the record counts before and after cleaning and transformation.

| Service Category | Raw Records | Exact Duplicates Removed | Additional Rule-Based Exclusions | Cleaned & Transformed Records | Retention (%) |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **High-Volume For-Hire Vehicle** | 20,493,480 | 0 | 0 | 20,493,480 | 100.0000% |
| **Yellow Taxi** | 3,336,716 | 7 | 4 | 3,336,705 | 99.9997% |
| **For-Hire Vehicle** | 2,387,631 | 2,512 | 1 | 2,385,118 | 99.8947% |
| **Green Taxi** | 40,687 | 0 | 2 | 40,685 | 99.9951% |
| **TOTAL** | **26,258,514** | **2,519** | **7** | **26,255,988** | **99.9904%** |

The cleaning strategy is deliberately conservative: exact duplicates and a small number of records meeting explicit exclusion rules are removed, while other anomalies and edge cases are retained for analysis.

---

## Repository Structure

```text
NYC-Mobility-Analytics/
├── data/                                 # Local datasets & DuckDB catalog (ignored by Git)
│   ├── raw/                              # NYC TLC Parquet source files
│   └── processed/                        # DuckDB catalog with persistent logical raw views
├── logs/                                 # Timestamped per-script audit logs & query timings
├── sql/
│   ├── 01_data_ingestion/                # Parquet inspection & logical view definitions (2 scripts)
│   ├── 02_data_profiling/                # Schema, NULL, cardinality & statistical profiling (5 scripts)
│   ├── 03_data_quality/                  # Domain, range, temporal, duplicate & consistency audits (8 scripts)
│   ├── 04_data_cleaning/                 # Conservative filtering, deduplication & audit summary (5 scripts)
│   ├── 05_data_transformation/           # Calendar, duration, operational interval & speed features (5 scripts)
│   └── 06_exploratory_data_analysis/     # 7 analytical modules & executive KPI consolidation (18 scripts)
├── run.sh                                # Bash orchestrator, downloader, dependency resolver & logger
└── README.md
```

---

## Project Documentation

Each pipeline phase and analytical subsection maintains its own detailed `README.md`, including execution commands, results, and methodological notes.

| Phase / Section | Documentation | Scripts |
| :--- | :--- | :---: |
| **01 - Data Ingestion** | [README](sql/01_data_ingestion/README.md) | 2 |
| **02 - Data Profiling** | [README](sql/02_data_profiling/README.md) | 5 |
| **03 - Data Quality** | [README](sql/03_data_quality/README.md) | 8 |
| **04 - Data Cleaning** | [README](sql/04_data_cleaning/README.md) | 5 |
| **05 - Data Transformation** | [README](sql/05_data_transformation/README.md) | 5 |
| **06 - Exploratory Data Analysis (Overview)** | [README](sql/06_exploratory_data_analysis/README.md) | 18 |
| ├── `01_database_exploration` | [README](sql/06_exploratory_data_analysis/01_database_exploration/README.md) | 3 |
| ├── `02_dimensions_exploration` | [README](sql/06_exploratory_data_analysis/02_dimensions_exploration/README.md) | 3 |
| ├── `03_date_exploration` | [README](sql/06_exploratory_data_analysis/03_date_exploration/README.md) | 3 |
| ├── `04_measures_exploration` | [README](sql/06_exploratory_data_analysis/04_measures_exploration/README.md) | 3 |
| ├── `05_magnitude` | [README](sql/06_exploratory_data_analysis/05_magnitude/README.md) | 2 |
| ├── `06_ranking` | [README](sql/06_exploratory_data_analysis/06_ranking/README.md) | 3 |
| └── `07_insights_and_conclusions` | [README](sql/06_exploratory_data_analysis/07_insights_and_conclusions/README.md) | 1 |

---

## Technologies & Documentation

| Technology | Purpose | Official Documentation |
| :--- | :--- | :--- |
| **SQL** | Data querying, validation, transformation, and analysis | [DuckDB SQL Introduction](https://duckdb.org/docs/stable/sql/introduction) |
| **DuckDB** | Analytical SQL engine and persistent database catalog | [DuckDB Documentation](https://duckdb.org/docs/) |
| **Apache Parquet** | Columnar source data format | [Apache Parquet Documentation](https://parquet.apache.org/docs/) |
| **Bash** | Workflow orchestration and execution automation | [GNU Bash Reference Manual](https://www.gnu.org/software/bash/manual/) |
| **curl** | Automated dataset downloads | [curl Documentation](https://curl.se/docs/) |
| **awk** | SQL output processing and audit log routing | [GNU Awk User's Guide](https://www.gnu.org/software/gawk/manual/) |
| **Git** | Version control | [Git Documentation](https://git-scm.com/doc) |

---

## Getting Started

### Prerequisites

- **DuckDB CLI:** A version compatible with the SQL features used throughout the project.
- **Bash**
- **curl**
- **awk**
- Standard Unix utilities, including `find`, `sort`, `grep`, `tr`, `date`, and `mkdir`.

The `run.sh` script checks for the presence of `duckdb`, `curl`, and `awk`. It does not enforce specific minimum versions of Bash or DuckDB; compatibility depends on the SQL features and shell functionality used by the project.

### Running the Pipeline

The orchestrator initializes the required directories and downloads the four NYC TLC Parquet datasets when their local files are missing or empty.

```bash
# Make the orchestrator executable
chmod +x run.sh

# Run the complete end-to-end pipeline (Phases 01 through 06)
./run.sh

# Run a specific phase
./run.sh sql/03_data_quality

# Run a specific analytical section
./run.sh sql/06_exploratory_data_analysis/03_date_exploration

# Run an individual SQL script
# Required ingestion, cleaning, and transformation dependencies
# are resolved automatically where applicable.
./run.sh sql/06_exploratory_data_analysis/07_insights_and_conclusions/01_executive_kpis.sql
```

### Execution Notes

- The full workflow executes the SQL scripts in directory order within a single DuckDB session.
- A selected phase or individual script is also executed with its required dependencies in one DuckDB session.
- Temporary cleaned and transformed tables are available during that execution but are not persisted as permanent database tables.
- Persistent logical raw views are stored in the DuckDB catalog at `data/processed/nyc_mobility.duckdb`.
- Execution logs are generated under `logs/`, following the SQL directory hierarchy.

---

## Methodological Principles

- **Immutability of Source Data:** Raw Parquet files are not modified. Logical views are stored in `data/processed/nyc_mobility.duckdb`, while cleaned and transformed datasets are materialized as temporary tables during pipeline execution.

- **No Arbitrary Imputation:** Structural `NULL` values, such as missing FHV pickup locations, and negative monetary entries are preserved and quantified rather than automatically imputed or silently removed.

- **Conservative Data Cleaning:** Records are excluded only when they meet explicit duplicate-removal or rule-based cleaning criteria. Other anomalies and edge cases remain available for analysis.

- **Schema-Aware Comparisons:** Metrics are compared only where the underlying fields and definitions support meaningful comparisons. For example, `passenger_count` is available for Yellow and Green Taxi, HVFHV distinguishes `base_passenger_fare` from `driver_pay`, and FHV does not provide trip distance or fare breakdown fields.

- **Distribution-Aware Analysis:** Means are interpreted alongside medians and percentiles to account for differences in distribution shape and the influence of extreme values.

- **Transparent Anomaly Treatment:** Negative operational intervals, unusual trip measurements, and financial anomalies are quantified rather than assigned causes that cannot be established from the available fields.

---

## Limitations

- **Temporal Coverage Spillover:** Although the selected release targets August 2026, Yellow Taxi (`14` records) and Green Taxi (`12` records) contain a small number of July 2026 pickup records. Calendar-normalized analyses explicitly restrict the period to `2026-08-01` through `2026-08-31`.

- **Incomplete Cross-Service Schemas:** FHV records do not provide trip distance, fare breakdowns, or passenger counts. HVFHV does not provide a trip-level passenger count comparable to the Yellow and Green Taxi fields.

- **Retained Edge Cases & Extreme Values:** Zero-distance trips, zero-duration trips, unusual speed and distance values, and negative financial entries are retained in the cleaned dataset unless they meet an explicit exclusion rule. These records can affect unadjusted averages and cumulative measures.

- **Operational Interval Anomalies:** Negative HVFHV time intervals are retained and quantified. The available data do not establish their underlying causes.

- **Metric Comparability:** Distance, passenger, and financial metrics have different levels of coverage across the four services. Cross-service comparisons must account for these schema differences.

- **Data Reporting Limitations:** TLC trip records are submitted by authorized providers and bases, and their accuracy and completeness are not guaranteed by the TLC.

- **Scope of Urban Mobility:** The datasets cover TLC-regulated taxi and for-hire vehicle trips. They do not represent subway, bus, ferry, cycling, private vehicle, or all other forms of mobility across New York City.