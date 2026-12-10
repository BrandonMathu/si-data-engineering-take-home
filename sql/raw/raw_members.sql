-- Raw ingestion: members
-- Loads CSV as-is (all columns as VARCHAR), no cleaning. Safe to re-run (CREATE OR REPLACE).
CREATE OR REPLACE TABLE raw_members AS
SELECT * FROM read_csv('data/data_members.csv', all_varchar=true);
