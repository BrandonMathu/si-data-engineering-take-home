-- Q3: For each provider: number of claims, total approved, total billed from claim lines.
-- Aggregates each grain separately then joins to avoid double-counting.
WITH claim_agg AS (
    SELECT
        provider_id,
        COUNT(*)                                 AS claim_count,
        SUM(approved_amount)::DECIMAL(14,2)      AS total_approved
    FROM fact_claims
    WHERE is_duplicate = FALSE
    GROUP BY provider_id
),
line_agg AS (
    SELECT
        f.provider_id,
        SUM(fl.line_amount)::DECIMAL(14,2)       AS total_billed_lines
    FROM fact_claim_lines fl
    JOIN fact_claims f ON fl.claim_id = f.claim_id
    WHERE f.is_duplicate = FALSE
    GROUP BY f.provider_id
)
SELECT
    p.provider_id,
    p.provider_name,
    COALESCE(ca.claim_count, 0)                  AS claim_count,
    COALESCE(ca.total_approved, 0)               AS total_approved,
    COALESCE(la.total_billed_lines, 0)           AS total_billed_lines
FROM dim_provider p
LEFT JOIN claim_agg ca ON p.provider_id = ca.provider_id
LEFT JOIN line_agg la  ON p.provider_id = la.provider_id
ORDER BY total_approved DESC;
