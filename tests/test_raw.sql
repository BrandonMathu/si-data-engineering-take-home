-- =============================================================
-- Raw layer tests
-- Each test returns: test_name, severity ('FAIL'/'WARN'), passed (BOOLEAN), detail
-- FAIL = pipeline stops | WARN = pipeline continues, logged
-- =============================================================

-- Test: raw_schemes has rows
SELECT 'raw_schemes_not_empty' AS test_name,
       'FAIL' AS severity,
       COUNT(*) > 0 AS passed,
       COUNT(*) || ' rows loaded' AS detail
FROM raw_schemes;

-- Test: raw_members has rows
SELECT 'raw_members_not_empty' AS test_name,
       'FAIL' AS severity,
       COUNT(*) > 0 AS passed,
       COUNT(*) || ' rows loaded' AS detail
FROM raw_members;

-- Test: raw_providers has rows
SELECT 'raw_providers_not_empty' AS test_name,
       'FAIL' AS severity,
       COUNT(*) > 0 AS passed,
       COUNT(*) || ' rows loaded' AS detail
FROM raw_providers;

-- Test: raw_claims has rows
SELECT 'raw_claims_not_empty' AS test_name,
       'FAIL' AS severity,
       COUNT(*) > 0 AS passed,
       COUNT(*) || ' rows loaded' AS detail
FROM raw_claims;

-- Test: raw_claim_lines has rows
SELECT 'raw_claim_lines_not_empty' AS test_name,
       'FAIL' AS severity,
       COUNT(*) > 0 AS passed,
       COUNT(*) || ' rows loaded' AS detail
FROM raw_claim_lines;

-- Test: raw_claim_status_events has rows
SELECT 'raw_claim_status_events_not_empty' AS test_name,
       'FAIL' AS severity,
       COUNT(*) > 0 AS passed,
       COUNT(*) || ' rows loaded' AS detail
FROM raw_claim_status_events;

-- Test: raw_schemes has expected columns
SELECT 'raw_schemes_columns' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = 4 AS passed,
       COUNT(*) || ' columns (expected 4)' AS detail
FROM information_schema.columns
WHERE table_name = 'raw_schemes';

-- Test: raw_members has expected columns
SELECT 'raw_members_columns' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = 9 AS passed,
       COUNT(*) || ' columns (expected 9)' AS detail
FROM information_schema.columns
WHERE table_name = 'raw_members';

-- Test: raw_claims has expected columns
SELECT 'raw_claims_columns' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = 8 AS passed,
       COUNT(*) || ' columns (expected 8)' AS detail
FROM information_schema.columns
WHERE table_name = 'raw_claims';

-- Test: raw_claim_lines has expected columns
SELECT 'raw_claim_lines_columns' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = 7 AS passed,
       COUNT(*) || ' columns (expected 7)' AS detail
FROM information_schema.columns
WHERE table_name = 'raw_claim_lines';

-- Test: raw_claim_status_events has expected columns
SELECT 'raw_claim_status_events_columns' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = 5 AS passed,
       COUNT(*) || ' columns (expected 5)' AS detail
FROM information_schema.columns
WHERE table_name = 'raw_claim_status_events';

-- Test: raw_schemes primary key is unique and non-null
SELECT 'raw_schemes_pk' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = COUNT(DISTINCT scheme_id)
       AND COUNT(*) = COUNT(scheme_id) AS passed,
       'total=' || COUNT(*) || ' distinct=' || COUNT(DISTINCT scheme_id) || ' non_null=' || COUNT(scheme_id) AS detail
FROM raw_schemes;

-- Test: raw_members primary key is unique and non-null
SELECT 'raw_members_pk' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = COUNT(DISTINCT member_id)
       AND COUNT(*) = COUNT(member_id) AS passed,
       'total=' || COUNT(*) || ' distinct=' || COUNT(DISTINCT member_id) || ' non_null=' || COUNT(member_id) AS detail
FROM raw_members;

-- Test: raw_providers primary key is unique and non-null
SELECT 'raw_providers_pk' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = COUNT(DISTINCT provider_id)
       AND COUNT(*) = COUNT(provider_id) AS passed,
       'total=' || COUNT(*) || ' distinct=' || COUNT(DISTINCT provider_id) || ' non_null=' || COUNT(provider_id) AS detail
FROM raw_providers;

-- Test: raw_claim_lines primary key is unique and non-null
SELECT 'raw_claim_lines_pk' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = COUNT(DISTINCT claim_line_id)
       AND COUNT(*) = COUNT(claim_line_id) AS passed,
       'total=' || COUNT(*) || ' distinct=' || COUNT(DISTINCT claim_line_id) || ' non_null=' || COUNT(claim_line_id) AS detail
FROM raw_claim_lines;

-- Test: raw_claim_status_events primary key is unique and non-null
SELECT 'raw_claim_status_events_pk' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = COUNT(DISTINCT event_id)
       AND COUNT(*) = COUNT(event_id) AS passed,
       'total=' || COUNT(*) || ' distinct=' || COUNT(DISTINCT event_id) || ' non_null=' || COUNT(event_id) AS detail
FROM raw_claim_status_events;
