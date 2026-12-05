-- iTracePH database - 08 Verification and tests
-- Run after 01-07:  psql -d itraceph -f 08_verification_tests.sql
-- Every test runs inside a sub-transaction that is rolled back, so the database is left unchanged.
-- Output: one row per test with PASS or FAIL.

\set ON_ERROR_STOP on
SET client_min_messages = warning;

CREATE TEMP TABLE test_results (n SERIAL, area TEXT, test TEXT, outcome TEXT, detail TEXT);

-- Runs a statement that must FAIL (optionally with a given SQLSTATE).
CREATE FUNCTION pg_temp.expect_fail(p_area TEXT, p_test TEXT, p_sql TEXT, p_state TEXT DEFAULT NULL) RETURNS VOID
LANGUAGE plpgsql AS $$
DECLARE v_state TEXT; v_msg TEXT;
BEGIN
    BEGIN
        EXECUTE p_sql;
        RAISE EXCEPTION 'statement succeeded but should have failed' USING ERRCODE = 'TST01';
    EXCEPTION WHEN OTHERS THEN
        GET STACKED DIAGNOSTICS v_state = RETURNED_SQLSTATE, v_msg = MESSAGE_TEXT;
    END;
    INSERT INTO test_results (area, test, outcome, detail)
    VALUES (p_area, p_test,
            CASE WHEN v_state = 'TST01' THEN 'FAIL' WHEN p_state IS NULL OR v_state = p_state THEN 'PASS' ELSE 'FAIL' END,
            'Rejected as expected: ' || v_msg);
END $$;

-- Runs a block that must SUCCEED (its ASSERTs must hold); changes are rolled back afterwards.
CREATE FUNCTION pg_temp.expect_ok(p_area TEXT, p_test TEXT, p_sql TEXT) RETURNS VOID
LANGUAGE plpgsql AS $$
DECLARE v_state TEXT; v_msg TEXT;
BEGIN
    BEGIN
        EXECUTE p_sql;
        RAISE EXCEPTION 'ok' USING ERRCODE = 'TST02';
    EXCEPTION WHEN OTHERS THEN
        GET STACKED DIAGNOSTICS v_state = RETURNED_SQLSTATE, v_msg = MESSAGE_TEXT;
    END;
    INSERT INTO test_results (area, test, outcome, detail)
    VALUES (p_area, p_test, CASE WHEN v_state = 'TST02' THEN 'PASS' ELSE 'FAIL' END,
            CASE WHEN v_state = 'TST02' THEN 'Worked as expected' ELSE v_state || ' ' || v_msg END);
END $$;

-- =====================================================================
-- 1. STRUCTURE
-- =====================================================================
SELECT pg_temp.expect_ok('Structure', '31 tables exist', $t$ DO $b$ BEGIN
  ASSERT (SELECT count(*) FROM information_schema.tables WHERE table_schema = 'public' AND table_type = 'BASE TABLE') = 31, 'table count';
END $b$ $t$);
SELECT pg_temp.expect_ok('Structure', 'Every table has a primary key', $t$ DO $b$ BEGIN
  ASSERT NOT EXISTS (SELECT 1 FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
                      WHERE n.nspname = 'public' AND c.relkind = 'r'
                        AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = c.oid AND k.contype = 'p')), 'missing PK';
END $b$ $t$);
SELECT pg_temp.expect_ok('Structure', 'All foreign keys are validated (no orphan rows)', $t$ DO $b$ BEGIN
  ASSERT (SELECT count(*) FROM pg_constraint WHERE contype = 'f' AND connamespace = 'public'::regnamespace) >= 50, 'fk count';
  ASSERT NOT EXISTS (SELECT 1 FROM pg_constraint WHERE contype = 'f' AND NOT convalidated), 'unvalidated fk';
END $b$ $t$);
SELECT pg_temp.expect_ok('Structure', 'Every table and column has a description', $t$ DO $b$ BEGIN
  ASSERT NOT EXISTS (SELECT 1 FROM information_schema.columns c
                      JOIN pg_class t ON t.relname = c.table_name AND t.relkind = 'r'
                      JOIN pg_namespace n ON n.oid = t.relnamespace AND n.nspname = 'public'
                     WHERE c.table_schema = 'public' AND col_description(t.oid, c.ordinal_position) IS NULL), 'column without comment';
  ASSERT NOT EXISTS (SELECT 1 FROM pg_class t JOIN pg_namespace n ON n.oid = t.relnamespace
                     WHERE n.nspname = 'public' AND t.relkind = 'r' AND obj_description(t.oid, 'pg_class') IS NULL), 'table without comment';
END $b$ $t$);
SELECT pg_temp.expect_ok('Reference data', '17 NCR cities/municipality, 11 categories, 6 rejection reasons, 4 authorities, 2 recommended per category, 5 tips', $t$ DO $b$ BEGIN
  ASSERT (SELECT count(*) FROM cities) = 17;
  ASSERT (SELECT count(*) FROM incident_categories) = 11;
  ASSERT (SELECT count(*) FROM rejection_reasons) = 6;
  ASSERT (SELECT count(*) FROM authorities) = 4;
  ASSERT NOT EXISTS (SELECT category_id FROM incident_categories c
                      WHERE (SELECT count(*) FROM category_authorities a WHERE a.category_id = c.category_id) <> 2);
  ASSERT (SELECT count(*) FROM safety_tips) = 5;
END $b$ $t$);

