-- Raw ingestion: schemes
-- Loads CSV as-is (all columns as VARCHAR), no cleaning. Safe to re-run (CREATE OR REPLACE).
CREATE OR REPLACE TABLE raw_schemes AS
SELECT * FROM read_csv('data/data_schemes.csv', all_varchar=true);
