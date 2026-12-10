-- =============================================================
-- Mart layer tests
-- Each test returns: test_name, severity ('FAIL'/'WARN'), passed (BOOLEAN), detail
-- =============================================================

-- Test: dim_date covers all of 2026 (365 days)
SELECT 'dim_date_full_year' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = 365
       AND MIN(date_key) = DATE '2026-01-01'
       AND MAX(date_key) = DATE '2026-12-31' AS passed,
       'rows=' || COUNT(*) || ' range=' || MIN(date_key) || ' to ' || MAX(date_key) AS detail
FROM dim_date;

-- Test: dim_date has no gaps (sequential dates)
SELECT 'dim_date_no_gaps' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = (MAX(date_key) - MIN(date_key) + 1)
       AND COUNT(DISTINCT date_key) = COUNT(*) AS passed,
       'rows=' || COUNT(*) || ' distinct=' || COUNT(DISTINCT date_key)
       || ' expected=' || (MAX(date_key) - MIN(date_key) + 1) AS detail
FROM dim_date;

-- Test: dim_member PK unique
SELECT 'dim_member_pk' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = COUNT(DISTINCT member_id)
       AND COUNT(*) = COUNT(member_id) AS passed,
       'total=' || COUNT(*) || ' distinct=' || COUNT(DISTINCT member_id)
       || ' nulls=' || (COUNT(*) - COUNT(member_id)) AS detail
FROM dim_member;

-- Test: dim_provider PK unique
SELECT 'dim_provider_pk' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = COUNT(DISTINCT provider_id)
       AND COUNT(*) = COUNT(provider_id) AS passed,
       'total=' || COUNT(*) || ' distinct=' || COUNT(DISTINCT provider_id)
       || ' nulls=' || (COUNT(*) - COUNT(provider_id)) AS detail
FROM dim_provider;

-- Test: dim_scheme PK unique
SELECT 'dim_scheme_pk' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = COUNT(DISTINCT scheme_id)
       AND COUNT(*) = COUNT(scheme_id) AS passed,
       'total=' || COUNT(*) || ' distinct=' || COUNT(DISTINCT scheme_id)
       || ' nulls=' || (COUNT(*) - COUNT(scheme_id)) AS detail
FROM dim_scheme;

-- Test: fact_claims PK unique
SELECT 'fact_claims_pk' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = COUNT(DISTINCT claim_id)
       AND COUNT(*) = COUNT(claim_id) AS passed,
       'total=' || COUNT(*) || ' distinct=' || COUNT(DISTINCT claim_id)
       || ' nulls=' || (COUNT(*) - COUNT(claim_id)) AS detail
FROM fact_claims;

-- Test: fact_claims FK to dim_member
SELECT 'fact_claims_member_fk' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = 0 AS passed,
       COUNT(*) || ' claims with invalid member_id' AS detail
FROM fact_claims f
WHERE NOT EXISTS (SELECT 1 FROM dim_member d WHERE d.member_id = f.member_id);

-- Test: fact_claims FK to dim_provider
SELECT 'fact_claims_provider_fk' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = 0 AS passed,
       COUNT(*) || ' claims with invalid provider_id' AS detail
FROM fact_claims f
WHERE NOT EXISTS (SELECT 1 FROM dim_provider d WHERE d.provider_id = f.provider_id);

-- Test: fact_claims FK to dim_scheme
SELECT 'fact_claims_scheme_fk' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = 0 AS passed,
       COUNT(*) || ' claims with invalid scheme_id' AS detail
FROM fact_claims f
WHERE NOT EXISTS (SELECT 1 FROM dim_scheme d WHERE d.scheme_id = f.scheme_id);

-- Test: fact_claim_lines PK unique
SELECT 'fact_claim_lines_pk' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = COUNT(DISTINCT claim_line_id)
       AND COUNT(*) = COUNT(claim_line_id) AS passed,
       'total=' || COUNT(*) || ' distinct=' || COUNT(DISTINCT claim_line_id)
       || ' nulls=' || (COUNT(*) - COUNT(claim_line_id)) AS detail