-- =====================================================================
-- 2. ACCOUNTS AND SECURITY
-- =====================================================================
SELECT pg_temp.expect_ok('Accounts', 'Register a Reporting User after OTP verification (profile and password history created)', $t$ DO $b$
DECLARE v UUID;
BEGIN
  INSERT INTO users (role, email, contact_number, city_id, password_hash, email_verified_at)
  VALUES ('reporting_user', 'test.user@example.com', '09179990000', (SELECT city_id FROM cities WHERE name = 'Pasig City'), '$test$h1', now())
  RETURNING user_id INTO v;
  INSERT INTO reporting_user_profiles (user_id, first_name, surname, birthdate, sex, privacy_accepted_at)
  VALUES (v, 'Maria Clara', 'Dela Cruz', '1999-02-02', 'Female', now());
  ASSERT (SELECT push_notifications_enabled OR email_notifications_enabled FROM users WHERE user_id = v) = FALSE, 'notifications must be off by default';
  ASSERT (SELECT count(*) FROM password_history WHERE user_id = v) = 1, 'password history';
END $b$ $t$);
SELECT pg_temp.expect_fail('Accounts', 'Contact number must be exactly 11 digits',
  $s$ UPDATE users SET contact_number = '0917123' WHERE email = 'paolo.santos@example.com' $s$, '23514');
SELECT pg_temp.expect_fail('Accounts', 'Email already registered',
  $s$ INSERT INTO users (role, email, contact_number, city_id, password_hash, email_verified_at)
      VALUES ('reporting_user', 'paolo.santos@example.com', '09170001111', 1, 'x', now()) $s$, '23505');
SELECT pg_temp.expect_fail('Accounts', 'Email is stored in lower case',
  $s$ INSERT INTO users (role, email, contact_number, city_id, password_hash, email_verified_at)
      VALUES ('reporting_user', 'Upper.Case@example.com', '09170001111', 1, 'x', now()) $s$, '23514');
SELECT pg_temp.expect_fail('Accounts', 'A Reporting User account cannot exist before verification',
  $s$ INSERT INTO users (role, email, contact_number, city_id, password_hash)
      VALUES ('reporting_user', 'unverified@example.com', '09170001111', 1, 'x') $s$, '23514');
SELECT pg_temp.expect_fail('Accounts', 'Name with digits is refused (Use letters only)',
  $s$ UPDATE reporting_user_profiles SET first_name = 'G4briel' WHERE user_id = '00000000-0000-0000-0000-0000000000a1' $s$, '23514');
SELECT pg_temp.expect_fail('Accounts', 'Officer must have an assigned city',
  $s$ INSERT INTO users (role, email, contact_number) VALUES ('authorized_officer', 'no.city@example.com', '09170001111') $s$, '23514');
SELECT pg_temp.expect_fail('Accounts', 'A role cannot be changed',
  $s$ UPDATE users SET role = 'admin' WHERE email = 'paolo.santos@example.com' $s$, '23514');
SELECT pg_temp.expect_fail('Accounts', 'A Reporting User profile cannot be attached to an officer',
  $s$ INSERT INTO reporting_user_profiles (user_id, first_name, surname, birthdate, sex, privacy_accepted_at)
      VALUES ('00000000-0000-0000-0000-0000000000f2', 'L', 'Cruz', '1990-01-01', 'Male', now()) $s$, '23514');
SELECT pg_temp.expect_fail('Accounts', 'Login lock counter stops at 3 failed attempts',
  $s$ UPDATE users SET failed_login_attempts = 4 WHERE email = 'paolo.santos@example.com' $s$, '23514');
SELECT pg_temp.expect_ok('Accounts', 'Suspend with a reason, then Reactivate', $t$ DO $b$ BEGIN
  INSERT INTO account_status_changes (user_id, new_status, reason, changed_by)
  VALUES ('00000000-0000-0000-0000-0000000000a4', 'suspended', 'Repeated fake reports', '00000000-0000-0000-0000-00000000ad01');
  ASSERT (SELECT account_status FROM users WHERE user_id = '00000000-0000-0000-0000-0000000000a4') = 'suspended';
  ASSERT (SELECT suspension_reason FROM v_user_management WHERE user_id = '00000000-0000-0000-0000-0000000000a4') = 'Repeated fake reports';
  INSERT INTO account_status_changes (user_id, new_status, changed_by)
  VALUES ('00000000-0000-0000-0000-0000000000a4', 'active', '00000000-0000-0000-0000-00000000ad01');
  ASSERT (SELECT account_status FROM users WHERE user_id = '00000000-0000-0000-0000-0000000000a4') = 'active';
  ASSERT (SELECT count(*) FROM account_status_changes WHERE user_id = '00000000-0000-0000-0000-0000000000a4') = 2;
END $b$ $t$);
SELECT pg_temp.expect_fail('Accounts', 'Suspension needs a reason',
  $s$ INSERT INTO account_status_changes (user_id, new_status, changed_by)
      VALUES ('00000000-0000-0000-0000-0000000000a1', 'suspended', '00000000-0000-0000-0000-00000000ad01') $s$, '23514');
SELECT pg_temp.expect_fail('Accounts', 'Only the Admin can suspend accounts',
  $s$ INSERT INTO account_status_changes (user_id, new_status, reason, changed_by)
      VALUES ('00000000-0000-0000-0000-0000000000a1', 'suspended', 'x', '00000000-0000-0000-0000-0000000000f1') $s$, '23514');
