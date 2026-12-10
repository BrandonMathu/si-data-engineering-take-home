-- Raw ingestion: claims
-- Loads CSV as-is (all columns as VARCHAR), no cleaning. Safe to re-run (CREATE OR REPLACE).
CREATE OR REPLACE TABLE raw_claims AS
SELECT * FROM read_csv('data/data_claims.csv', all_varchar=true);
