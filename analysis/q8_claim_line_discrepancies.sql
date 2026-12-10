-- Q8 (own question): Which providers have the largest total discrepancies
-- between the header claim_amount and the sum of their line items?
-- Discrepancies indicate billing errors or system integration issues.
-- Surfacing them by provider helps operations teams prioritize
-- reconciliation and investigate billing issues.
-- Duplicates are excluded.
SELECT
    p.provider_id,
    p.provider_name,
    p.provider_type,
    COUNT(*) FILTER (WHERE f.has_amount_discrepancy)       AS discrepant_claims,
    COUNT(*)                                               AS total_claims,
    ROUND(100.0 * COUNT(*) FILTER (WHERE f.has_amount_discrepancy)
          / COUNT(*), 1)                                   AS discrepancy_rate_pct,
    SUM(ABS(f.discrepancy_amount))
        FILTER (WHERE f.has_amount_discrepancy)::DECIMAL(14,2)
                                                           AS total_abs_discrepancy,
    ROUND(AVG(f.discrepancy_amount)
        FILTER (WHERE f.has_amount_discrepancy), 2)        AS avg_discrepancy
FROM fact_claims f
JOIN dim_provider p ON f.provider_id = p.provider_id
WHERE f.is_duplicate = FALSE
GROUP BY p.provider_id, p.provider_name, p.provider_type
HAVING COUNT(*) FILTER (WHERE f.has_amount_discrepancy) > 0
ORDER BY total_abs_discrepancy DESC;