SELECT pg_temp.expect_fail('Accounts', 'Admin accounts cannot be suspended in User Management',
  $s$ INSERT INTO account_status_changes (user_id, new_status, reason, changed_by)
      VALUES ('00000000-0000-0000-0000-00000000ad01', 'suspended', 'x', '00000000-0000-0000-0000-00000000ad01') $s$, '23514');
SELECT pg_temp.expect_fail('Security', 'Session longer than 15 minutes is refused',
  $s$ INSERT INTO user_sessions (user_id, token_hash, expires_at)
      VALUES ('00000000-0000-0000-0000-0000000000a1', 't2', now() + INTERVAL '30 minutes') $s$, '23514');
SELECT pg_temp.expect_ok('Security', 'A new OTP replaces the previous one (only the latest code is valid)', $t$ DO $b$ BEGIN
  INSERT INTO verification_codes (purpose, subject_email, channel, sent_to, code_hash, created_at, expires_at, resend_available_at)
  VALUES ('registration', 'otp.test@example.com', 'email', 'otp.test@example.com', 'h1', now(), now() + INTERVAL '5 minutes', now() + INTERVAL '1 minute');
  -- Use SMS instead: a new 5-minute code, Resend after 1 minute
  INSERT INTO verification_codes (purpose, subject_email, channel, sent_to, code_hash, created_at, expires_at, resend_available_at)
  VALUES ('registration', 'otp.test@example.com', 'sms', '09171234567', 'h2', now(), now() + INTERVAL '5 minutes', now() + INTERVAL '1 minute');
  ASSERT (SELECT count(*) FROM verification_codes WHERE subject_email = 'otp.test@example.com'
           AND consumed_at IS NULL AND invalidated_at IS NULL) = 1;
END $b$ $t$);
SELECT pg_temp.expect_ok('Security', 'A resent registration OTP is valid for 5 minutes and Resend unlocks after 1 minute',
  $s$ INSERT INTO verification_codes (purpose, subject_email, channel, sent_to, code_hash, is_resend, created_at, expires_at, resend_available_at)
      VALUES ('registration', 'x@example.com', 'email', 'x@example.com', 'h', TRUE, now(), now() + INTERVAL '5 minutes', now() + INTERVAL '1 minute') $s$);
SELECT pg_temp.expect_fail('Security', 'A registration OTP that lasts only 1 minute is refused (every code lasts 5 minutes)',
  $s$ INSERT INTO verification_codes (purpose, subject_email, channel, sent_to, code_hash, is_resend, created_at, expires_at, resend_available_at)
      VALUES ('registration', 'x@example.com', 'email', 'x@example.com', 'h', TRUE, now(), now() + INTERVAL '1 minute', now() + INTERVAL '1 minute') $s$, '23514');
SELECT pg_temp.expect_fail('Security', 'Resend must unlock 1 minute after a code is sent, not 5 minutes',
  $s$ INSERT INTO verification_codes (purpose, subject_email, channel, sent_to, code_hash, created_at, expires_at, resend_available_at)
      VALUES ('registration', 'y@example.com', 'email', 'y@example.com', 'h', now(), now() + INTERVAL '5 minutes', now() + INTERVAL '5 minutes') $s$, '23514');
SELECT pg_temp.expect_fail('Security', 'Password-reset codes go by email only and last 5 minutes',
  $s$ INSERT INTO verification_codes (purpose, user_id, subject_email, channel, sent_to, code_hash, created_at, expires_at, resend_available_at)
      VALUES ('password_reset', '00000000-0000-0000-0000-0000000000a1', 'paolo.santos@example.com', 'sms', '09171110001', 'h',
              now(), now() + INTERVAL '5 minutes', now() + INTERVAL '1 minute') $s$, '23514');

-- =====================================================================
-- 3. REPORT SUBMISSION (SLOT 2)
-- =====================================================================
SELECT pg_temp.expect_ok('Reports', 'Draft -> Submitted gets an ITP-YYYY-NNNN number and city officers are notified', $t$ DO $b$
DECLARE v UUID; v_ref TEXT;
BEGIN
  INSERT INTO reports (reporter_id, category_id, incident_at, description, city_id, suspect_contact_number)
  VALUES ('00000000-0000-0000-0000-0000000000a2', (SELECT category_id FROM incident_categories WHERE name = 'Romance scam'),
          now() - INTERVAL '2 days', 'Met someone online who kept asking for money for a ticket.', (SELECT city_id FROM cities WHERE name = 'Quezon City'), '09998887777')
  RETURNING report_id INTO v;
  ASSERT (SELECT reference_no FROM reports WHERE report_id = v) IS NULL, 'draft has no reference';
  UPDATE reports SET status = 'submitted' WHERE report_id = v;
  SELECT reference_no INTO v_ref FROM reports WHERE report_id = v;
  ASSERT v_ref ~ '^ITP-[0-9]{4}-[0-9]{4}$', 'reference format';
  ASSERT (SELECT count(*) FROM notifications WHERE report_id = v AND type = 'new_report') = 2, 'both Quezon City officers notified';
  ASSERT (SELECT count(*) FROM notifications WHERE report_id = v AND type = 'report_submitted') = 1, 'reporter notified';
END $b$ $t$);
SELECT pg_temp.expect_fail('Reports', 'Description needs at least 20 characters on submit',
  $s$ INSERT INTO reports (reporter_id, category_id, incident_at, description, city_id, status)
      VALUES ('00000000-0000-0000-0000-0000000000a2', 1, now(), 'Too short', 1, 'submitted') $s$, '23514');
