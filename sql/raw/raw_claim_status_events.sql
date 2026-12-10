-- Raw ingestion: claim_status_events
-- Loads CSV as-is (all columns as VARCHAR), no cleaning. Safe to re-run (CREATE OR REPLACE).
CREATE OR REPLACE TABLE raw_claim_status_events AS
SELECT * FROM read_csv('data/data_claim_status_events.csv', all_varchar=true);
