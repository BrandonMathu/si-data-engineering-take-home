-- Staging: providers
-- Cast types. Provider counties are already clean.
CREATE OR REPLACE TABLE stg_providers AS
SELECT
    provider_id::INTEGER     AS provider_id,
    TRIM(provider_name)      AS provider_name,
    TRIM(provider_type)      AS provider_type,
    TRIM(county)             AS county,
    kmpdc_level::INTEGER     AS kmpdc_level
FROM raw_providers;