SELECT pg_temp.expect_fail('Reports', 'Description over 1,000 characters is refused',
  $s$ INSERT INTO reports (reporter_id, category_id, incident_at, description, city_id, status)
      VALUES ('00000000-0000-0000-0000-0000000000a2', 1, now(), repeat('a', 1001), 1, 'submitted') $s$, '22001');
SELECT pg_temp.expect_fail('Reports', 'City (within NCR) is required on submit',
  $s$ INSERT INTO reports (reporter_id, category_id, incident_at, description, status)
      VALUES ('00000000-0000-0000-0000-0000000000a2', 1, now(), 'A long enough description of the incident.', 'submitted') $s$, '23514');
SELECT pg_temp.expect_fail('Reports', 'Other (Specify) needs the typed incident type',
  $s$ INSERT INTO reports (reporter_id, category_id, incident_at, description, city_id, status)
      VALUES ('00000000-0000-0000-0000-0000000000a2', (SELECT category_id FROM incident_categories WHERE name = 'Other (Specify)'),
              now(), 'A long enough description of the incident.', 1, 'submitted') $s$, '23514');
SELECT pg_temp.expect_fail('Reports', 'Unknown incident category is refused',
  $s$ UPDATE reports SET category_id = 99 WHERE report_id = '00000000-0000-0000-0000-0000000000b6' $s$, '23503');
SELECT pg_temp.expect_fail('Reports', 'Only a Reporting User can own a report',
  $s$ INSERT INTO reports (reporter_id) VALUES ('00000000-0000-0000-0000-0000000000f1') $s$, '23514');
SELECT pg_temp.expect_fail('Evidence', 'MP4 is not an accepted evidence type (PNG, JPG, PDF only)',
  $s$ INSERT INTO evidence_files (report_id, file_name, file_type, file_size_bytes, storage_key, uploaded_by)
      VALUES ('00000000-0000-0000-0000-0000000000b6', 'clip.mp4', 'MP4', 1000, 'k/clip.mp4', '00000000-0000-0000-0000-0000000000a1') $s$, '23514');
SELECT pg_temp.expect_fail('Evidence', 'Files over 10 MB are refused',
  $s$ INSERT INTO evidence_files (report_id, file_name, file_type, file_size_bytes, storage_key, uploaded_by)
      VALUES ('00000000-0000-0000-0000-0000000000b6', 'big.pdf', 'PDF', 10485761, 'k/big.pdf', '00000000-0000-0000-0000-0000000000a1') $s$, '23514');
SELECT pg_temp.expect_ok('Evidence', 'Deleting a draft also removes its evidence', $t$ DO $b$ BEGIN
  INSERT INTO evidence_files (report_id, file_name, file_type, file_size_bytes, storage_key, uploaded_by)
  VALUES ('00000000-0000-0000-0000-0000000000b6', 'draft.png', 'PNG', 2000, 'k/draft.png', '00000000-0000-0000-0000-0000000000a1');
  DELETE FROM reports WHERE report_id = '00000000-0000-0000-0000-0000000000b6';
  ASSERT NOT EXISTS (SELECT 1 FROM evidence_files WHERE storage_key = 'k/draft.png');
END $b$ $t$);
SELECT pg_temp.expect_fail('Evidence', 'After submission, files can only come through Add More Evidence',
  $s$ INSERT INTO evidence_files (report_id, file_name, file_type, file_size_bytes, storage_key, uploaded_by)
      VALUES ('00000000-0000-0000-0000-0000000000b1', 'late.png', 'PNG', 2000, 'k/late.png', '00000000-0000-0000-0000-0000000000a2') $s$, '23514');
SELECT pg_temp.expect_fail('Evidence', 'Submitted evidence cannot be removed',
  $s$ DELETE FROM evidence_files WHERE storage_key = 'evidence/b2/screenshot-1.png' $s$, '23000');
SELECT pg_temp.expect_fail('Evidence', 'Only the report owner uploads evidence',
  $s$ INSERT INTO evidence_files (report_id, file_name, file_type, file_size_bytes, storage_key, uploaded_by)
      VALUES ('00000000-0000-0000-0000-0000000000b6', 'x.png', 'PNG', 2000, 'k/x.png', '00000000-0000-0000-0000-0000000000a2') $s$, '23514');

-- =====================================================================
-- 4. TRACKING AND WITHDRAWAL (SLOT 3)
-- =====================================================================
SELECT pg_temp.expect_ok('Tracking', 'Dashboard Total counts Rejected but not drafts or withdrawn reports', $t$ DO $b$ BEGIN
  ASSERT (SELECT total FROM v_reporting_user_counts WHERE user_id = '00000000-0000-0000-0000-0000000000a4') = 1, 'Liza: 1 rejected, 1 withdrawn';
  ASSERT (SELECT total FROM v_reporting_user_counts WHERE user_id = '00000000-0000-0000-0000-0000000000a1') = 2, 'Paolo: draft not counted';
  ASSERT (SELECT resolved FROM v_reporting_user_counts WHERE user_id = '00000000-0000-0000-0000-0000000000a1') = 1;
END $b$ $t$);
SELECT pg_temp.expect_ok('Tracking', 'Reporter timeline hides first screening and Admin return; officers see them', $t$ DO $b$ BEGIN
  ASSERT NOT EXISTS (SELECT 1 FROM v_status_timeline t JOIN reports r USING (report_id)
                      WHERE r.reference_no = 'ITP-2026-0004' AND t.event_type IN ('first_screening_passed', 'returned_to_officer'));
  ASSERT (SELECT count(*) FROM report_events e JOIN reports r USING (report_id)
           WHERE r.reference_no = 'ITP-2026-0004' AND e.event_type IN ('first_screening_passed', 'returned_to_officer')) = 3;
END $b$ $t$);
SELECT pg_temp.expect_fail('Tracking', 'A report Under Review can no longer be withdrawn',
  $s$ UPDATE reports SET status = 'withdrawn' WHERE report_id = '00000000-0000-0000-0000-0000000000b1' $s$, '23514');
