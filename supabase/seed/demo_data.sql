-- iTracePH demo data for Supabase: the team's sample data
-- (Database/07_seed_sample.sql, fictional people and values) loaded onto the
-- Supabase project, so the officer screens and the backend have reports in
-- every status.
--
-- Run ONCE in the Supabase SQL Editor, as one script; a second run fails and
-- changes nothing. The two blocks marked "-- =====" are copied from
-- Database/07_seed_sample.sql and backend/dev/add_submitted_reports.sql (two
-- Submitted reports, so Start Review can be shown) by
-- supabase/seed/build_demo_data.sh: change the sample data in those files and
-- rerun that script. What this file adds around them:
--
-- * Every account in Supabase must also be a Supabase Auth user (same id),
--   so the people of the sample data get one first, with the sample ids.
-- * The Admin (M. Santos) and Officer J. Reyes already on the project keep
--   the passwords they have; they are recreated with the sample ids. The
--   other officers get J. Reyes's password; T. Mendoza has not set one yet
--   (as in the sample data); sample Reporting Users cannot log in.
-- * Personnel use @itraceph.gov.ph addresses; sample Reporting Users keep the
--   reserved example.com addresses (they never receive email).
BEGIN;

CREATE TEMP TABLE keep_password ON COMMIT DROP AS
SELECT email, encrypted_password FROM auth.users
 WHERE email IN ('m.santos@itraceph.gov.ph', 'j.reyes@itraceph.gov.ph');

-- They have no reports yet; deleting the Auth user deletes the account too.
-- The officer first: the Admin is recorded as the officer's creator.
DELETE FROM auth.users WHERE email = 'j.reyes@itraceph.gov.ph';
DELETE FROM auth.users WHERE email = 'm.santos@itraceph.gov.ph';

-- Supabase Auth users for every person in the sample data. The role in the
-- app metadata tells trg_auth_user_sync to leave them to the script below
-- ("sample_data" for Reporting Users; removed at the end).
INSERT INTO auth.users (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
                        raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
                        confirmation_token, recovery_token, email_change_token_new, email_change)
SELECT '00000000-0000-0000-0000-000000000000', v.id::uuid, 'authenticated', 'authenticated', v.email,
       (SELECT k.encrypted_password FROM keep_password k WHERE k.email = v.password_from),
       now(),
       jsonb_build_object('provider', 'email', 'providers', jsonb_build_array('email'), 'role', v.app_role),
       '{}'::jsonb, now(), now(), '', '', '', ''
  FROM (VALUES
    ('00000000-0000-0000-0000-00000000ad01', 'm.santos@itraceph.gov.ph',  'admin',              'm.santos@itraceph.gov.ph'),
    ('00000000-0000-0000-0000-0000000000f1', 'j.reyes@itraceph.gov.ph',   'authorized_officer', 'j.reyes@itraceph.gov.ph'),
    ('00000000-0000-0000-0000-0000000000f2', 'l.cruz@itraceph.gov.ph',    'authorized_officer', 'j.reyes@itraceph.gov.ph'),
    ('00000000-0000-0000-0000-0000000000f3', 'r.garcia@itraceph.gov.ph',  'authorized_officer', 'j.reyes@itraceph.gov.ph'),
    ('00000000-0000-0000-0000-0000000000f4', 't.mendoza@itraceph.gov.ph', 'authorized_officer', NULL),
    ('00000000-0000-0000-0000-0000000000a1', 'paolo.santos@example.com',  'sample_data', NULL),
    ('00000000-0000-0000-0000-0000000000a2', 'mark.dizon@example.com',    'sample_data', NULL),
    ('00000000-0000-0000-0000-0000000000a3', 'ana.reyes@example.com',     'sample_data', NULL),
    ('00000000-0000-0000-0000-0000000000a4', 'liza.tan@example.com',      'sample_data', NULL),
    ('00000000-0000-0000-0000-0000000000a5', 'ana.cruz@example.com',      'sample_data', NULL),
    ('00000000-0000-0000-0000-0000000000a6', 'juan.delapaz@example.com',  'sample_data', NULL)
  ) AS v(id, email, app_role, password_from);