FROM fact_claim_lines;

-- Test: fact_claim_lines FK to fact_claims
SELECT 'fact_claim_lines_claim_fk' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = 0 AS passed,
       COUNT(*) || ' lines with invalid claim_id' AS detail
FROM fact_claim_lines fl
WHERE NOT EXISTS (SELECT 1 FROM fact_claims f WHERE f.claim_id = fl.claim_id);

-- Test: fact_claim_status_history PK unique
SELECT 'fact_status_history_pk' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = COUNT(DISTINCT event_id)
       AND COUNT(*) = COUNT(event_id) AS passed,
       'total=' || COUNT(*) || ' distinct=' || COUNT(DISTINCT event_id)
       || ' nulls=' || (COUNT(*) - COUNT(event_id)) AS detail
FROM fact_claim_status_history;

-- Test: fact_claim_status_history FK to fact_claims
SELECT 'fact_status_history_claim_fk' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = 0 AS passed,
       COUNT(*) || ' events with invalid claim_id' AS detail
FROM fact_claim_status_history h
WHERE NOT EXISTS (SELECT 1 FROM fact_claims f WHERE f.claim_id = h.claim_id);

-- Test: member_age_at_service is reasonable (0-120)
SELECT 'fact_claims_age_range' AS test_name,
       'WARN' AS severity,
       COUNT(*) = 0 AS passed,
       COUNT(*) || ' claims with unreasonable member age' AS detail
FROM fact_claims
WHERE member_age_at_service IS NOT NULL
AND (member_age_at_service < 0 OR member_age_at_service > 120);

-- Test: fact_claims row count matches stg_claims (all rows including duplicates)
SELECT 'fact_claims_row_count' AS test_name,
       'FAIL' AS severity,
       (SELECT COUNT(*) FROM fact_claims) = (SELECT COUNT(*) FROM stg_claims) AS passed,
       'fact=' || (SELECT COUNT(*) FROM fact_claims) || ' stg=' || (SELECT COUNT(*) FROM stg_claims) AS detail;

-- Test: fact_claim_lines row count matches stg_claim_lines
SELECT 'fact_claim_lines_row_count' AS test_name,
       'FAIL' AS severity,
       (SELECT COUNT(*) FROM fact_claim_lines) = (SELECT COUNT(*) FROM stg_claim_lines) AS passed,
       'fact=' || (SELECT COUNT(*) FROM fact_claim_lines) || ' stg=' || (SELECT COUNT(*) FROM stg_claim_lines) AS detail;

-- Test: fact_claim_status_history row count matches stg_claim_status_events
SELECT 'fact_status_history_row_count' AS test_name,
       'FAIL' AS severity,
       (SELECT COUNT(*) FROM fact_claim_status_history) = (SELECT COUNT(*) FROM stg_claim_status_events) AS passed,
       'fact=' || (SELECT COUNT(*) FROM fact_claim_status_history) || ' stg=' || (SELECT COUNT(*) FROM stg_claim_status_events) AS detail;

-- Test: all fact_claims service_dates exist in dim_date
SELECT 'fact_claims_dates_in_dim' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = 0 AS passed,
       COUNT(*) || ' claims with service_date not in dim_date' AS detail
FROM fact_claims f
WHERE f.service_date IS NOT NULL
AND NOT EXISTS (SELECT 1 FROM dim_date d WHERE d.date_key = f.service_date);

-- Test: all fact_claims submitted_dates exist in dim_date
SELECT 'fact_claims_submit_dates_in_dim' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = 0 AS passed,
       COUNT(*) || ' claims with submitted_date not in dim_date' AS detail
FROM fact_claims f
WHERE f.submitted_date IS NOT NULL
AND NOT EXISTS (SELECT 1 FROM dim_date d WHERE d.date_key = f.submitted_date);
