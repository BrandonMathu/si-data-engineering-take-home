-- Q7: Median calendar days from submitted_at to the claim reaching approved
-- or rejected, by provider type. Excludes claims still open and duplicates.
SELECT
    p.provider_type,
    COUNT(*)                                     AS claims_decided,
    MEDIAN(f.days_to_decision)::DECIMAL(5,1)     AS median_days_to_decision,
    AVG(f.days_to_decision)::DECIMAL(5,1)        AS avg_days_to_decision,
    MIN(f.days_to_decision)                      AS min_days,
    MAX(f.days_to_decision)                      AS max_days
FROM fact_claims f
JOIN dim_provider p ON f.provider_id = p.provider_id
WHERE f.is_duplicate = FALSE
  AND f.days_to_decision IS NOT NULL
GROUP BY p.provider_type
ORDER BY median_days_to_decision DESC;