INSERT INTO auth.identities (provider_id, user_id, identity_data, provider, created_at, updated_at)
SELECT a.id::text, a.id, jsonb_build_object('sub', a.id::text, 'email', a.email, 'email_verified', TRUE),
       'email', now(), now()
  FROM auth.users a
 WHERE a.id IN ('00000000-0000-0000-0000-00000000ad01',
                '00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000000f2',
                '00000000-0000-0000-0000-0000000000f3', '00000000-0000-0000-0000-0000000000f4',
                '00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a2',
                '00000000-0000-0000-0000-0000000000a3', '00000000-0000-0000-0000-0000000000a4',
                '00000000-0000-0000-0000-0000000000a5', '00000000-0000-0000-0000-0000000000a6');

-- ===== The team's sample data (Database/07_seed_sample.sql) =====
-- iTracePH database - 07 Sample data for testing (FICTIONAL people and values only)
-- Emails use the reserved example.com domain; password hashes are placeholders, not real passwords.
-- The data is created through the real workflow, so the triggers also fill history, records, notifications and audit rows.


-- ---------- Accounts ----------
INSERT INTO users (user_id, role, email, password_hash, email_verified_at) VALUES
 ('00000000-0000-0000-0000-00000000ad01', 'admin', 'm.santos@itraceph.gov.ph', '$sample$hash$admin01', now());
INSERT INTO personnel_profiles (user_id, full_name) VALUES
 ('00000000-0000-0000-0000-00000000ad01', 'M. Santos');

INSERT INTO users (user_id, role, email, contact_number, city_id, password_hash, email_verified_at)
SELECT v.id::uuid, 'authorized_officer', v.email, v.mobile, c.city_id, v.pw, now()
  FROM (VALUES
   ('00000000-0000-0000-0000-0000000000f1', 'j.reyes@itraceph.gov.ph',   '09170000001', 'Quezon City', '$sample$hash$off01'),
   ('00000000-0000-0000-0000-0000000000f2', 'l.cruz@itraceph.gov.ph',    '09170000002', 'Quezon City', '$sample$hash$off02'),
   ('00000000-0000-0000-0000-0000000000f3', 'r.garcia@itraceph.gov.ph',  '09170000003', 'Makati City', '$sample$hash$off03'),
   ('00000000-0000-0000-0000-0000000000f4', 't.mendoza@itraceph.gov.ph', '09170000004', 'Pasig City',  NULL)  -- has not set a password yet
  ) AS v(id, email, mobile, city, pw)
  JOIN cities c ON c.name = v.city;
INSERT INTO personnel_profiles (user_id, full_name, created_by) VALUES
 ('00000000-0000-0000-0000-0000000000f1', 'J. Reyes',   '00000000-0000-0000-0000-00000000ad01'),
 ('00000000-0000-0000-0000-0000000000f2', 'L. Cruz',    '00000000-0000-0000-0000-00000000ad01'),
 ('00000000-0000-0000-0000-0000000000f3', 'R. Garcia',  '00000000-0000-0000-0000-00000000ad01'),
 ('00000000-0000-0000-0000-0000000000f4', 'T. Mendoza', '00000000-0000-0000-0000-00000000ad01');
-- Officer set-password email (officer_setup token, email only).
INSERT INTO verification_codes (purpose, user_id, subject_email, channel, sent_to, code_hash, expires_at, resend_available_at)
VALUES ('officer_setup', '00000000-0000-0000-0000-0000000000f4', 't.mendoza@itraceph.gov.ph', 'email', 't.mendoza@itraceph.gov.ph',
        '$sample$token$setup01', now() + INTERVAL '24 hours', now() + INTERVAL '5 minutes');

-- Reporting Users (created after OTP verification).
INSERT INTO users (user_id, role, email, contact_number, city_id, password_hash, email_verified_at)
SELECT v.id::uuid, 'reporting_user', v.email, v.mobile, c.city_id, v.pw, now()
  FROM (VALUES
   ('00000000-0000-0000-0000-0000000000a1', 'paolo.santos@example.com', '09171110001', 'Quezon City', '$sample$hash$ru01'),
   ('00000000-0000-0000-0000-0000000000a2', 'mark.dizon@example.com',   '09171110002', 'Quezon City', '$sample$hash$ru02'),
   ('00000000-0000-0000-0000-0000000000a3', 'ana.reyes@example.com',    '09171110003', 'Quezon City', '$sample$hash$ru03'),
   ('00000000-0000-0000-0000-0000000000a4', 'liza.tan@example.com',     '09171110004', 'Quezon City', '$sample$hash$ru04'),
   ('00000000-0000-0000-0000-0000000000a5', 'ana.cruz@example.com',     '09171110005', 'Makati City', '$sample$hash$ru05'),
   ('00000000-0000-0000-0000-0000000000a6', 'juan.delapaz@example.com', '09171110006', 'Manila',      '$sample$hash$ru06')
  ) AS v(id, email, mobile, city, pw)
  JOIN cities c ON c.name = v.city;
