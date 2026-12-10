-- =============================================================
-- Raw layer tests
-- Each test returns: test_name, severity ('FAIL'/'WARN'), passed (BOOLEAN), detail
-- FAIL = pipeline stops | WARN = pipeline continues, logged
-- =============================================================

-- ---- Row count checks (expected counts for this dataset) ----

-- Test: raw_schemes has expected row count
SELECT 'raw_schemes_row_count' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = 5 AS passed,
       COUNT(*) || ' rows (expected 5)' AS detail
FROM raw_schemes;

-- Test: raw_members has expected row count
SELECT 'raw_members_row_count' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = 200 AS passed,
       COUNT(*) || ' rows (expected 200)' AS detail
FROM raw_members;

-- Test: raw_providers has expected row count
SELECT 'raw_providers_row_count' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = 12 AS passed,
       COUNT(*) || ' rows (expected 12)' AS detail
FROM raw_providers;

-- Test: raw_claims has expected row count
SELECT 'raw_claims_row_count' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = 530 AS passed,
       COUNT(*) || ' rows (expected 530)' AS detail
FROM raw_claims;

-- Test: raw_claim_lines has expected row count
SELECT 'raw_claim_lines_row_count' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = 1330 AS passed,
       COUNT(*) || ' rows (expected 1330)' AS detail
FROM raw_claim_lines;

-- Test: raw_claim_status_events has expected row count
SELECT 'raw_claim_status_events_row_count' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = 1768 AS passed,
       COUNT(*) || ' rows (expected 1768)' AS detail
FROM raw_claim_status_events;

-- ---- Schema checks (expected column names present) ----

-- Test: raw_schemes has expected column names
SELECT 'raw_schemes_schema' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = 4
       AND SUM(CASE WHEN column_name IN ('scheme_id','scheme_name','payer_name','plan_tier') THEN 1 ELSE 0 END) = 4
       AS passed,
       COUNT(*) || ' columns, ' || SUM(CASE WHEN column_name IN ('scheme_id','scheme_name','payer_name','plan_tier') THEN 1 ELSE 0 END) || '/4 expected names matched' AS detail
FROM information_schema.columns
WHERE table_name = 'raw_schemes';

-- Test: raw_members has expected column names
SELECT 'raw_members_schema' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = 9
       AND SUM(CASE WHEN column_name IN ('member_id','scheme_id','first_name','last_name','date_of_birth','gender','county','enrolled_on','status') THEN 1 ELSE 0 END) = 9
       AS passed,
       COUNT(*) || ' columns, ' || SUM(CASE WHEN column_name IN ('member_id','scheme_id','first_name','last_name','date_of_birth','gender','county','enrolled_on','status') THEN 1 ELSE 0 END) || '/9 expected names matched' AS detail
FROM information_schema.columns
WHERE table_name = 'raw_members';

-- Test: raw_providers has expected column names
SELECT 'raw_providers_schema' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = 5
       AND SUM(CASE WHEN column_name IN ('provider_id','provider_name','provider_type','county','kmpdc_level') THEN 1 ELSE 0 END) = 5
       AS passed,
       COUNT(*) || ' columns, ' || SUM(CASE WHEN column_name IN ('provider_id','provider_name','provider_type','county','kmpdc_level') THEN 1 ELSE 0 END) || '/5 expected names matched' AS detail
FROM information_schema.columns
WHERE table_name = 'raw_providers';

-- Test: raw_claims has expected column names
SELECT 'raw_claims_schema' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = 8
       AND SUM(CASE WHEN column_name IN ('claim_id','member_id','provider_id','service_date','submitted_at','claim_amount','approved_amount','currency') THEN 1 ELSE 0 END) = 8
       AS passed,
       COUNT(*) || ' columns, ' || SUM(CASE WHEN column_name IN ('claim_id','member_id','provider_id','service_date','submitted_at','claim_amount','approved_amount','currency') THEN 1 ELSE 0 END) || '/8 expected names matched' AS detail
FROM information_schema.columns
WHERE table_name = 'raw_claims';

-- Test: raw_claim_lines has expected column names
SELECT 'raw_claim_lines_schema' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = 7
       AND SUM(CASE WHEN column_name IN ('claim_line_id','claim_id','service_code','service_description','quantity','unit_price','line_amount') THEN 1 ELSE 0 END) = 7
       AS passed,
       COUNT(*) || ' columns, ' || SUM(CASE WHEN column_name IN ('claim_line_id','claim_id','service_code','service_description','quantity','unit_price','line_amount') THEN 1 ELSE 0 END) || '/7 expected names matched' AS detail
FROM information_schema.columns
WHERE table_name = 'raw_claim_lines';

-- Test: raw_claim_status_events has expected column names
SELECT 'raw_claim_status_events_schema' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = 5
       AND SUM(CASE WHEN column_name IN ('event_id','claim_id','status','changed_at','changed_by') THEN 1 ELSE 0 END) = 5
       AS passed,
       COUNT(*) || ' columns, ' || SUM(CASE WHEN column_name IN ('event_id','claim_id','status','changed_at','changed_by') THEN 1 ELSE 0 END) || '/5 expected names matched' AS detail
FROM information_schema.columns
WHERE table_name = 'raw_claim_status_events';

-- ---- Primary key checks (unique, non-null) ----

SELECT 'raw_schemes_pk' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = COUNT(DISTINCT scheme_id)
       AND COUNT(*) = COUNT(scheme_id) AS passed,
       'total=' || COUNT(*) || ' distinct=' || COUNT(DISTINCT scheme_id) || ' non_null=' || COUNT(scheme_id) AS detail
FROM raw_schemes;

SELECT 'raw_members_pk' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = COUNT(DISTINCT member_id)
       AND COUNT(*) = COUNT(member_id) AS passed,
       'total=' || COUNT(*) || ' distinct=' || COUNT(DISTINCT member_id) || ' non_null=' || COUNT(member_id) AS detail
FROM raw_members;

SELECT 'raw_providers_pk' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = COUNT(DISTINCT provider_id)
       AND COUNT(*) = COUNT(provider_id) AS passed,
       'total=' || COUNT(*) || ' distinct=' || COUNT(DISTINCT provider_id) || ' non_null=' || COUNT(provider_id) AS detail
FROM raw_providers;

-- Test: raw_claims primary key is unique and non-null
SELECT 'raw_claims_pk' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = COUNT(DISTINCT claim_id)
       AND COUNT(*) = COUNT(claim_id) AS passed,
       'total=' || COUNT(*) || ' distinct=' || COUNT(DISTINCT claim_id) || ' non_null=' || COUNT(claim_id) AS detail
FROM raw_claims;

SELECT 'raw_claim_lines_pk' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = COUNT(DISTINCT claim_line_id)
       AND COUNT(*) = COUNT(claim_line_id) AS passed,
       'total=' || COUNT(*) || ' distinct=' || COUNT(DISTINCT claim_line_id) || ' non_null=' || COUNT(claim_line_id) AS detail
FROM raw_claim_lines;

SELECT 'raw_claim_status_events_pk' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = COUNT(DISTINCT event_id)
       AND COUNT(*) = COUNT(event_id) AS passed,
       'total=' || COUNT(*) || ' distinct=' || COUNT(DISTINCT event_id) || ' non_null=' || COUNT(event_id) AS detail
FROM raw_claim_status_events;
