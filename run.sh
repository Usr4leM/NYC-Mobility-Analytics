#!/usr/bin/env bash

# =============================================================================
# PROJECT:   NYC-Mobility-Analytics
# SCRIPT:    run.sh
# ENGINE:    DuckDB + Bash
#
# OBJECTIVE:
# Reproducible analytical workflow orchestrator, dependency resolver, and
# per-script audit logger for the NYC TLC EDA project.
#
# USAGE:
# ./run.sh                                             # Run full workflow
# ./run.sh sql/03_data_quality                         # Run a specific stage
# ./run.sh sql/02_data_profiling/03_null_analysis.sql  # Run a single script
# =============================================================================

set -Eeuo pipefail

# 1. Project configuration
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PROJECT_ROOT"

RAW_DIR="data/raw"
DB_DIR="data/processed"
DB_PATH="$DB_DIR/nyc_mobility.duckdb"
SQL_ROOT="sql"
LOG_ROOT="logs"

TARGET="${1:-all}"
CURRENT_TMP_FILE=""

# 2. Cleanup temporary downloads & restore terminal state
cleanup() {
    if [[ -n "$CURRENT_TMP_FILE" ]]; then
        rm -f "$CURRENT_TMP_FILE"
    fi
    if [[ -t 1 ]] && command -v tput >/dev/null 2>&1; then
        tput cnorm || true
    fi
}
trap cleanup EXIT

# 3. Check dependencies
for cmd in duckdb curl awk; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "ERROR: Required dependency '$cmd' is not installed."
        exit 1
    fi
done

# 4. Initialize project directories
mkdir -p \
    "$RAW_DIR/yellow_taxi" \
    "$RAW_DIR/green_taxi" \
    "$RAW_DIR/for_hire_vehicle" \
    "$RAW_DIR/high_volume_for_hire_vehicle" \
    "$DB_DIR" \
    "$LOG_ROOT"

# 5. Download source datasets when missing
ensure_datasets() {

    local base_url="https://d37ci6vzurychx.cloudfront.net/trip-data"

    local datasets=(
        "yellow_taxi|yellow_tripdata_2026-08.parquet"
        "green_taxi|green_tripdata_2026-08.parquet"
        "for_hire_vehicle|fhv_tripdata_2026-08.parquet"
        "high_volume_for_hire_vehicle|fhvhv_tripdata_2026-08.parquet"
    )

    for entry in "${datasets[@]}"; do

        local folder="${entry%%|*}"
        local file="${entry##*|}"
        local dest="$RAW_DIR/$folder/$file"
        local tmp="${dest}.tmp"

        if [[ -s "$dest" ]]; then
            echo "Dataset already exists: $dest"
            continue
        fi

        echo "Downloading: $file"
        CURRENT_TMP_FILE="$tmp"

        if [[ -t 1 ]] && command -v tput >/dev/null 2>&1; then
            tput civis || true
        fi

        curl -f -L --retry 3 --connect-timeout 30 --progress-bar \
            "$base_url/$file" -o "$tmp"

        if [[ -t 1 ]] && command -v tput >/dev/null 2>&1; then
            tput cnorm || true
        fi

        if [[ ! -s "$tmp" ]]; then
            echo "ERROR: Downloaded file is empty: $file"
            return 1
        fi

        mv -f "$tmp" "$dest"
        CURRENT_TMP_FILE=""

        echo "Download completed: $dest"

    done
}

# 6. Prepare audit log file for a SQL script
create_audit_log() {

    local sql_file="$1"
    local stage="${sql_file#"$SQL_ROOT"/}"
    local log_dir="$LOG_ROOT/$(dirname "$stage")"
    local name
    name="$(basename "$sql_file" .sql)"
    local timestamp
    timestamp="$(date +"%Y%m%d_%H%M%S")"
    local log_file="$log_dir/${name}_${timestamp}.log"

    mkdir -p "$log_dir"

    {
        echo "=============================================================="
        echo "NYC MOBILITY ANALYTICS - AUDIT LOG"
        echo "SCRIPT:    $sql_file"
        echo "TIMESTAMP: $(date '+%Y-%m-%d %H:%M:%S')"
        echo "=============================================================="
        echo ""
    } > "$log_file"

    echo "$log_file"
}

# 7. Resolve dependencies for a target (file or directory)
get_dependencies() {

    local target_path="${1%/}"
    DEPS=()

    # Full workflow already runs everything in order without extra dependencies
    [[ "$target_path" == "$SQL_ROOT" ]] && return 0

    # A. Permanent dependency: 01_data_ingestion (only if raw views do not exist yet)
    if [[ "$target_path" != "$SQL_ROOT/01_data_ingestion"* ]]; then
        local has_raw
        has_raw="$(duckdb "$DB_PATH" -noheader -list -c \
            "SELECT COUNT(*) FROM duckdb_views() WHERE view_name = 'yellow_taxi_raw';" 2>/dev/null | tr -d '\r' || echo "0")"

        if [[ "$has_raw" -eq 0 ]]; then
            while IFS= read -r -d '' f; do
                DEPS+=("$f")
            done < <(find "$SQL_ROOT/01_data_ingestion" -type f -name "*.sql" -print0 | sort -z)
        fi
    fi

    # B. Temporary dependencies for single summary file inside 04_data_cleaning
    if [[ "$target_path" == "$SQL_ROOT/04_data_cleaning/05_cleaning_summary.sql" ]]; then
        for f in "$SQL_ROOT/04_data_cleaning"/0[1-4]_*.sql; do
            [[ -f "$f" ]] && DEPS+=("$f")
        done
    fi

    # C. Temporary dependencies for 05_data_transformation (stage or single file)
    if [[ "$target_path" == "$SQL_ROOT/05_data_transformation"* ]]; then
        for f in "$SQL_ROOT/04_data_cleaning"/0[1-4]_*.sql; do
            [[ -f "$f" ]] && DEPS+=("$f")
        done
        if [[ "$target_path" == "$SQL_ROOT/05_data_transformation/05_transformation_summary.sql" ]]; then
            for f in "$SQL_ROOT/05_data_transformation"/0[1-4]_*.sql; do
                [[ -f "$f" ]] && DEPS+=("$f")
            done
        fi
    fi

    # D. Temporary dependencies for 06_exploratory_data_analysis (stage or single file)
    if [[ "$target_path" == "$SQL_ROOT/06_exploratory_data_analysis"* ]]; then
        for f in "$SQL_ROOT/04_data_cleaning"/0[1-4]_*.sql; do
            [[ -f "$f" ]] && DEPS+=("$f")
        done
        for f in "$SQL_ROOT/05_data_transformation"/0[1-4]_*.sql; do
            [[ -f "$f" ]] && DEPS+=("$f")
        done
    fi
}