INSERT INTO reporting_user_profiles (user_id, first_name, middle_name, surname, birthdate, sex, privacy_accepted_at) VALUES
 ('00000000-0000-0000-0000-0000000000a1', 'Paolo', NULL,     'Santos',   '1994-03-02', 'Male',              now()),
 ('00000000-0000-0000-0000-0000000000a2', 'Mark',  'Lopez',  'Dizon',    '1990-07-21', 'Male',              now()),
 ('00000000-0000-0000-0000-0000000000a3', 'Ana',   NULL,     'Reyes',    '1998-11-09', 'Female',            now()),
 ('00000000-0000-0000-0000-0000000000a4', 'Liza',  NULL,     'Tan',      '1987-05-30', 'Female',            now()),
 ('00000000-0000-0000-0000-0000000000a5', 'Ana',   'Marie',  'Cruz',     '2001-01-15', 'Prefer not to say', now()),
 ('00000000-0000-0000-0000-0000000000a6', 'Juan',  NULL,     'Dela Paz', '1995-09-12', 'Male',              now());

-- A registration in progress: first OTP by email, then Resend after the 1-minute wait. Each code lasts 5 minutes.
INSERT INTO verification_codes (purpose, subject_email, channel, sent_to, code_hash, is_resend, created_at, expires_at, resend_available_at)
VALUES ('registration', 'new.user@example.com', 'email', 'new.user@example.com', '$sample$otp$1', FALSE,
        now(), now() + INTERVAL '5 minutes', now() + INTERVAL '1 minute');
INSERT INTO verification_codes (purpose, subject_email, channel, sent_to, code_hash, is_resend, created_at, expires_at, resend_available_at)
VALUES ('registration', 'new.user@example.com', 'email', 'new.user@example.com', '$sample$otp$2', TRUE,
        now() + INTERVAL '1 minute', now() + INTERVAL '6 minutes', now() + INTERVAL '2 minutes');

INSERT INTO user_sessions (user_id, token_hash, expires_at)
VALUES ('00000000-0000-0000-0000-0000000000f1', '$sample$session$1', now() + INTERVAL '15 minutes');

-- ---------- Reports ----------
-- Titles are not typed: the database generates them from the description (trg_reports_title).
-- Helper: category and city IDs by name
CREATE TEMP TABLE ids AS
SELECT (SELECT category_id FROM incident_categories WHERE name = 'Loan scam')               AS loan,
       (SELECT category_id FROM incident_categories WHERE name = 'Investment scam')         AS invest,
       (SELECT category_id FROM incident_categories WHERE name = 'Online shopping scam')    AS shop,
       (SELECT category_id FROM incident_categories WHERE name = 'Phishing / smishing')     AS phish,
       (SELECT category_id FROM incident_categories WHERE name = 'E-wallet / payment scam') AS ewallet,
       (SELECT city_id FROM cities WHERE name = 'Quezon City') AS qc,
       (SELECT city_id FROM cities WHERE name = 'Makati City') AS makati;

-- R2: Ana Reyes, Quezon City, Loan scam -> full path to Verified.
INSERT INTO reports (report_id, reporter_id, category_id, incident_at, description, city_id,
                     incident_platform, platform_other_text, suspect_name, suspect_contact_number, ewallet_provider)
SELECT '00000000-0000-0000-0000-0000000000b2', '00000000-0000-0000-0000-0000000000a3', loan,
       TIMESTAMPTZ '2026-11-10 10:00+08', 'Instant loan was approved in the app, then a fee was required before release.',
       qc, 'Other', 'Loan app', 'Jun FastLoan PH', '09175550198', 'GCash' FROM ids;
INSERT INTO evidence_files (report_id, file_name, file_type, file_size_bytes, storage_key, uploaded_by) VALUES
 ('00000000-0000-0000-0000-0000000000b2', 'screenshot-1.png',    'PNG', 1258291, 'evidence/b2/screenshot-1.png',    '00000000-0000-0000-0000-0000000000a3'),
 ('00000000-0000-0000-0000-0000000000b2', 'payment-receipt.pdf', 'PDF',  348160, 'evidence/b2/payment-receipt.pdf', '00000000-0000-0000-0000-0000000000a3');