SELECT pg_temp.expect_fail('Tracking', 'Submitted reports are never hard-deleted',
  $s$ DELETE FROM reports WHERE report_id = '00000000-0000-0000-0000-0000000000b8' $s$, '23000');
SELECT pg_temp.expect_fail('Tracking', 'A submitted report cannot be edited',
  $s$ UPDATE reports SET description = 'Changed description after submission.' WHERE report_id = '00000000-0000-0000-0000-0000000000b1' $s$, '23514');
SELECT pg_temp.expect_fail('Tracking', 'History entries cannot be changed',
  $s$ UPDATE report_events SET message = 'x' WHERE event_id = (SELECT min(event_id) FROM report_events) $s$, '23000');

-- =====================================================================
-- 5. REVIEW, INFORMATION REQUEST, REJECT, RESOLVE (SLOT 5)
-- =====================================================================
SELECT pg_temp.expect_ok('Review', 'Request info -> Needs More Information with a 3-day deadline -> Add More Evidence -> back to Under Review', $t$ DO $b$
DECLARE v_req UUID := gen_random_uuid();
BEGIN
  INSERT INTO information_requests (request_id, report_id, requested_by, reason, info_needed)
  VALUES (v_req, '00000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000f1', 'Missing payment proof', 'Screenshot of the fee payment.');
  ASSERT (SELECT status FROM reports WHERE report_id = '00000000-0000-0000-0000-0000000000b1') = 'needs_more_information';
  ASSERT (SELECT due_at - requested_at FROM information_requests WHERE request_id = v_req) = INTERVAL '3 days';
  INSERT INTO evidence_files (report_id, request_id, file_name, file_type, file_size_bytes, storage_key, uploaded_by)
  VALUES ('00000000-0000-0000-0000-0000000000b1', v_req, 'fee.jpg', 'JPG', 5000, 'k/fee.jpg', '00000000-0000-0000-0000-0000000000a2');
  UPDATE information_requests SET responded_at = now() WHERE request_id = v_req;
  ASSERT (SELECT status FROM reports WHERE report_id = '00000000-0000-0000-0000-0000000000b1') = 'under_review';
  ASSERT EXISTS (SELECT 1 FROM notifications WHERE type = 'reporter_replied' AND recipient_id = '00000000-0000-0000-0000-0000000000f1'
                    AND report_id = '00000000-0000-0000-0000-0000000000b1');
END $b$ $t$);
SELECT pg_temp.expect_fail('Review', 'A response after the 3-day deadline is refused',
  $s$ DO $b$ DECLARE v UUID := gen_random_uuid(); BEGIN
        INSERT INTO information_requests (request_id, report_id, requested_by, reason, info_needed)
        VALUES (v, '00000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000f1', 'Missing payment proof', 'Receipt');
        UPDATE information_requests SET responded_at = due_at + INTERVAL '1 minute', response_text = 'Late answer' WHERE request_id = v;
      END $b$ $s$, '23514');
SELECT pg_temp.expect_fail('Review', 'Information can be requested only while Under Review',
  $s$ INSERT INTO information_requests (report_id, requested_by, reason, info_needed)
      VALUES ('00000000-0000-0000-0000-0000000000b3', '00000000-0000-0000-0000-0000000000f1', 'r', 'i') $s$, '23514');
SELECT pg_temp.expect_fail('Review', 'An officer from another city cannot act on the report',
  $s$ INSERT INTO information_requests (report_id, requested_by, reason, info_needed)
      VALUES ('00000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000f3', 'r', 'i') $s$, '23514');
SELECT pg_temp.expect_fail('Review', 'Verify needs all 5 checks',
  $s$ INSERT INTO first_screenings (report_id, officer_id, chk_information_reviewed, chk_evidence_examined, chk_details_complete, chk_incident_legitimate, chk_report_relevant)
      VALUES ('00000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000f1', TRUE, TRUE, FALSE, TRUE, TRUE) $s$, '23514');
SELECT pg_temp.expect_fail('Review', 'An officer cannot mark a report Verified without the Admin''s second screening',
  $s$ UPDATE reports SET status = 'verified' WHERE report_id = '00000000-0000-0000-0000-0000000000b1' $s$, '23514');
SELECT pg_temp.expect_fail('Review', 'Status cannot skip steps (Submitted -> Resolved)',
  $s$ DO $b$ DECLARE v UUID; BEGIN
        INSERT INTO reports (reporter_id, category_id, incident_at, description, city_id, status)
        VALUES ('00000000-0000-0000-0000-0000000000a2', 1, now(), 'A long enough description of the incident.', 1, 'submitted')
        RETURNING report_id INTO v;
        UPDATE reports SET status = 'resolved' WHERE report_id = v;
      END $b$ $s$, '23514');
