-- Q6: Claims sharing member_id, provider_id, service_date, claim_amount.
-- Returns the group key, submission count, earliest-submitted claim_id
-- (the keeper), and every claim_id in the group.
WITH dup_groups AS (
    SELECT
        member_id,
        provider_id,
        service_date,
        claim_amount,
        COUNT(*)                                 AS submission_count,
        (ARRAY_AGG(claim_id ORDER BY submitted_at ASC, claim_id ASC))[1]::INTEGER
                                                 AS keeper_claim_id,
        ARRAY_AGG(claim_id ORDER BY claim_id)    AS all_claim_ids
    FROM fact_claims
    GROUP BY member_id, provider_id, service_date, claim_amount
    HAVING COUNT(*) > 1
)
SELECT
    member_id,
    provider_id,
    service_date,
    claim_amount,
    submission_count,
    keeper_claim_id,
    all_claim_ids
FROM dup_groups
ORDER BY submission_count DESC, keeper_claim_id;