UPDATE reports SET status = 'submitted' WHERE report_id = '00000000-0000-0000-0000-0000000000b2';
SELECT set_config('app.user_id', '00000000-0000-0000-0000-0000000000f1', FALSE);
UPDATE reports SET status = 'under_review' WHERE report_id = '00000000-0000-0000-0000-0000000000b2';
INSERT INTO first_screenings (report_id, officer_id, chk_information_reviewed, chk_evidence_examined,
                              chk_details_complete, chk_incident_legitimate, chk_report_relevant)
VALUES ('00000000-0000-0000-0000-0000000000b2', '00000000-0000-0000-0000-0000000000f1', TRUE, TRUE, TRUE, TRUE, TRUE);
INSERT INTO second_screenings (screening_id, admin_id, decision)
SELECT screening_id, '00000000-0000-0000-0000-00000000ad01', 'approved'
  FROM first_screenings WHERE report_id = '00000000-0000-0000-0000-0000000000b2';

-- R7: Ana Cruz, Makati City, same contact number -> Verified in Makati (other-city suggestion for Quezon City).
INSERT INTO reports (report_id, reporter_id, category_id, incident_at, description, city_id,
                     incident_platform, platform_other_text, suspect_name, suspect_contact_number, ewallet_provider,
                     suspect_link, amount_lost)
SELECT '00000000-0000-0000-0000-0000000000b7', '00000000-0000-0000-0000-0000000000a5', loan,
       TIMESTAMPTZ '2026-11-03 14:40+08', 'Loan approved, then a 1,500 peso processing fee was required before release.',
       makati, 'Other', 'Loan app', 'Jun FastLoan PH', '09175550198', 'GCash', 'https://example.com/fastloanph', 1500.00 FROM ids;
UPDATE reports SET status = 'submitted' WHERE report_id = '00000000-0000-0000-0000-0000000000b7';
SELECT set_config('app.user_id', '00000000-0000-0000-0000-0000000000f3', FALSE);
UPDATE reports SET status = 'under_review' WHERE report_id = '00000000-0000-0000-0000-0000000000b7';
INSERT INTO first_screenings (report_id, officer_id, chk_information_reviewed, chk_evidence_examined,
                              chk_details_complete, chk_incident_legitimate, chk_report_relevant)
VALUES ('00000000-0000-0000-0000-0000000000b7', '00000000-0000-0000-0000-0000000000f3', TRUE, TRUE, TRUE, TRUE, TRUE);
INSERT INTO second_screenings (screening_id, admin_id, decision)
SELECT screening_id, '00000000-0000-0000-0000-00000000ad01', 'approved'
  FROM first_screenings WHERE report_id = '00000000-0000-0000-0000-0000000000b7';

-- R1: Mark Dizon, Quezon City, same contact number -> Under Review, linked with R2 in a new case.
INSERT INTO reports (report_id, reporter_id, category_id, incident_at, description, city_id,
                     incident_platform, platform_other_text, suspect_contact_number, amount_lost, status)
SELECT '00000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000a2', loan,
       TIMESTAMPTZ '2026-11-12 09:30+08', 'Offered an instant loan, then asked for a 1,500 peso fee before release.',
       qc, 'Other', 'Loan app', '09175550198', 1500.00, 'submitted' FROM ids;
SELECT set_config('app.user_id', '00000000-0000-0000-0000-0000000000f1', FALSE);
UPDATE reports SET status = 'under_review' WHERE report_id = '00000000-0000-0000-0000-0000000000b1';
INSERT INTO cases (case_id, title, created_by)
VALUES ('00000000-0000-0000-0000-0000000000c1', 'Fake loan app campaign', '00000000-0000-0000-0000-0000000000f1');
INSERT INTO case_assignees (case_id, officer_id) VALUES
 ('00000000-0000-0000-0000-0000000000c1', '00000000-0000-0000-0000-0000000000f1'),
 ('00000000-0000-0000-0000-0000000000c1', '00000000-0000-0000-0000-0000000000f2');
