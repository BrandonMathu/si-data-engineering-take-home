-- Raw ingestion: claim_lines
-- Loads CSV as-is (all columns as VARCHAR), no cleaning. Safe to re-run (CREATE OR REPLACE).
CREATE OR REPLACE TABLE raw_claim_lines AS
SELECT * FROM read_csv('data/data_claim_lines.csv', all_varchar=true);