SELECT pg_temp.expect_ok('Review', 'Reject with a reason and explanation -> Rejected (final)', $t$ DO $b$ BEGIN
  INSERT INTO report_rejections (report_id, reason_id, explanation, rejected_by)
  VALUES ('00000000-0000-0000-0000-0000000000b1', (SELECT reason_id FROM rejection_reasons WHERE name = 'No supporting evidence'),
          'The screenshots do not show the payment or the seller account.', '00000000-0000-0000-0000-0000000000f1');
  ASSERT (SELECT status FROM reports WHERE report_id = '00000000-0000-0000-0000-0000000000b1') = 'rejected';
END $b$ $t$);
SELECT pg_temp.expect_fail('Review', 'Rejection explanation cannot be blank',
  $s$ INSERT INTO report_rejections (report_id, reason_id, explanation, rejected_by)
      VALUES ('00000000-0000-0000-0000-0000000000b1', 1, '   ', '00000000-0000-0000-0000-0000000000f1') $s$, '23514');
SELECT pg_temp.expect_fail('Review', 'A rejected report cannot be reopened',
  $s$ UPDATE reports SET status = 'under_review' WHERE report_id = '00000000-0000-0000-0000-0000000000b4' $s$, '23514');
SELECT pg_temp.expect_fail('Review', 'Only a Verified report can be resolved',
  $s$ INSERT INTO report_resolutions (report_id, resolved_by) VALUES ('00000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000f1') $s$, '23514');
SELECT pg_temp.expect_ok('Review', 'Resolve a Verified report (outcome message optional)', $t$ DO $b$ BEGIN
  INSERT INTO report_resolutions (report_id, resolved_by) VALUES ('00000000-0000-0000-0000-0000000000b2', '00000000-0000-0000-0000-0000000000f1');
  ASSERT (SELECT status FROM reports WHERE report_id = '00000000-0000-0000-0000-0000000000b2') = 'resolved';
END $b$ $t$);

-- =====================================================================
-- 6. ADMIN SECOND SCREENING (SLOT 4)
-- =====================================================================
SELECT pg_temp.expect_ok('Admin', 'First screening -> Second Screening queue -> Approve -> Verified with an INC- record', $t$ DO $b$ BEGIN
  INSERT INTO first_screenings (report_id, officer_id, chk_information_reviewed, chk_evidence_examined, chk_details_complete, chk_incident_legitimate, chk_report_relevant)
  VALUES ('00000000-0000-0000-0000-0000000000b5', '00000000-0000-0000-0000-0000000000f2', TRUE, TRUE, TRUE, TRUE, TRUE);
  ASSERT (SELECT status FROM reports WHERE report_id = '00000000-0000-0000-0000-0000000000b5') = 'under_review', 'still Under Review';
  ASSERT (SELECT pending_screenings FROM v_admin_dashboard_counts) = 1;
  INSERT INTO second_screenings (screening_id, admin_id, decision)
  SELECT screening_id, '00000000-0000-0000-0000-00000000ad01', 'approved' FROM v_second_screening_queue;
  ASSERT (SELECT status FROM reports WHERE report_id = '00000000-0000-0000-0000-0000000000b5') = 'verified';
  ASSERT (SELECT incident_no FROM incident_records WHERE report_id = '00000000-0000-0000-0000-0000000000b5') ~ '^INC-[0-9]{5}$';
  ASSERT EXISTS (SELECT 1 FROM notifications WHERE type = 'final_review_complete' AND recipient_id = '00000000-0000-0000-0000-0000000000f2');
END $b$ $t$);
SELECT pg_temp.expect_fail('Admin', 'Return to Officer needs a reason and a note',
  $s$ DO $b$ DECLARE v UUID; BEGIN
        INSERT INTO first_screenings (report_id, officer_id, chk_information_reviewed, chk_evidence_examined, chk_details_complete, chk_incident_legitimate, chk_report_relevant)
        VALUES ('00000000-0000-0000-0000-0000000000b5', '00000000-0000-0000-0000-0000000000f2', TRUE, TRUE, TRUE, TRUE, TRUE) RETURNING screening_id INTO v;
        INSERT INTO second_screenings (screening_id, admin_id, decision, return_reason) VALUES (v, '00000000-0000-0000-0000-00000000ad01', 'returned', 'Reason only');
      END $b$ $s$, '23514');
SELECT pg_temp.expect_fail('Admin', 'Only the Admin can do the second screening',
  $s$ DO $b$ DECLARE v UUID; BEGIN
        INSERT INTO first_screenings (report_id, officer_id, chk_information_reviewed, chk_evidence_examined, chk_details_complete, chk_incident_legitimate, chk_report_relevant)
        VALUES ('00000000-0000-0000-0000-0000000000b5', '00000000-0000-0000-0000-0000000000f2', TRUE, TRUE, TRUE, TRUE, TRUE) RETURNING screening_id INTO v;
        INSERT INTO second_screenings (screening_id, admin_id, decision) VALUES (v, '00000000-0000-0000-0000-0000000000f1', 'approved');
      END $b$ $s$, '23514');
SELECT pg_temp.expect_fail('Admin', 'A report cannot be screened twice while it waits for the Admin',
  $s$ INSERT INTO first_screenings (report_id, officer_id, chk_information_reviewed, chk_evidence_examined, chk_details_complete, chk_incident_legitimate, chk_report_relevant)
      SELECT '00000000-0000-0000-0000-0000000000b5', '00000000-0000-0000-0000-0000000000f2', TRUE, TRUE, TRUE, TRUE, TRUE
        FROM generate_series(1, 2) $s$, '23514');