INSERT INTO case_reports (case_id, report_id, is_original, added_by) VALUES
 ('00000000-0000-0000-0000-0000000000c1', '00000000-0000-0000-0000-0000000000b2', TRUE,  '00000000-0000-0000-0000-0000000000f1'),
 ('00000000-0000-0000-0000-0000000000c1', '00000000-0000-0000-0000-0000000000b1', FALSE, '00000000-0000-0000-0000-0000000000f1');
-- J. Reyes dismisses the Makati suggestion, then uses Undo.
INSERT INTO suggestion_dismissals (source_report_id, suggested_report_id, reason, dismissed_by)
VALUES ('00000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b7',
        'Same number belongs to a legitimate courier used by both users.', '00000000-0000-0000-0000-0000000000f1');
DELETE FROM suggestion_dismissals
 WHERE source_report_id = '00000000-0000-0000-0000-0000000000b1' AND suggested_report_id = '00000000-0000-0000-0000-0000000000b7';

-- R3: Paolo Santos, Quezon City, Investment scam -> Verified -> Resolved with an outcome message.
INSERT INTO reports (report_id, reporter_id, category_id, incident_at, description, city_id, status, priority)
SELECT '00000000-0000-0000-0000-0000000000b3', '00000000-0000-0000-0000-0000000000a1', invest,
       TIMESTAMPTZ '2026-11-18 14:40+08', 'Invited into a crypto group promising 30% weekly returns; withdrawals were blocked.',
       qc, 'submitted', 'High' FROM ids;
SELECT set_config('app.user_id', '00000000-0000-0000-0000-0000000000f1', FALSE);
UPDATE reports SET status = 'under_review' WHERE report_id = '00000000-0000-0000-0000-0000000000b3';
INSERT INTO first_screenings (report_id, officer_id, chk_information_reviewed, chk_evidence_examined,
                              chk_details_complete, chk_incident_legitimate, chk_report_relevant)
VALUES ('00000000-0000-0000-0000-0000000000b3', '00000000-0000-0000-0000-0000000000f1', TRUE, TRUE, TRUE, TRUE, TRUE);
-- First the Admin returns it, the officer screens again, then the Admin approves.
INSERT INTO second_screenings (screening_id, admin_id, decision, return_reason, return_note)
SELECT screening_id, '00000000-0000-0000-0000-00000000ad01', 'returned', 'Evidence doesn''t support the claim',
       'Please confirm the withdrawal screenshots with the reporter.'
  FROM first_screenings WHERE report_id = '00000000-0000-0000-0000-0000000000b3';
INSERT INTO first_screenings (report_id, officer_id, chk_information_reviewed, chk_evidence_examined,
                              chk_details_complete, chk_incident_legitimate, chk_report_relevant)
VALUES ('00000000-0000-0000-0000-0000000000b3', '00000000-0000-0000-0000-0000000000f1', TRUE, TRUE, TRUE, TRUE, TRUE);
INSERT INTO second_screenings (screening_id, admin_id, decision)
SELECT f.screening_id, '00000000-0000-0000-0000-00000000ad01', 'approved'
  FROM first_screenings f
 WHERE f.report_id = '00000000-0000-0000-0000-0000000000b3'
   AND NOT EXISTS (SELECT 1 FROM second_screenings s WHERE s.screening_id = f.screening_id);
INSERT INTO report_resolutions (report_id, outcome_message, resolved_by)
VALUES ('00000000-0000-0000-0000-0000000000b3',
        'The group''s accounts were reported to the e-wallet provider and the case was endorsed for further action.',
        '00000000-0000-0000-0000-0000000000f1');

-- R4: Liza Tan, Quezon City -> Rejected as a duplicate report.
INSERT INTO reports (report_id, reporter_id, category_id, incident_at, description, city_id, status)
SELECT '00000000-0000-0000-0000-0000000000b4', '00000000-0000-0000-0000-0000000000a4', shop,
       TIMESTAMPTZ '2026-11-15 08:00+08', 'Same seller and the same order as my earlier report about an unreceived laptop.',
       qc, 'submitted' FROM ids;
SELECT set_config('app.user_id', '00000000-0000-0000-0000-0000000000f1', FALSE);
UPDATE reports SET status = 'under_review' WHERE report_id = '00000000-0000-0000-0000-0000000000b4';
INSERT INTO report_rejections (report_id, reason_id, explanation, rejected_by)
SELECT '00000000-0000-0000-0000-0000000000b4', reason_id,
       'It describes the same incident as an earlier report, which is still being handled.',
       '00000000-0000-0000-0000-0000000000f1'
  FROM rejection_reasons WHERE name = 'Duplicate report';

