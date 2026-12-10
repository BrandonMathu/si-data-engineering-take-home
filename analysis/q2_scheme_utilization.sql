-- Q2: For each scheme: total members, members who have never claimed,
-- and that number as a percentage.
-- Uses COUNT(DISTINCT) to avoid overcounting members with multiple claims.
SELECT
    s.scheme_id,
    s.scheme_name,
    COUNT(DISTINCT m.member_id)                                    AS total_members,
    COUNT(DISTINCT m.member_id)
        - COUNT(DISTINCT f.member_id)                              AS members_never_claimed,
    CASE
        WHEN COUNT(DISTINCT m.member_id) = 0 THEN 0.00
        ELSE ROUND(
            100.0 * (COUNT(DISTINCT m.member_id) - COUNT(DISTINCT f.member_id))
            / COUNT(DISTINCT m.member_id), 2)
    END                                                            AS pct_never_claimed
FROM dim_scheme s
LEFT JOIN dim_member m ON s.scheme_id = m.scheme_id
LEFT JOIN fact_claims f ON m.member_id = f.member_id
                      AND f.is_duplicate = FALSE
GROUP BY s.scheme_id, s.scheme_name
ORDER BY pct_never_claimed DESC;
