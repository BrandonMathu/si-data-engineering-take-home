# Savannah Informatics - Data Engineering Assessment

Health insurance claims analytics pipeline built with **DuckDB** and **SQL**, orchestrated by a lightweight Python runner.

---

## Quick Start

**Prerequisites:** Python 3.11+ and pip.

```bash
git clone <repo-url> && cd savannah_info_takehome
# Place the six CSV files in data/ (the directory is gitignored)
pip install -r requirements.txt
python run_pipeline.py
```

That single command:
1. Creates an in-memory DuckDB database
2. Ingests all six CSVs into raw tables (preserving original values as strings)
3. Builds cleaned, typed staging tables with data-quality tests at each gate
4. Constructs dimensional mart tables (four dimensions, three facts)
5. Runs all 56 data-quality tests (stops on any FAIL)
6. Executes the eight analytical queries and prints results

A second run produces identical output - every table uses `CREATE OR REPLACE`, making the pipeline fully idempotent.

No external services, Docker, or database servers required. The entire pipeline runs in-process.

---

## Project Structure

```
savannah_info_takehome/
  data/                     # Source CSVs (6 files, .gitignored)
  sql/
    raw/                    # Raw ingestion (all_varchar=true)
    staging/                # Cleaned, typed, standardized
    marts/                  # Dimensional model (star schema)
  analysis/                 # 8 analytical SQL queries
  tests/
    test_raw.sql            # 18 raw-layer tests
    test_staging.sql        # 19 staging-layer tests (3 expected WARNs)
    test_marts.sql          # 19 mart-layer tests
  run_pipeline.py           # Single-command orchestrator
  requirements.txt          # duckdb==2.0.1
```

---

## Architecture: Three-Layer Pipeline

### Layer 1 - Raw

Each CSV is loaded with `read_csv('...', all_varchar=true)`, preserving every value as a string exactly as it appears in the source file. No transformation happens here. This gives us an auditable landing zone and catches upstream schema changes before they silently corrupt downstream tables.

### Layer 2 - Staging

Staging applies type casting, cleaning, and standardization:

- **Type safety:** Dates cast to DATE, timestamps to TIMESTAMP, monetary amounts to DECIMAL(12,2) (not FLOAT - we avoid floating-point rounding on currency), counts to INTEGER.
- **County standardization:** A CASE WHEN mapping normalizes the seven known county values to title case (DuckDB lacks an INITCAP function). Unknown values pass through unchanged, triggering a WARN test.
- **Duplicate detection:** Claims sharing (member_id, provider_id, service_date, claim_amount) are flagged. The earliest-submitted claim (by submitted_at, with claim_id as tiebreaker) is the keeper. Duplicates are retained and flagged rather than deleted, since downstream queries need them for the duplicate-detection analysis (Q6).
- **Approval outcome derivation:** NULL approved_amount means pending, 0.00 means denied, positive means approved. A derived `approval_outcome` column encodes this.
- **Current status:** Each claim's current status is derived from the latest status event (ordered by changed_at DESC, event_id DESC), avoiding reliance on any single snapshot column.
- **Turnaround metrics:** `days_to_decision` measures calendar days from submitted_at to the first approved or rejected event. `days_to_payment` measures calendar days from submitted_at to the first paid event.

**Execution order matters:** stg_schemes and stg_providers run first because stg_members and stg_claims depend on them for joins and lookups.

### Layer 3 - Marts (Dimensional Model)

A star schema with four dimension tables and three fact tables. All SQL, no pandas.

---

## Data Model

### Dimension Tables

| Table | Grain | Rows | Purpose |
|---|---|---|---|
| **dim_date** | One row per calendar date | 365 | Full 2026 calendar. Enables month-complete grids for trend analysis. |
| **dim_member** | One row per member | 200 | Member demographics plus denormalized scheme info. |
| **dim_provider** | One row per provider | 12 | Provider name, type, county, KMPDC level. |
| **dim_scheme** | One row per scheme | 5 | Scheme name, payer, plan tier. Kept as a standalone dimension for scheme-level aggregations. |

### Fact Tables

| Table | Grain | Rows | Key Measures |
|---|---|---|---|
| **fact_claims** | One row per claim (including flagged duplicates) | 530 | claim_amount, approved_amount, approval_outcome, days_to_decision, days_to_payment, is_duplicate |
| **fact_claim_lines** | One row per claim line item | 1,330 | quantity, unit_price, line_amount, line_amount_expected (qty * price), line_adjustment |
| **fact_claim_status_history** | One row per status event | 1,768 | status, changed_at, hours_since_previous, event_rank |