-- R5: Paolo Santos, Quezon City, Phishing -> Needs More Information -> answered through Add More Evidence.
INSERT INTO reports (report_id, reporter_id, category_id, incident_at, description, city_id, incident_platform, status)
SELECT '00000000-0000-0000-0000-0000000000b5', '00000000-0000-0000-0000-0000000000a1', phish,
       TIMESTAMPTZ '2026-11-12 07:30+08', 'An SMS said my e-wallet was locked and linked to a fake log-in page.',
       qc, 'SMS', 'submitted' FROM ids;
SELECT set_config('app.user_id', '00000000-0000-0000-0000-0000000000f2', FALSE);
UPDATE reports SET status = 'under_review' WHERE report_id = '00000000-0000-0000-0000-0000000000b5';
INSERT INTO information_requests (request_id, report_id, requested_by, reason, info_needed, guidance_message)
VALUES ('00000000-0000-0000-0000-0000000000e1', '00000000-0000-0000-0000-0000000000b5', '00000000-0000-0000-0000-0000000000f2',
        'Missing payment proof', 'Payment receipt and the sender''s number.', 'A screenshot of the e-wallet history is enough.');
SELECT set_config('app.user_id', '00000000-0000-0000-0000-0000000000a1', FALSE);
INSERT INTO evidence_files (report_id, request_id, file_name, file_type, file_size_bytes, storage_key, uploaded_by) VALUES
 ('00000000-0000-0000-0000-0000000000b5', '00000000-0000-0000-0000-0000000000e1', 'gcash-receipt.jpg',  'JPG', 1258291, 'evidence/b5/gcash-receipt.jpg',  '00000000-0000-0000-0000-0000000000a1'),
 ('00000000-0000-0000-0000-0000000000b5', '00000000-0000-0000-0000-0000000000e1', 'sender-number.png',  'PNG',  655360, 'evidence/b5/sender-number.png',  '00000000-0000-0000-0000-0000000000a1');
UPDATE information_requests SET responded_at = now(), response_text = 'Payment was sent on Nov 11 at 8:40 PM.'
 WHERE request_id = '00000000-0000-0000-0000-0000000000e1';

-- R6: a draft (no reference number, not counted).
INSERT INTO reports (report_id, reporter_id, category_id, description, city_id)
SELECT '00000000-0000-0000-0000-0000000000b6', '00000000-0000-0000-0000-0000000000a1', ewallet, 'Unfinished draft about a wrong-send trick', qc FROM ids;

-- R8: Liza Tan submits and withdraws while still Submitted.
INSERT INTO reports (report_id, reporter_id, category_id, incident_at, description, city_id, status)
SELECT '00000000-0000-0000-0000-0000000000b8', '00000000-0000-0000-0000-0000000000a4', ewallet,
       TIMESTAMPTZ '2026-11-20 19:00+08', 'Someone asked me to return money that was never actually sent to me.',
       qc, 'submitted' FROM ids;
UPDATE reports SET status = 'withdrawn' WHERE report_id = '00000000-0000-0000-0000-0000000000b8';

-- ---------- Access control and audit ----------
SELECT set_config('app.user_id', '00000000-0000-0000-0000-00000000ad01', FALSE);
INSERT INTO evidence_access (report_id, officer_id, can_open, updated_by)
VALUES ('00000000-0000-0000-0000-0000000000b2', '00000000-0000-0000-0000-0000000000f2', TRUE, '00000000-0000-0000-0000-00000000ad01');
INSERT INTO audit_logs (actor_id, action, report_id, evidence_id, details)
SELECT '00000000-0000-0000-0000-0000000000f1', 'evidence_opened', report_id, evidence_id, 'Opened from Quezon City'
  FROM evidence_files WHERE storage_key = 'evidence/b2/screenshot-1.png';
INSERT INTO audit_logs (actor_id, action, report_id, details)
VALUES ('00000000-0000-0000-0000-0000000000a2', 'access_blocked', '00000000-0000-0000-0000-0000000000b5',
        'Blocked: Reporting User is not the owner');

-- ---------- Account management ----------
INSERT INTO account_status_changes (user_id, new_status, reason, details, changed_by)
VALUES ('00000000-0000-0000-0000-0000000000a6', 'suspended', 'Confirmed dummy account', 'Matched an earlier banned account.',
        '00000000-0000-0000-0000-00000000ad01');

