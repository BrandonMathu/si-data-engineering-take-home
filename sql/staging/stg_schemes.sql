-- Staging: schemes
-- Cast types. No cleaning needed - data is clean.
CREATE OR REPLACE TABLE stg_schemes AS
SELECT
    scheme_id::INTEGER       AS scheme_id,
    TRIM(scheme_name)        AS scheme_name,
    TRIM(payer_name)         AS payer_name,
    TRIM(plan_tier)          AS plan_tier
FROM raw_schemes;
