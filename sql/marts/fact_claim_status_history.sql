-- =============================================================
-- Fact table: fact_claim_status_history
-- Grain: one row per status change event
-- Tracks the lifecycle of each claim through workflow states.
-- =============================================================
CREATE OR REPLACE TABLE fact_claim_status_history AS
SELECT
    e.event_id,
    e.claim_id,
    e.status,
    e.changed_at,
    e.changed_by,
    e.event_rank,
    e.reverse_rank,
    e.previous_status,
    e.hours_since_previous
FROM stg_claim_status_events e;
