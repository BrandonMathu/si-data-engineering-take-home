-- =============================================================
-- Staging layer tests
-- Each test returns: test_name, severity ('FAIL'/'WARN'), passed (BOOLEAN), detail
-- FAIL = pipeline stops | WARN = pipeline continues, logged
-- =============================================================

-- ==================== FAIL tests (structural integrity) ====================

-- Test: stg_claims PK is unique and non-null
SELECT 'stg_claims_pk_unique' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = COUNT(DISTINCT claim_id)
       AND COUNT(*) = COUNT(claim_id) AS passed,
       'total=' || COUNT(*) || ' distinct=' || COUNT(DISTINCT claim_id) AS detail
FROM stg_claims;

-- Test: stg_members PK is unique and non-null
SELECT 'stg_members_pk_unique' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = COUNT(DISTINCT member_id)
       AND COUNT(*) = COUNT(member_id) AS passed,
       'total=' || COUNT(*) || ' distinct=' || COUNT(DISTINCT member_id) AS detail
FROM stg_members;

-- Test: stg_providers PK is unique and non-null
SELECT 'stg_providers_pk_unique' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = COUNT(DISTINCT provider_id)
       AND COUNT(*) = COUNT(provider_id) AS passed,
       'total=' || COUNT(*) || ' distinct=' || COUNT(DISTINCT provider_id) AS detail
FROM stg_providers;

-- Test: stg_schemes PK is unique and non-null
SELECT 'stg_schemes_pk_unique' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = COUNT(DISTINCT scheme_id)
       AND COUNT(*) = COUNT(scheme_id) AS passed,
       'total=' || COUNT(*) || ' distinct=' || COUNT(DISTINCT scheme_id) AS detail
FROM stg_schemes;

-- Test: every claim references a valid member
SELECT 'stg_claims_member_fk' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = 0 AS passed,
       COUNT(*) || ' claims with invalid member_id' AS detail
FROM stg_claims c
WHERE NOT EXISTS (SELECT 1 FROM stg_members m WHERE m.member_id = c.member_id);

-- Test: every claim references a valid provider
SELECT 'stg_claims_provider_fk' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = 0 AS passed,
       COUNT(*) || ' claims with invalid provider_id' AS detail
FROM stg_claims c
WHERE NOT EXISTS (SELECT 1 FROM stg_providers p WHERE p.provider_id = c.provider_id);

-- Test: every claim line references a valid claim
SELECT 'stg_claim_lines_claim_fk' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = 0 AS passed,
       COUNT(*) || ' claim_lines with invalid claim_id' AS detail
FROM stg_claim_lines cl
WHERE NOT EXISTS (SELECT 1 FROM stg_claims c WHERE c.claim_id = cl.claim_id);

-- Test: every status event references a valid claim
SELECT 'stg_events_claim_fk' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = 0 AS passed,
       COUNT(*) || ' events with invalid claim_id' AS detail
FROM stg_claim_status_events e
WHERE NOT EXISTS (SELECT 1 FROM stg_claims c WHERE c.claim_id = e.claim_id);

-- Test: every member references a valid scheme
SELECT 'stg_members_scheme_fk' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = 0 AS passed,
       COUNT(*) || ' members with invalid scheme_id' AS detail
FROM stg_members m
WHERE NOT EXISTS (SELECT 1 FROM stg_schemes s WHERE s.scheme_id = m.scheme_id);

-- Test: accepted values for claim_status_events.status
SELECT 'stg_events_valid_status' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = 0 AS passed,
       COUNT(*) || ' events with unexpected status values' AS detail
FROM stg_claim_status_events
WHERE status NOT IN ('received', 'in_review', 'approved', 'rejected', 'paid');

-- Test: every claim has a current status
SELECT 'stg_claims_has_current_status' AS test_name,
       'FAIL' AS severity,
       COUNT(*) = 0 AS passed,
       COUNT(*) || ' claims with NULL current_status' AS detail
FROM stg_claims
WHERE claim_current_status IS NULL;

-- ==================== WARN tests (data quality) ====================

-- Test: claim amount vs line total reconciliation
SELECT 'stg_claims_amount_reconciliation' AS test_name,
       'WARN' AS severity,
       COUNT(*) FILTER (WHERE has_amount_discrepancy) = 0 AS passed,
       COUNT(*) FILTER (WHERE has_amount_discrepancy) || ' claims with amount discrepancy (of ' || COUNT(*) || ' total)' AS detail
FROM stg_claims;

-- Test: duplicate claims detected
SELECT 'stg_claims_duplicates_detected' AS test_name,
       'WARN' AS severity,
       COUNT(*) FILTER (WHERE is_duplicate) = 0 AS passed,
       COUNT(*) FILTER (WHERE is_duplicate) || ' duplicate claims flagged' AS detail
FROM stg_claims;

-- Test: member counties all in expected set
SELECT 'stg_members_county_values' AS test_name,
       'WARN' AS severity,
       COUNT(*) = 0 AS passed,
       COUNT(*) || ' members with unexpected county values' AS detail
FROM stg_members
WHERE county NOT IN ('Kiambu', 'Kisumu', 'Machakos', 'Mombasa', 'Nairobi', 'Nakuru', 'Uasin Gishu');

-- Test: approved_amount NULL but claim status is paid (contradictory)
SELECT 'stg_claims_null_approved_but_paid' AS test_name,
       'WARN' AS severity,
       COUNT(*) = 0 AS passed,
       COUNT(*) || ' claims with NULL approved_amount but status=paid' AS detail
FROM stg_claims
WHERE approved_amount IS NULL AND claim_current_status = 'paid';

-- Test: line adjustments detected (the +100 surcharges)
SELECT 'stg_claim_lines_adjustments' AS test_name,
       'WARN' AS severity,
       COUNT(*) FILTER (WHERE line_adjustment != 0) = 0 AS passed,
       COUNT(*) FILTER (WHERE line_adjustment != 0) || ' claim lines with non-zero adjustment' AS detail
FROM stg_claim_lines;

-- Test: duplicate claims soft validation - all duplicates should be at status "received"
SELECT 'stg_duplicates_status_received' AS test_name,
       'WARN' AS severity,
       COUNT(*) = 0 AS passed,
       COUNT(*) || ' duplicate claims NOT at status received' AS detail
FROM stg_claims
WHERE is_duplicate AND claim_current_status != 'received';

-- Test: duplicate claims soft validation - all duplicates should have exactly 1 line
SELECT 'stg_duplicates_single_line' AS test_name,
       'WARN' AS severity,
       COUNT(*) = 0 AS passed,
       COUNT(*) || ' duplicate claims with more than 1 line' AS detail
FROM stg_claims
WHERE is_duplicate AND claim_line_count != 1;

-- Test: our custom check - claims with negative turnaround (decision before submission)
SELECT 'stg_claims_negative_turnaround' AS test_name,
       'WARN' AS severity,
       COUNT(*) = 0 AS passed,
       COUNT(*) || ' claims where decision came before submission' AS detail
FROM stg_claims
WHERE days_to_decision IS NOT NULL AND days_to_decision < 0;
