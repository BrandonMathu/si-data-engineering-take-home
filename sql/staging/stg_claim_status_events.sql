-- Staging: claim_status_events
-- Add event ranking within each claim, identify current status, compute previous status.
-- Handles duplicate events at same timestamp by using event_id as tiebreaker.
CREATE OR REPLACE TABLE stg_claim_status_events AS
SELECT
    event_id::INTEGER          AS event_id,
    claim_id::INTEGER          AS claim_id,
    TRIM(status)               AS status,
    changed_at::TIMESTAMP      AS changed_at,
    TRIM(changed_by)           AS changed_by,
    -- Rank events chronologically within each claim (1 = earliest)
    ROW_NUMBER() OVER (
        PARTITION BY claim_id
        ORDER BY changed_at::TIMESTAMP ASC, event_id::INTEGER ASC
    )::INTEGER                 AS event_rank,
    -- Reverse rank to identify current status (1 = latest)
    ROW_NUMBER() OVER (
        PARTITION BY claim_id
        ORDER BY changed_at::TIMESTAMP DESC, event_id::INTEGER DESC
    )::INTEGER                 AS reverse_rank,
    -- Previous status (the event before this one)
    LAG(TRIM(status)) OVER (
        PARTITION BY claim_id
        ORDER BY changed_at::TIMESTAMP ASC, event_id::INTEGER ASC
    )                          AS previous_status,
    -- Time since previous event in hours
    ROUND(
        EXTRACT(EPOCH FROM (
            changed_at::TIMESTAMP - LAG(changed_at::TIMESTAMP) OVER (
                PARTITION BY claim_id
                ORDER BY changed_at::TIMESTAMP ASC, event_id::INTEGER ASC
            )
        )) / 3600.0, 2
    )                          AS hours_since_previous
FROM raw_claim_status_events;