**Why fact_claims includes duplicates:** Flagged duplicates (is_duplicate = true) are kept in the fact table so that Q6 (duplicate detection) can report all claim IDs in each duplicate group. All other analytical queries filter them out with `WHERE NOT is_duplicate` or use the fact_claims table knowing its grain.

**Why claim_amount is the source of truth:** The assignment specifies that claim_amount on the header is the authoritative total. We compute claim_line_total (sum of line amounts) separately for discrepancy detection, but claim_amount drives approved-spend analyses.

### Key Design Decisions

1. **DECIMAL(12,2) for money, never FLOAT.** Floating-point arithmetic introduces rounding errors on currency values.
2. **member_age_at_service on fact_claims, not age on dim_member.** Age is relative to a point in time. Anchoring to service_date gives the correct age at the time of each claim.
3. **Scheme denormalized into dim_member AND kept as dim_scheme.** The 1:1 member-to-scheme relationship in this dataset makes dim_member a convenient join point, while dim_scheme enables scheme-level queries (Q2) without routing through members.
4. **Pre-computed turnaround metrics.** days_to_decision and days_to_payment sit on fact_claims as pre-computed columns, avoiding repeated window functions across multiple analytical queries.
5. **No surrogate keys.** DuckDB handles natural-key DATE joins efficiently. At this data scale, integer surrogate keys add complexity without benefit.
6. **dim_date covers all of 2026.** A full calendar year ensures the monthly trend query (Q5) can produce a complete 12-month grid per scheme, even for months with zero claims.

---

## Historical Scheme Membership (SCD Type 2)

The assignment notes that members can move between schemes, but this export contains only each member's current scheme assignment.

**Current limitation:** Claims are attributed to the member's current scheme. If a member moved from Scheme A to Scheme B in June, all their claims (including January-May ones filed under Scheme A) now appear under Scheme B. This can skew scheme-level spend and utilization metrics.

**Recommended design - SCD Type 2 on dim_member:**

Add `effective_from` and `effective_to` date columns to dim_member. Each scheme change produces a new row:

```
member_id | scheme_id | effective_from | effective_to
M001      | S1        | 2025-01-01     | 2026-05-31
M001      | S2        | 2026-06-01     | 9999-12-31
```

Claims would join on `member_id` AND `service_date BETWEEN effective_from AND effective_to`, attributing each claim to the scheme that was active when care was delivered.

**Cost of this design:**
- dim_member grows from one row per member to one row per member-scheme assignment. With 200 members and infrequent moves, this remains small.
- Every query joining fact_claims to dim_member needs the date-range predicate, adding complexity.
- The source system must provide scheme-change history (effective dates). Without it, there is no way to reconstruct when a member moved.
- Snapshot-based loading would be needed if the source only provides current state - periodic exports compared to detect changes.

For this assessment, with a single-snapshot export, SCD Type 2 is documented but not implemented.

---

## Assumptions and Trade-Offs

### Assumptions

- **Currency is always KES.** All 530 claims use KES. No multi-currency conversion is implemented.
- **Status events are append-only.** The pipeline assumes statuses progress forward (received -> in_review -> approved/rejected -> paid). Backdated or reordered events would still be handled correctly by the event_rank ordering, but the status flow is assumed to be append-only.
- **County values are a closed set.** The seven county values in the data are mapped to title case via explicit CASE WHEN. A new county value would pass through uncleaned and trigger a WARN test, not a pipeline failure.
- **Duplicate detection keys are correct.** Same (member_id, provider_id, service_date, claim_amount) means duplicate submission. This could over-flag if a member legitimately visits the same provider twice on the same day for the same amount - unlikely but possible.
- **submitted_at is the turnaround start.** Days-to-decision measures from submitted_at (when the claim was filed), not from service_date (when care was delivered), per the assignment specification.

### Trade-Offs

- **All-varchar raw layer vs direct typed reads.** Reading everything as strings adds a casting step in staging, but catches malformed data that would silently coerce or error in a typed read. Worth the extra step for data quality.
- **Duplicates kept in fact_claims.** Increases table size by ~2% (12 duplicate claims out of 530), but avoids maintaining a separate duplicates table and enables Q6 to reference fact_claims directly.
- **In-memory DuckDB.** No persistence between runs. Every run rebuilds from CSVs. For a take-home assessment this is appropriate - for production, you would persist the database file and use incremental loads.

---

## Testing Strategy

56 tests across three layers, organized as stage gates:

### FAIL Tests (Pipeline Stops)
- Schema violations: expected columns missing or types that cannot cast
- Referential integrity: claim_lines.claim_id not in claims, claims.member_id not in members, etc.
- Zero rows loaded from any source file
- Primary key uniqueness in staging (duplicates are flagged with is_duplicate, not removed)

