-- Staging: claims
-- Cast money as DECIMAL, derive approval_outcome, flag duplicates,
-- compute claim_current_status from event log, flag amount discrepancies.
CREATE OR REPLACE TABLE stg_claims AS
WITH
-- Get current status per claim (latest event)
current_status AS (
    SELECT claim_id, status AS claim_current_status
    FROM stg_claim_status_events
    WHERE reverse_rank = 1
),
-- Get key event timestamps for turnaround calculations
event_timestamps AS (
    SELECT
        claim_id,
        MIN(changed_at) FILTER (WHERE status = 'in_review')  AS first_in_review_at,
        MIN(changed_at) FILTER (WHERE status IN ('approved', 'rejected')) AS first_decision_at,
        MIN(changed_at) FILTER (WHERE status = 'paid')       AS first_paid_at,
        MIN(changed_at) FILTER (WHERE status = 'approved')   AS first_approved_at,
        MIN(changed_at) FILTER (WHERE status = 'rejected')   AS first_rejected_at
    FROM stg_claim_status_events
    GROUP BY claim_id
),
-- Sum of claim lines per claim for discrepancy check
line_totals AS (
    SELECT
        claim_id,
        COUNT(*)::INTEGER       AS claim_line_count,
        SUM(line_amount)        AS claim_line_total
    FROM stg_claim_lines
    GROUP BY claim_id
),
-- Identify duplicate claims: same member + provider + service_date + claim_amount
-- Keep the one with the earliest submitted_at (claim_id as tiebreaker)
duplicate_ranked AS (
    SELECT
        claim_id, member_id, provider_id, service_date, claim_amount,
        ROW_NUMBER() OVER (
            PARTITION BY member_id, provider_id, service_date, claim_amount
            ORDER BY submitted_at ASC, claim_id ASC
        ) AS dup_rank,
        COUNT(*) OVER (
            PARTITION BY member_id, provider_id, service_date, claim_amount
        ) AS group_size
    FROM raw_claims
),
duplicate_groups AS (
    SELECT
        claim_id,
        member_id, provider_id, service_date, claim_amount,
        dup_rank,
        -- The keeper is the row with dup_rank=1 in each group
        FIRST_VALUE(claim_id) OVER (
            PARTITION BY member_id, provider_id, service_date, claim_amount
            ORDER BY dup_rank ASC
        ) AS keeper_claim_id
    FROM duplicate_ranked
    WHERE group_size > 1
)
SELECT
    c.claim_id::INTEGER                      AS claim_id,
    c.member_id::INTEGER                     AS member_id,
    c.provider_id::INTEGER                   AS provider_id,
    c.service_date::DATE                     AS service_date,
    c.submitted_at::TIMESTAMP                AS submitted_at,
    DATE(c.submitted_at::TIMESTAMP)          AS submitted_date,
    -- Money as DECIMAL, not FLOAT
    c.claim_amount::DECIMAL(12,2)            AS claim_amount,
    c.approved_amount::DECIMAL(12,2)         AS approved_amount,
    TRIM(c.currency)                         AS currency,

    -- Make NULL vs 0.00 in approved_amount explicit
    CASE
        WHEN c.approved_amount IS NULL           THEN 'pending'
        WHEN c.approved_amount::DECIMAL(12,2) = 0 THEN 'denied'
        ELSE 'approved'
    END                                      AS approval_outcome,

    -- Current status derived from event log
    cs.claim_current_status,

    -- Duplicate flagging
    CASE
        WHEN dg.keeper_claim_id IS NOT NULL
         AND c.claim_id != dg.keeper_claim_id
        THEN TRUE ELSE FALSE
    END                                      AS is_duplicate,
    CASE
        WHEN dg.keeper_claim_id IS NOT NULL
         AND c.claim_id != dg.keeper_claim_id
        THEN dg.keeper_claim_id
        ELSE NULL
    END::INTEGER                             AS original_claim_id,

    -- Claim line aggregates
    COALESCE(lt.claim_line_count, 0)         AS claim_line_count,
    lt.claim_line_total::DECIMAL(12,2)       AS claim_line_total,

    -- Amount discrepancy flag
    CASE
        WHEN lt.claim_line_total IS NOT NULL
         AND ROUND(c.claim_amount::DECIMAL(12,2) - lt.claim_line_total, 2) != 0
        THEN TRUE ELSE FALSE
    END                                      AS has_amount_discrepancy,
    CASE
        WHEN lt.claim_line_total IS NOT NULL
        THEN ROUND(c.claim_amount::DECIMAL(12,2) - lt.claim_line_total::DECIMAL(12,2), 2)
        ELSE NULL
    END::DECIMAL(12,2)                       AS discrepancy_amount,

    -- Turnaround metrics (days from submitted_at)
    CASE
        WHEN et.first_decision_at IS NOT NULL
        THEN (DATE(et.first_decision_at) - DATE(c.submitted_at::TIMESTAMP))::INTEGER
        ELSE NULL
    END                                      AS days_to_decision,
    CASE
        WHEN et.first_paid_at IS NOT NULL
        THEN (DATE(et.first_paid_at) - DATE(c.submitted_at::TIMESTAMP))::INTEGER
        ELSE NULL
    END                                      AS days_to_payment

FROM raw_claims c
LEFT JOIN current_status cs       ON c.claim_id = cs.claim_id
LEFT JOIN event_timestamps et     ON c.claim_id = et.claim_id
LEFT JOIN line_totals lt          ON c.claim_id = lt.claim_id
LEFT JOIN duplicate_groups dg     ON c.claim_id = dg.claim_id;