# 8. Execute target (single SQL script or directory) in ONE DuckDB session
run_target() {

    local target_path="${1%/}"

    get_dependencies "$target_path"

    local all_scripts=()
    local all_logs=()

    for dep in ${DEPS[@]+"${DEPS[@]}"}; do
        all_scripts+=("$dep")
        all_logs+=("$(create_audit_log "$dep")")
    done

    if [[ -d "$target_path" ]]; then
        echo "Running stage: $target_path"
        local found=false
        while IFS= read -r -d '' file; do
            found=true
            all_scripts+=("$file")
            all_logs+=("$(create_audit_log "$file")")
        done < <(find "$target_path" -type f -name "*.sql" -print0 | sort -z)

        if [[ "$found" == false ]]; then
            echo "No SQL scripts found in $target_path."
            return 0
        fi
    else
        all_scripts+=("$target_path")
        all_logs+=("$(create_audit_log "$target_path")")
    fi

    local last_index=$(( ${#all_scripts[@]} - 1 ))
    local last_script="${all_scripts[$last_index]}"
    local last_log="${all_logs[$last_index]}"

    set +e
    {
        for i in "${!all_scripts[@]}"; do
            printf "\n-- __LOG_SPLIT__:%s|%s\n" "${all_scripts[$i]}" "${all_logs[$i]}"
            cat "${all_scripts[$i]}"
            printf "\n"
        done
    } | duckdb -bail -echo -box \
        -cmd ".timer on" \
        -cmd ".nullvalue 'NULL'" \
        "$DB_PATH" 2>&1 | awk '
        BEGIN {
            out = ""
            script = ""
        }
        {
            gsub(/\r$/, "")
        }
        /^-- __LOG_SPLIT__:/ {
            if (out != "") {
                print "SUCCESS: " script > "/dev/stderr"
                print "Audit log: " out > "/dev/stderr"
                close(out)
            }
            payload = substr($0, 18)
            sep = index(payload, "|")
            script = substr(payload, 1, sep - 1)
            out = substr(payload, sep + 1)

            print "" > "/dev/stderr"
            print "Running: " script > "/dev/stderr"
            next
        }
        {
            if (out != "") {
                print $0 >> out
                fflush(out)
            }
        }
        END {
            if (out != "") close(out)
        }
    '
    local duck_status=${PIPESTATUS[1]}
    set -e

    if [[ $duck_status -eq 0 ]]; then
        echo "SUCCESS: $last_script"
        echo "Audit log: $last_log"

        if [[ -d "$target_path" ]]; then
            echo "Stage completed: $target_path"
        fi

        # Display query results when executing an individual script
        if [[ -f "$TARGET" ]]; then
            echo "Displaying SQL result tables..."

            if command -v less >/dev/null 2>&1; then
                grep -E '^[┌│├└]|^Run Time' "$last_log" | less -S
            else
                grep -E '^[┌│├└]|^Run Time' "$last_log"
            fi
        fi

    else
        echo "ERROR: Execution failed. Check latest audit log in $LOG_ROOT/"

        if [[ -n "$last_log" && -f "$last_log" ]]; then
            if command -v less >/dev/null 2>&1; then
                less -S "$last_log"
            else
                cat "$last_log"
            fi
        fi

        return 1
    fi
}

# 9. Main execution

if [[ ! -d "$SQL_ROOT" ]]; then
    echo "ERROR: SQL directory not found."
    exit 1
fi

# Validate target before downloading datasets
if [[ "$TARGET" != "all" ]]; then

    if [[ ! -d "$TARGET" && ! -f "$TARGET" ]]; then
        echo "ERROR: Target does not exist: $TARGET"
        exit 1
    fi

    if [[ "$TARGET" != "$SQL_ROOT/"* && "$TARGET" != "$SQL_ROOT" ]]; then
        echo "ERROR: Target must be inside $SQL_ROOT/"
        exit 1
    fi

    if [[ -f "$TARGET" && "$TARGET" != *.sql ]]; then
        echo "ERROR: Target must be a SQL script."
        exit 1
    fi

fi

ensure_datasets

if [[ "$TARGET" == "all" ]]; then

    echo "Starting NYC Mobility Analytics workflow..."
    run_target "$SQL_ROOT"
    echo "Analysis workflow completed successfully."

else

    run_target "$TARGET"

fi