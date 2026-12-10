-- =============================================================
-- Fact table: fact_claims
-- Grain: one row per claim (including duplicates; filter with is_duplicate)
-- Contains measures, FK references to dimensions, and computed fields.
-- =============================================================
CREATE OR REPLACE TABLE fact_claims AS
SELECT
    -- Keys
    c.claim_id,
    c.member_id,
    c.provider_id,
    m.scheme_id,
    c.service_date,
    c.submitted_at,
    c.submitted_date,

    -- Measures (money)
    c.claim_amount,
    c.approved_amount,
    c.claim_line_total,
    c.discrepancy_amount,

    -- Derived categorical
    c.approval_outcome,
    c.claim_current_status,
    c.currency,

    -- Data quality flags
    c.is_duplicate,
    c.original_claim_id,
    c.has_amount_discrepancy,

    -- Line count
    c.claim_line_count,

    -- Turnaround metrics
    c.days_to_decision,
    c.days_to_payment,

    -- Member age at service date (years, truncated)
    -- Computed here because age is relative to the event, not static
    EXTRACT(YEAR FROM AGE(c.service_date, m.date_of_birth))::INTEGER AS member_age_at_service

FROM stg_claims c
LEFT JOIN stg_members m ON c.member_id = m.member_id;
