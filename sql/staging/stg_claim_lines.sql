-- Staging: claim_lines
-- Cast money as DECIMAL, compute expected line amount and adjustment.
CREATE OR REPLACE TABLE stg_claim_lines AS
SELECT
    claim_line_id::INTEGER                   AS claim_line_id,
    claim_id::INTEGER                        AS claim_id,
    TRIM(service_code)                       AS service_code,
    TRIM(service_description)                AS service_description,
    quantity::INTEGER                         AS quantity,
    unit_price::DECIMAL(12,2)                AS unit_price,
    line_amount::DECIMAL(12,2)               AS line_amount,
    -- Expected = quantity * unit_price (explicit casts for all-varchar raw)
    ROUND(quantity::INTEGER * unit_price::DECIMAL(12,2), 2)::DECIMAL(12,2)  AS line_amount_expected,
    -- Adjustment = actual - expected (non-zero means surcharge/discount)
    ROUND(line_amount::DECIMAL(12,2) - quantity::INTEGER * unit_price::DECIMAL(12,2), 2)::DECIMAL(12,2) AS line_adjustment
FROM raw_claim_lines;
