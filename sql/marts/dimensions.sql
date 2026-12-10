-- =============================================================
-- Dimensional model: dimension tables
-- All dimensions in one file for simplicity.
-- =============================================================

-- dim_date: date spine covering all of 2026 (Jan 1 - Dec 31)
-- Grain: one row per calendar date
CREATE OR REPLACE TABLE dim_date AS
WITH dates AS (
    SELECT UNNEST(generate_series(
        DATE '2026-01-01',
        DATE '2026-12-31',
        INTERVAL 1 DAY
    ))::DATE AS date_key
)
SELECT
    date_key,
    EXTRACT(YEAR FROM date_key)::INTEGER     AS year,
    EXTRACT(MONTH FROM date_key)::INTEGER    AS month,
    EXTRACT(DAY FROM date_key)::INTEGER      AS day,
    EXTRACT(DOW FROM date_key)::INTEGER      AS day_of_week,
    STRFTIME(date_key, '%B')                 AS month_name,
    STRFTIME(date_key, '%A')                 AS day_name,
    STRFTIME(date_key, '%Y-%m')              AS year_month,
    EXTRACT(QUARTER FROM date_key)::INTEGER  AS quarter,
    CASE WHEN EXTRACT(DOW FROM date_key) IN (0, 6) THEN TRUE ELSE FALSE END AS is_weekend
FROM dates;

-- dim_member: one row per member
-- Grain: one row per member_id
-- Note: Does NOT include age because age depends on when you ask.
-- Age is computed at query time or on the fact table relative to service_date.
CREATE OR REPLACE TABLE dim_member AS
SELECT
    member_id,
    scheme_id,
    first_name,
    last_name,
    full_name,
    date_of_birth,
    gender,
    county,
    enrolled_on,
    member_status,
    scheme_name,
    scheme_tier
FROM stg_members;

-- dim_provider: one row per provider
-- Grain: one row per provider_id
CREATE OR REPLACE TABLE dim_provider AS
SELECT
    provider_id,
    provider_name,
    provider_type,
    county        AS provider_county,
    kmpdc_level
FROM stg_providers;

-- dim_scheme: one row per scheme
-- Grain: one row per scheme_id
CREATE OR REPLACE TABLE dim_scheme AS
SELECT
    scheme_id,
    scheme_name,
    payer_name,
    plan_tier
FROM stg_schemes;
