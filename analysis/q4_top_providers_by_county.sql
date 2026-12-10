-- Q4: Top 3 providers by approved spend within each member county.
-- Providers with equal spend share a rank (DENSE_RANK).
-- Duplicates are excluded.
WITH provider_spend_by_member_county AS (
    SELECT
        m.county                                 AS member_county,
        p.provider_id,
        p.provider_name,
        SUM(f.approved_amount)::DECIMAL(14,2)    AS total_approved_spend
    FROM fact_claims f
    JOIN dim_member m   ON f.member_id = m.member_id
    JOIN dim_provider p ON f.provider_id = p.provider_id
    WHERE f.is_duplicate = FALSE
      AND f.approved_amount IS NOT NULL
    GROUP BY m.county, p.provider_id, p.provider_name
),
ranked AS (
    SELECT
        member_county,
        provider_id,
        provider_name,
        total_approved_spend,
        DENSE_RANK() OVER (
            PARTITION BY member_county
            ORDER BY total_approved_spend DESC
        ) AS spend_rank
    FROM provider_spend_by_member_county
)
SELECT *
FROM ranked
WHERE spend_rank <= 3
ORDER BY member_county, spend_rank;