### WARN Tests (Pipeline Continues, Logged)
- Claim-amount vs claim-line-total mismatches (14 claims affected)
- County values outside the known set
- approved_amount NULL but current status is "paid"
- Line-amount adjustments (quantity * unit_price != line_amount)

**Stage gates:** After each layer's SQL runs, the corresponding test file executes. Any FAIL result stops the pipeline before the next layer begins. WARN results are logged but processing continues. This catches structural problems early while allowing known data-quality issues to surface without blocking.

**Test output:**
- Raw: 18 tests, all PASS
- Staging: 19 tests, 16 PASS + 3 expected WARNs (amount discrepancies, duplicate claims detected, line adjustments - these are real data issues, not bugs)
- Marts: 19 tests, all PASS

---

## Analytical Queries

All eight queries live in `analysis/` and run automatically at the end of the pipeline. Each excludes flagged duplicates unless the query specifically analyzes them (Q6).

| # | File | Question |
|---|---|---|
| Q1 | q1_spend_by_county.sql | Total approved spend per provider county, Q1 2026, counties with 10+ claims |
| Q2 | q2_scheme_utilization.sql | Members who have never claimed, by scheme, as a percentage |
| Q3 | q3_provider_totals.sql | Per-provider claim count, total approved, and total billed from claim lines |
| Q4 | q4_top_providers_by_county.sql | Top 3 providers by approved spend within each member county (DENSE_RANK) |
| Q5 | q5_monthly_trend.sql | Monthly approved spend by scheme with MoM % change and running total |
| Q6 | q6_duplicate_detection.sql | Duplicate claim groups with keeper identification |
| Q7 | q7_adjudication_turnaround.sql | Median calendar days to decision by provider type |
| Q8 | q8_claim_line_discrepancies.sql | Providers with the largest total claim-line discrepancies |

### Notable Query Design Choices

- **Q3 avoids double-counting.** Joining claims to claim_lines before aggregating would multiply claim-level measures by the number of lines. Q3 uses two separate CTEs - one aggregating at claim grain, one at line grain - then joins the results.
- **Q5 uses a full scheme-month grid.** A CROSS JOIN between all schemes and all 12 months of 2026 ensures months with zero claims still appear, making LAG and running totals correct.
- **Q4 uses member county** (where the member lives), while **Q1 uses provider county** (where care was delivered), matching the assignment's distinct specifications for each.

---

## What I Would Change With Another Week

- **Incremental loading.** Replace full-refresh `CREATE OR REPLACE` with `INSERT ... WHERE NOT EXISTS` or merge logic, tracking high-water marks on submitted_at to process only new claims.
- **SCD Type 2 implementation.** Build the historical scheme-membership dimension with effective dates, even if the current data only has one snapshot.
- **A proper test framework.** Replace the custom SQL test runner with something like dbt's test macros or a pytest harness that generates cleaner reports.
- **Data contracts.** Add a schema definition (expected columns, types, constraints) for each CSV that the raw layer validates against, catching upstream changes before they reach staging.
- **Pipeline logging.** Write structured logs (JSON) with timestamps, row counts per table, test results, and execution time per stage.

## What I Would Change at 1,000x Scale

At 530,000 claims and 1.3 million claim lines:

- **Switch to a persistent DuckDB file** or move to a columnar warehouse (BigQuery, Snowflake, Redshift). DuckDB handles millions of rows well for single-machine analytics, but concurrent access and scheduled orchestration favor a managed warehouse.
- **Partition fact tables by date.** Partition fact_claims by submitted_date or service_date to enable partition pruning on time-range queries.
- **Replace CROSS JOINs in Q5.** The full grid approach works at small scale but becomes expensive. At 1,000x, generate only the months that exist in the data or use a date-spine table.
- **Add orchestration tooling.** Replace the Python runner with Airflow or Dagster for scheduling, retries, alerting, lineage tracking, and dependency management.
- **Materialized intermediate tables.** Cache expensive staging computations (duplicate detection, current-status derivation) to avoid recomputing on every run.
- **Column-level lineage.** Document which source columns feed which mart columns, for impact analysis when upstream schemas change.

---

## What Is Not Finished

- **SCD Type 2 for scheme membership** is documented above but not implemented. The single-snapshot export does not provide the change history needed to build it.
- **Pipeline output is not persisted.** Results are printed to stdout. A production system would write to a database, generate reports, or push to a BI tool.
- **No CI/CD.** Tests run as part of the pipeline but are not wired into a CI system.
