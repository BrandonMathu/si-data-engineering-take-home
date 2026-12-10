-- Staging: members
-- Clean county (TRIM + standardize), cast types, denormalize scheme.
CREATE OR REPLACE TABLE stg_members AS
SELECT
    m.member_id::INTEGER                             AS member_id,
    m.scheme_id::INTEGER                             AS scheme_id,
    TRIM(m.first_name)                               AS first_name,
    TRIM(m.last_name)                                AS last_name,
    TRIM(m.first_name) || ' ' || TRIM(m.last_name)  AS full_name,
    m.date_of_birth::DATE                            AS date_of_birth,
    TRIM(m.gender)                                   AS gender,
    -- Fix: TRIM whitespace + map to canonical county name
    -- Known counties in this dataset; ELSE preserves unexpected values for warning detection
    CASE TRIM(LOWER(m.county))
        WHEN 'kiambu'      THEN 'Kiambu'
        WHEN 'kisumu'      THEN 'Kisumu'
        WHEN 'machakos'    THEN 'Machakos'
        WHEN 'mombasa'     THEN 'Mombasa'
        WHEN 'nairobi'     THEN 'Nairobi'
        WHEN 'nakuru'      THEN 'Nakuru'
        WHEN 'uasin gishu' THEN 'Uasin Gishu'
        ELSE TRIM(m.county)
    END                                              AS county,
    m.enrolled_on::DATE                              AS enrolled_on,
    TRIM(m.status)                                   AS member_status,
    -- Denormalize scheme info for convenience
    s.scheme_name,
    s.plan_tier                                      AS scheme_tier
FROM raw_members m
LEFT JOIN stg_schemes s ON m.scheme_id = s.scheme_id;