-- ---------- Public content ----------
INSERT INTO scam_alerts (category_id, title, summary, status, reference_report_id, report_count)
SELECT loan, 'Fake lending app fee', 'Apps approve a loan, then ask for a processing fee before release.', 'verified',
       '00000000-0000-0000-0000-0000000000b2', 3 FROM ids;
INSERT INTO scam_alerts (category_id, title, summary, status, reference_report_id, report_count)
SELECT invest, 'Crypto group promising weekly returns', 'Groups promise fixed weekly returns and block withdrawals.', 'resolved',
       '00000000-0000-0000-0000-0000000000b3', 1 FROM ids;

SELECT set_config('app.user_id', '', FALSE);

-- ===== Two Submitted reports for Start Review (backend/dev/add_submitted_reports.sql) =====

-- Report A: Mark Dizon, online shopping scam
SELECT set_config('app.user_id', '00000000-0000-0000-0000-0000000000a2', FALSE);
INSERT INTO reports (report_id, reporter_id, category_id, incident_at, description, city_id,
                     incident_platform, suspect_name, suspect_contact_number, ewallet_provider, amount_lost)
SELECT '00000000-0000-0000-0000-0000000000b9', '00000000-0000-0000-0000-0000000000a2',
       (SELECT category_id FROM incident_categories WHERE name = 'Online shopping scam'),
       TIMESTAMPTZ '2026-12-04 20:15+08',
       'Paid for a pre-loved camera on Facebook Marketplace. The seller blocked me right after payment.',
       (SELECT city_id FROM cities WHERE name = 'Quezon City'),
       'Facebook Marketplace', 'Sample Seller', '09170000000', 'GCash', 4800.00;
INSERT INTO evidence_files (report_id, file_name, file_type, file_size_bytes, storage_key, uploaded_by) VALUES
 ('00000000-0000-0000-0000-0000000000b9', 'chat-screenshot.png',  'PNG', 904321, 'evidence/b9/chat-screenshot.png',  '00000000-0000-0000-0000-0000000000a2'),
 ('00000000-0000-0000-0000-0000000000b9', 'payment-receipt.jpg',  'JPG', 412880, 'evidence/b9/payment-receipt.jpg',  '00000000-0000-0000-0000-0000000000a2');
UPDATE reports SET status = 'submitted' WHERE report_id = '00000000-0000-0000-0000-0000000000b9';

-- Report B: Liza Tan, phishing / smishing
SELECT set_config('app.user_id', '00000000-0000-0000-0000-0000000000a4', FALSE);
INSERT INTO reports (report_id, reporter_id, category_id, incident_at, description, city_id,
                     incident_platform, suspect_contact_number)
SELECT '00000000-0000-0000-0000-0000000000ba', '00000000-0000-0000-0000-0000000000a4',
       (SELECT category_id FROM incident_categories WHERE name = 'Phishing / smishing'),
       TIMESTAMPTZ '2026-12-05 09:30+08',
       'An SMS said my bank account was locked and asked me to log in through a link.',
       (SELECT city_id FROM cities WHERE name = 'Quezon City'),
       'SMS', '09171234567';
INSERT INTO evidence_files (report_id, file_name, file_type, file_size_bytes, storage_key, uploaded_by) VALUES
 ('00000000-0000-0000-0000-0000000000ba', 'sms-screenshot.png', 'PNG', 512004, 'evidence/ba/sms-screenshot.png', '00000000-0000-0000-0000-0000000000a4');
UPDATE reports SET status = 'submitted' WHERE report_id = '00000000-0000-0000-0000-0000000000ba';

-- ===== end of add_submitted_reports.sql =====

-- ===== After the team's sample data =====

-- The account keeps a copy of Supabase Auth's password hash (password history).
UPDATE users u
   SET password_hash = a.encrypted_password
  FROM auth.users a
 WHERE a.id = u.user_id AND a.encrypted_password IS NOT NULL
   AND u.password_hash IS DISTINCT FROM a.encrypted_password;

-- Sample Reporting Users become ordinary accounts (no role in app metadata).
UPDATE auth.users SET raw_app_meta_data = raw_app_meta_data - 'role'
 WHERE raw_app_meta_data ->> 'role' = 'sample_data';

COMMIT;