-- =====================================================================
-- 7. CONNECTION DETECTION, CASES, ACCESS (SLOT 6)
-- =====================================================================
SELECT pg_temp.expect_ok('Connections', 'Suggestions match the contact number, exclude reports already in the same case', $t$ DO $b$ BEGIN
  ASSERT EXISTS (SELECT 1 FROM v_connection_suggestions WHERE source_reference_no = 'ITP-2026-0003' AND suggested_reference_no = 'ITP-2026-0002' AND NOT same_city);
  ASSERT NOT EXISTS (SELECT 1 FROM v_connection_suggestions WHERE source_reference_no = 'ITP-2026-0003' AND suggested_reference_no = 'ITP-2026-0001');
END $b$ $t$);
SELECT pg_temp.expect_fail('Connections', 'Dismissal reason of only spaces is refused',
  $s$ INSERT INTO suggestion_dismissals (source_report_id, suggested_report_id, reason, dismissed_by)
      VALUES ('00000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b7', '    ', '00000000-0000-0000-0000-0000000000f1') $s$, '23514');
SELECT pg_temp.expect_fail('Connections', 'A confirmed link cannot be removed',
  $s$ DELETE FROM case_reports WHERE report_id = '00000000-0000-0000-0000-0000000000b1' $s$, '23000');
SELECT pg_temp.expect_fail('Connections', 'An officer cannot link another city''s report',
  $s$ INSERT INTO case_reports (case_id, report_id, added_by)
      VALUES ('00000000-0000-0000-0000-0000000000c1', '00000000-0000-0000-0000-0000000000b7', '00000000-0000-0000-0000-0000000000f1') $s$, '23514');
SELECT pg_temp.expect_fail('Connections', 'A report belongs to at most one case',
  $s$ DO $b$ DECLARE v UUID; BEGIN
        INSERT INTO cases (title, created_by) VALUES ('Second case', '00000000-0000-0000-0000-0000000000f1') RETURNING case_id INTO v;
        INSERT INTO case_reports (case_id, report_id, added_by) VALUES (v, '00000000-0000-0000-0000-0000000000b2', '00000000-0000-0000-0000-0000000000f1');
      END $b$ $s$, '23505');
SELECT pg_temp.expect_fail('Connections', 'A rejected report cannot be linked',
  $s$ INSERT INTO case_reports (case_id, report_id, added_by)
      VALUES ('00000000-0000-0000-0000-0000000000c1', '00000000-0000-0000-0000-0000000000b4', '00000000-0000-0000-0000-0000000000f1') $s$, '23514');
SELECT pg_temp.expect_ok('Access', 'Who can open evidence: owner, Admin, same-city officer (unless switched off), other-city officer only for Verified', $t$ DO $b$ BEGIN
  ASSERT fn_can_open_evidence('00000000-0000-0000-0000-0000000000a3', '00000000-0000-0000-0000-0000000000b2');          -- owner
  ASSERT NOT fn_can_open_evidence('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000b2');      -- another Reporting User
  ASSERT fn_can_open_evidence('00000000-0000-0000-0000-00000000ad01', '00000000-0000-0000-0000-0000000000b2');          -- Admin
  ASSERT fn_can_open_evidence('00000000-0000-0000-0000-0000000000f3', '00000000-0000-0000-0000-0000000000b2');          -- Makati officer, Verified report
  ASSERT NOT fn_can_open_evidence('00000000-0000-0000-0000-0000000000f3', '00000000-0000-0000-0000-0000000000b1');      -- Makati officer, Under Review
  UPDATE evidence_access SET can_open = FALSE, updated_by = '00000000-0000-0000-0000-00000000ad01'
   WHERE report_id = '00000000-0000-0000-0000-0000000000b2' AND officer_id = '00000000-0000-0000-0000-0000000000f2';
  ASSERT NOT fn_can_open_evidence('00000000-0000-0000-0000-0000000000f2', '00000000-0000-0000-0000-0000000000b2');      -- switched off
  ASSERT (SELECT count(*) FROM audit_logs WHERE action = 'access_changed') = 2, 'change logged';
END $b$ $t$);
SELECT pg_temp.expect_fail('Access', 'Audit log entries cannot be edited or deleted',
  $s$ DELETE FROM audit_logs $s$, '23000');

-- =====================================================================
-- 8. NOTIFICATIONS
-- =====================================================================
SELECT pg_temp.expect_ok('Notifications', 'Mark all read sets the unread count to zero', $t$ DO $b$ BEGIN
  ASSERT (SELECT count(*) FROM notifications WHERE recipient_id = '00000000-0000-0000-0000-0000000000a1' AND read_at IS NULL) > 0;
  UPDATE notifications SET read_at = now() WHERE recipient_id = '00000000-0000-0000-0000-0000000000a1' AND read_at IS NULL;
  ASSERT (SELECT count(*) FROM notifications WHERE recipient_id = '00000000-0000-0000-0000-0000000000a1' AND read_at IS NULL) = 0;
END $b$ $t$);
SELECT pg_temp.expect_ok('Notifications', 'Push text never contains the description', $t$ DO $b$ BEGIN
  ASSERT NOT EXISTS (SELECT 1 FROM notifications n JOIN reports r USING (report_id)
                      WHERE r.description IS NOT NULL AND position(r.description IN n.body) > 0);
END $b$ $t$);

