-- Raw ingestion: providers
-- Loads CSV as-is (all columns as VARCHAR), no cleaning. Safe to re-run (CREATE OR REPLACE).
CREATE OR REPLACE TABLE raw_providers AS
SELECT * FROM read_csv('data/data_providers.csv', all_varchar=true);
