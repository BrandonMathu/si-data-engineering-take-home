-- =============================================================
-- Fact table: fact_claim_lines
-- Grain: one row per claim line item
-- Links to claim for context, carries line-level measures.
-- =============================================================
CREATE OR REPLACE TABLE fact_claim_lines AS
SELECT
    cl.claim_line_id,
    cl.claim_id,
    cl.service_code,
    cl.service_description,
    cl.quantity,
    cl.unit_price,
    cl.line_amount,
    cl.line_amount_expected,
    cl.line_adjustment
FROM stg_claim_lines cl;