-- =====================================================================
-- 9. DEC 6, 2026 DECISIONS: SLOT 2 FORM, LIMITED REPORT VIEW, EVIDENCE ACCESS
-- =====================================================================
SELECT pg_temp.expect_ok('Reports', 'Title is generated from the description (no title field; cut at a whole word, with …)', $t$ DO $b$
DECLARE v UUID;
BEGIN
  INSERT INTO reports (reporter_id, category_id, title, description, city_id)
  VALUES ('00000000-0000-0000-0000-0000000000a2', 1, 'Typed title is ignored', 'Paid 4,800 pesos for a camera, then got blocked.', 1)
  RETURNING report_id INTO v;
  ASSERT (SELECT title FROM reports WHERE report_id = v) = 'Paid 4,800 pesos for a camera, then got blocked.', 'short description kept whole';
  UPDATE reports SET description = 'Paid 4,800 pesos via e-wallet for a pre-loved camera, then the seller blocked me.' WHERE report_id = v;
  ASSERT (SELECT title FROM reports WHERE report_id = v) = 'Paid 4,800 pesos via e-wallet for a pre-loved…', 'cut at the last whole word';
  UPDATE reports SET incident_at = now(), status = 'submitted' WHERE report_id = v;
  ASSERT (SELECT title FROM reports WHERE report_id = v) = 'Paid 4,800 pesos via e-wallet for a pre-loved…', 'kept on submit';
END $b$ $t$);
SELECT pg_temp.expect_fail('Reports', 'The title of a submitted report cannot be changed',
  $s$ UPDATE reports SET title = 'Another title' WHERE report_id = '00000000-0000-0000-0000-0000000000b2' $s$, '23514');
SELECT pg_temp.expect_ok('Reports', 'Optional platform (Other + Please specify), suspect link and amount lost are kept on submit', $t$ DO $b$
DECLARE v UUID;
BEGIN
  INSERT INTO reports (reporter_id, category_id, incident_at, description, city_id, incident_platform, platform_other_text,
                       suspect_name, suspect_link, amount_lost, status)
  VALUES ('00000000-0000-0000-0000-0000000000a2', 1, now(), 'A long enough description of the incident.', 1, 'Other', 'Viber',
          'Sample Seller', 'https://example.com/sample-seller', 2500.50, 'submitted') RETURNING report_id INTO v;
  ASSERT (SELECT amount_lost FROM reports WHERE report_id = v) = 2500.50, 'amount kept';
  ASSERT (SELECT platform_other_text FROM reports WHERE report_id = v) = 'Viber', 'platform text kept';
END $b$ $t$);
SELECT pg_temp.expect_fail('Reports', 'Platform must be one of the form''s options',
  $s$ INSERT INTO reports (reporter_id, category_id, description, city_id, incident_platform)
      VALUES ('00000000-0000-0000-0000-0000000000a2', 1, 'A long enough description of the incident.', 1, 'Instagram') $s$, '23514');
SELECT pg_temp.expect_fail('Reports', 'Please specify text is allowed only when the platform is Other',
  $s$ INSERT INTO reports (reporter_id, category_id, description, city_id, incident_platform, platform_other_text)
      VALUES ('00000000-0000-0000-0000-0000000000a2', 1, 'A long enough description of the incident.', 1, 'SMS', 'Viber') $s$, '23514');
SELECT pg_temp.expect_fail('Reports', 'Amount lost cannot be negative',
  $s$ INSERT INTO reports (reporter_id, category_id, description, city_id, amount_lost)
      VALUES ('00000000-0000-0000-0000-0000000000a2', 1, 'A long enough description of the incident.', 1, -1) $s$, '23514');
SELECT pg_temp.expect_fail('Reports', 'Amount lost and link of a submitted report cannot be changed',
  $s$ UPDATE reports SET amount_lost = 999 WHERE report_id = '00000000-0000-0000-0000-0000000000b2' $s$, '23514');
SELECT pg_temp.expect_ok('Access', 'Limited Report View: team fields only, no reporter data, title, time or amount', $t$ DO $b$ BEGIN
  ASSERT (SELECT array_agg(column_name::text ORDER BY ordinal_position) FROM information_schema.columns
           WHERE table_name = 'v_limited_report_view')
       = ARRAY['report_id','reference_no','status','category','description','incident_date','place','handled_by_city',
               'suspect_name','suspect_account','suspect_link','suspect_contact_number','evidence_count'], 'column list';
  ASSERT NOT EXISTS (SELECT 1 FROM v_limited_report_view v JOIN reports r USING (report_id)
                      WHERE r.status NOT IN ('verified', 'resolved')), 'verified and resolved only';
END $b$ $t$);
SELECT pg_temp.expect_fail('Access', 'Evidence switches exist only for officers of the report''s city',
  $s$ INSERT INTO evidence_access (report_id, officer_id, can_open, updated_by)
      VALUES ('00000000-0000-0000-0000-0000000000b2', '00000000-0000-0000-0000-0000000000f3', FALSE,
              '00000000-0000-0000-0000-00000000ad01') $s$, '23514');
SELECT pg_temp.expect_fail('Access', 'An officer of another city cannot save evidence switches',
  $s$ UPDATE evidence_access SET can_open = FALSE, updated_by = '00000000-0000-0000-0000-0000000000f3'
       WHERE report_id = '00000000-0000-0000-0000-0000000000b2' $s$, '23514');

-- =====================================================================
-- RESULTS
-- =====================================================================
\pset footer off
SELECT n AS "#", area, test, outcome, detail FROM test_results ORDER BY n;
SELECT count(*) AS tests, count(*) FILTER (WHERE outcome = 'PASS') AS passed, count(*) FILTER (WHERE outcome = 'FAIL') AS failed
  FROM test_results;
