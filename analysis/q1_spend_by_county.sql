-- Q1: Total approved spend and claim count per provider county
-- for Q1 2026, excluding counties with fewer than 10 claims.
-- Uses provider county (where the service was delivered), not member county.
SELECT
    p.provider_county,
    COUNT(*)                                     AS claim_count,
    SUM(f.approved_amount)::DECIMAL(14,2)        AS total_approved_spend
FROM fact_claims f
JOIN dim_provider p ON f.provider_id = p.provider_id
WHERE f.service_date >= '2026-01-01'
  AND f.service_date <  '2026-04-01'
  AND f.is_duplicate = FALSE
GROUP BY p.provider_county
HAVING COUNT(*) >= 10
ORDER BY total_approved_spend DESC;
