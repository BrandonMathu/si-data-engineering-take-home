"""
Savannah Informatics Data Engineering Assessment - Pipeline Runner

Usage:  python run_pipeline.py [--db PATH]

Builds the full analytics pipeline in three stages (raw, staging, marts),
runs validation tests after each stage, and executes the analysis queries.
The pipeline is idempotent: every table uses CREATE OR REPLACE, so rerunning
produces the same result without manual cleanup.

Stage gates: if any test returns FAIL the pipeline stops immediately.
WARN-level tests log a warning but allow the pipeline to continue.
"""

import argparse
import sys
import time
import os
import re
import duckdb


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

def log(stage, message, level="INFO"):
    timestamp = time.strftime("%Y-%m-%d %H:%M:%S")
    print(f"[{timestamp}] [{level}] [{stage}] {message}")


def strip_line_comments(sql):
    """Remove -- line comments so semicolons inside comments don't break splitting."""
    return re.sub(r'--[^\n]*', '', sql)


def split_statements(sql):
    """Split SQL text into executable statements, ignoring comment-embedded semicolons."""
    cleaned = strip_line_comments(sql)
    parts = cleaned.split(";")
    return [s.strip() for s in parts if s.strip()]


def run_sql_file(con, path, stage):
    """Execute every statement in a SQL file."""
    sql = open(path).read()
    for stmt in split_statements(sql):
        con.execute(stmt)
    log(stage, f"  {os.path.basename(path)}")


def run_tests(con, path, stage):
    """
    Run a test file. Each test returns (test_name, severity, passed, detail).
    severity is 'FAIL' or 'WARN'. passed is a boolean.
    Returns counts of PASS, WARN, FAIL.
    """
    sql = open(path).read()
    cleaned = strip_line_comments(sql)

    # Split and keep only statements with SELECT
    parts = cleaned.split(";")
    queries = []
    for part in parts:
        body = part.strip()
        if body and "SELECT" in body.upper():
            queries.append(body)

    pass_count = warn_count = fail_count = 0

    for q in queries:
        try:
            rows = con.execute(q).fetchall()
            for row in rows:
                test_name = row[0]
                severity = row[1]
                passed = row[2]
                detail = row[3] if len(row) > 3 else ""

                if passed:
                    pass_count += 1
                    log(stage, f"  PASS  {test_name} - {detail}")
                elif severity == "WARN":
                    warn_count += 1
                    log(stage, f"  WARN  {test_name} - {detail}", level="WARN")
                else:
                    fail_count += 1
                    log(stage, f"  FAIL  {test_name} - {detail}", level="ERROR")
        except Exception as e:
            fail_count += 1
            log(stage, f"  FAIL  (query error: {e})", level="ERROR")

    return pass_count, warn_count, fail_count


# ---------------------------------------------------------------------------
# Pipeline stages
# ---------------------------------------------------------------------------

RAW_FILES = [
    "raw_schemes.sql",
    "raw_members.sql",
    "raw_providers.sql",
    "raw_claims.sql",
    "raw_claim_lines.sql",
    "raw_claim_status_events.sql",
]

STAGING_FILES = [
    "stg_schemes.sql",
    "stg_providers.sql",
    "stg_claim_lines.sql",
    "stg_claim_status_events.sql",
    "stg_members.sql",
    "stg_claims.sql",
]

MART_FILES = [
    "dimensions.sql",
    "fact_claims.sql",
    "fact_claim_lines.sql",
    "fact_claim_status_history.sql",
]

def get_analysis_files():
    """Discover analysis queries. Fails if analysis/ is missing or empty."""
    if not os.path.isdir("analysis"):
        log("ANALYSIS", "analysis/ directory not found - cannot continue.", level="ERROR")
        sys.exit(1)
    files = sorted(f for f in os.listdir("analysis") if f.endswith(".sql"))
    if not files:
        log("ANALYSIS", "No .sql files found in analysis/ - cannot continue.", level="ERROR")
        sys.exit(1)
    return files


def run_stage(con, stage_name, sql_dir, file_list, test_path):
    """Run SQL files for a stage, then validate with tests. Stops on FAIL."""
    log(stage_name, f"Building {stage_name} layer...")
    for f in file_list:
        run_sql_file(con, os.path.join(sql_dir, f), stage_name)

    log(stage_name, f"Running {stage_name} tests...")
    p, w, f = run_tests(con, test_path, stage_name)
    log(stage_name, f"Results: {p} PASS, {w} WARN, {f} FAIL")

    if f > 0:
        log(stage_name, "FAIL tests detected - pipeline stopped.", level="ERROR")
        sys.exit(1)

    log(stage_name, f"{stage_name} stage complete.")
    return p, w


# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------

def main():
    parser = argparse.ArgumentParser(description="Run the analytics pipeline.")
    parser.add_argument(
        "--db",
        default=":memory:",
        help="DuckDB database path. Default :memory: (ephemeral).",
    )
    args = parser.parse_args()

    start = time.time()
    log("PIPELINE", "Starting analytics pipeline")
    log("PIPELINE", f"Database: {args.db}")
    log("PIPELINE", f"DuckDB version: {duckdb.__version__}")

    con = duckdb.connect(args.db)

    # Stage 1: Raw
    run_stage(con, "RAW", "sql/raw", RAW_FILES, "tests/test_raw.sql")

    # Stage 2: Staging
    run_stage(con, "STAGING", "sql/staging", STAGING_FILES, "tests/test_staging.sql")

    # Stage 3: Marts
    run_stage(con, "MARTS", "sql/marts", MART_FILES, "tests/test_marts.sql")

    # Stage 4: Analysis queries
    analysis_files = get_analysis_files()
    log("ANALYSIS", "Running analysis queries...")
    for f in analysis_files:
        path = os.path.join("analysis", f)
        try:
            sql = open(path).read()
            result = con.execute(sql)
            columns = [desc[0] for desc in result.description]
            rows = result.fetchall()
            log("ANALYSIS", f"  {f}: {len(rows)} rows returned")
            # Print column headers and rows
            print()
            print(f"--- {f} ---")
            print("  ".join(f"{c:<20s}" for c in columns))
            print("-" * (22 * len(columns)))
            for row in rows:
                print("  ".join(f"{str(v):<20s}" for v in row))
            print()
        except Exception as e:
            log("ANALYSIS", f"  {f}: ERROR - {e}", level="ERROR")
            sys.exit(1)
    log("ANALYSIS", "All analysis queries executed successfully.")

    elapsed = round(time.time() - start, 1)
    log("PIPELINE", f"Pipeline complete in {elapsed}s")
    con.close()


if __name__ == "__main__":
    main()
