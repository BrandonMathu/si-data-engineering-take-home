-- Q5: For each scheme and month in 2026, using claims currently approved or paid:
-- approved spend, previous month's spend, month-over-month % change, running total.
-- Month is based on the claim's service_date (when care was delivered).
-- Duplicates are excluded.
WITH months AS (
    SELECT MIN(date_key) AS month_start
    FROM dim_date
    WHERE year = 2026
    GROUP BY year_month
),
spend AS (
    SELECT
        scheme_id,
        DATE_TRUNC('month', service_date)::DATE AS month_start,
        SUM(approved_amount)::DECIMAL(14,2) AS approved_spend
    FROM fact_claims
    WHERE is_duplicate = FALSE
      AND claim_current_status IN ('approved', 'paid')
      AND service_date >= DATE '2026-01-01'
      AND service_date <  DATE '2027-01-01'
    GROUP BY scheme_id, month_start
),
grid AS (
    SELECT
        s.scheme_id,
        s.scheme_name,
        m.month_start,
        COALESCE(sp.approved_spend, 0)::DECIMAL(14,2) AS approved_spend
    FROM dim_scheme s
    CROSS JOIN months m
    LEFT JOIN spend sp USING (scheme_id, month_start)
),
lagged AS (
    SELECT *,
        LAG(approved_spend) OVER (
            PARTITION BY scheme_id ORDER BY month_start
        ) AS prev_month_spend
    FROM grid
)
SELECT
    scheme_id,
    scheme_name,
    STRFTIME(month_start, '%Y-%m') AS month,
    approved_spend,
    prev_month_spend,
    ROUND(
        100.0 * (approved_spend - prev_month_spend)
        / NULLIF(prev_month_spend, 0), 2
    ) AS mom_pct_change,
    SUM(approved_spend) OVER (
        PARTITION BY scheme_id ORDER BY month_start
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    )::DECIMAL(14,2) AS running_total
FROM lagged
ORDER BY scheme_id, month_start;
