-- Slot 2 and Slot 3 on Supabase: a Reporting User's reports, evidence
-- descriptions, information requests, timeline and notifications.
-- Runs after 10_ to 30_: uses Ana Cruz (Reporting User), the suspended
-- account from 10_ and Officer One (Quezon City) from 20_. Adds one more
-- Reporting User, Ben Santos. Sample data only.
\set QUIET on
\set ON_ERROR_STOP on

CREATE TEMP TABLE results (n SERIAL, name TEXT, ok BOOLEAN, detail TEXT);
GRANT ALL ON results, results_n_seq TO PUBLIC;
CREATE FUNCTION pg_temp.ok(p_name TEXT, p_ok BOOLEAN, p_detail TEXT DEFAULT NULL) RETURNS VOID
LANGUAGE sql AS $$ INSERT INTO results (name, ok, detail) VALUES (p_name, COALESCE(p_ok, FALSE), p_detail) $$;

-- Runs p_sql as p_role (JWT subject p_sub); returns 'ok' or the error code.
CREATE FUNCTION pg_temp.try_as(p_role TEXT, p_sub TEXT, p_sql TEXT) RETURNS TEXT
LANGUAGE plpgsql AS $$
DECLARE v TEXT;
BEGIN
    PERFORM set_config('request.jwt.claims',
        CASE WHEN p_sub IS NULL THEN '' ELSE json_build_object('sub', p_sub)::text END, TRUE);
    EXECUTE format('SET LOCAL ROLE %I', p_role);
    BEGIN
        EXECUTE p_sql;
        v := 'ok';
    EXCEPTION WHEN OTHERS THEN
        v := SQLSTATE;
    END;
    RESET ROLE;
    PERFORM set_config('request.jwt.claims', '', TRUE);
    RETURN v;
END $$;

-- Runs the query p_sql as p_role (JWT subject p_sub); returns its first
-- value as text, or 'error:<code>:<message>'.
CREATE FUNCTION pg_temp.val_as(p_role TEXT, p_sub TEXT, p_sql TEXT) RETURNS TEXT
LANGUAGE plpgsql AS $$
DECLARE v TEXT;
BEGIN
    PERFORM set_config('request.jwt.claims',
        CASE WHEN p_sub IS NULL THEN '' ELSE json_build_object('sub', p_sub)::text END, TRUE);
    EXECUTE format('SET LOCAL ROLE %I', p_role);
    BEGIN
        EXECUTE p_sql INTO v;
    EXCEPTION WHEN OTHERS THEN
        v := 'error:' || SQLSTATE || ':' || SQLERRM;
    END;
    RESET ROLE;
    PERFORM set_config('request.jwt.claims', '', TRUE);
    RETURN v;
END $$;

-- Counts rows of p_sql as p_role (JWT subject p_sub).
CREATE FUNCTION pg_temp.count_as(p_role TEXT, p_sub TEXT, p_sql TEXT) RETURNS BIGINT
LANGUAGE plpgsql AS $$
DECLARE v BIGINT;
BEGIN
    PERFORM set_config('request.jwt.claims',
        CASE WHEN p_sub IS NULL THEN '' ELSE json_build_object('sub', p_sub)::text END, TRUE);
    EXECUTE format('SET LOCAL ROLE %I', p_role);
    EXECUTE 'SELECT count(*) FROM (' || p_sql || ') q' INTO v;
    RESET ROLE;
    PERFORM set_config('request.jwt.claims', '', TRUE);
    RETURN v;
END $$;

-- An officer's action, as the backend does it (server connection, actor set).
CREATE FUNCTION pg_temp.as_officer(p_officer UUID, p_sql TEXT) RETURNS VOID
LANGUAGE plpgsql AS $$
BEGIN
    PERFORM set_config('app.user_id', p_officer::text, TRUE);
    EXECUTE p_sql;
    PERFORM set_config('app.user_id', '', TRUE);
END $$;

-- Second Reporting User.
INSERT INTO auth.users (id, email, encrypted_password, raw_user_meta_data)
VALUES ('00000000-0000-0000-0000-000000000104', 'ben.santos@example.com',
        extensions.crypt('Sample#2026', extensions.gen_salt('bf')),
        '{"first_name":"Ben","surname":"Santos","birthdate":"1995-08-21","sex":"Male",
          "contact_number":"09170000004","city":"Quezon City","privacy_accepted":true}');
UPDATE auth.users SET email_confirmed_at = now() WHERE email = 'ben.santos@example.com';

SELECT user_id AS ana FROM users WHERE email = 'ana.cruz@example.com' \gset
SELECT user_id AS ben FROM users WHERE email = 'ben.santos@example.com' \gset
SELECT user_id AS officer FROM users WHERE email = 'officer.one@example.com' \gset
SELECT user_id AS suspended FROM users WHERE account_status = 'suspended' LIMIT 1 \gset
SELECT city_id AS qc FROM cities WHERE name = 'Quezon City' \gset
SELECT category_id AS shop FROM incident_categories WHERE name = 'Online shopping scam' \gset
SELECT category_id AS other FROM incident_categories WHERE requires_specification LIMIT 1 \gset
SELECT reason_id AS no_evidence FROM rejection_reasons WHERE name = 'No supporting evidence' \gset
\set desc1 'Seller on Facebook Marketplace took my GCash payment for a phone and blocked me after.'

-- ---------------------------------------------------------------------
-- Guests and suspended accounts
-- ---------------------------------------------------------------------
SELECT pg_temp.ok('a guest cannot save a report or read any',
    pg_temp.try_as('anon', NULL, $q$SELECT report_save(NULL, '{}')$q$) = '42501'
    AND pg_temp.count_as('anon', NULL, 'SELECT 1 FROM reports') = 0
    AND pg_temp.count_as('anon', NULL, 'SELECT 1 FROM notifications') = 0);
SELECT pg_temp.ok('a suspended account cannot save a report',
    pg_temp.val_as('authenticated', :'suspended', $q$SELECT report_save(NULL, '{}')$q$) LIKE 'error:42501:%');

-- ---------------------------------------------------------------------
-- Report form: draft, evidence descriptions, submit
-- ---------------------------------------------------------------------
SELECT pg_temp.val_as('authenticated', :'ana', format($q$
    SELECT report_save(NULL, %L::jsonb, '[{"file_name":"chat.png","file_type":"PNG","file_size_bytes":120000},
                                         {"file_name":"receipt.jpeg","file_type":"jpeg","file_size_bytes":250000}]')$q$,
    json_build_object('category_id', :shop, 'description', 'Seller took my payment',
                      'category_other_text', 'ignored', 'incident_platform', 'GCash',
                      'platform_other_text', 'ignored', 'suspect_link', '  ')))::jsonb AS d1 \gset
SELECT (:'d1'::jsonb ->> 'report_id') AS r1 \gset
SELECT pg_temp.ok('Save as Draft creates a draft with no reference number, a title and its files',
    :'d1'::jsonb ->> 'status' = 'draft' AND :'d1'::jsonb ->> 'reference_no' IS NULL
    AND :'d1'::jsonb ->> 'title' = 'Seller took my payment'
    AND (:'d1'::jsonb ->> 'evidence_count')::int = 2, :'d1');
SELECT pg_temp.ok('JPEG is stored as JPG; texts that do not apply and blanks are not kept',
    (SELECT file_type FROM evidence_files WHERE report_id = :'r1' AND file_name = 'receipt.jpeg') = 'JPG'
    AND (SELECT category_other_text IS NULL AND platform_other_text IS NULL AND suspect_link IS NULL
           FROM reports WHERE report_id = :'r1'));
SELECT pg_temp.ok('the draft is in My Reports for its owner only, in the Drafts group',
    pg_temp.count_as('authenticated', :'ana', 'SELECT 1 FROM v_my_reports WHERE list_group = 0') = 1
    AND pg_temp.count_as('authenticated', :'ben', 'SELECT 1 FROM v_my_reports') = 0
    AND pg_temp.count_as('authenticated', :'ben', 'SELECT 1 FROM evidence_files') = 0);
SELECT pg_temp.ok('another user cannot edit, submit or delete the draft (not found)',
    pg_temp.val_as('authenticated', :'ben', format($q$SELECT report_save(%L, '{}')$q$, :'r1')) LIKE 'error:P0002:%'
    AND pg_temp.val_as('authenticated', :'ben', format($q$SELECT report_delete_draft(%L)$q$, :'r1')) LIKE 'error:P0002:%');
SELECT pg_temp.val_as('authenticated', :'ana', format($q$
    SELECT report_save(%L, '{"description":"changed text"}',
                       '[{"file_name":"x.pdf","file_type":"PDF","file_size_bytes":10},
                         {"file_name":"x.pdf","file_type":"PDF","file_size_bytes":10}]')$q$, :'r1')) AS dup \gset
SELECT pg_temp.ok('a file already attached is not added again, and nothing is saved',
    :'dup' LIKE 'error:23505:This file is already attached: x.pdf%'
    AND (SELECT description FROM reports WHERE report_id = :'r1') = 'Seller took my payment'
    AND (SELECT count(*) FROM evidence_files WHERE report_id = :'r1') = 2);
SELECT pg_temp.ok('only PNG, JPG/JPEG or PDF up to 10 MB',
    pg_temp.val_as('authenticated', :'ana', format($q$
        SELECT report_save(%L, NULL, '[{"file_name":"a.gif","file_type":"GIF","file_size_bytes":10}]')$q$, :'r1'))
        LIKE 'error:23514:a.gif: only PNG%'
    AND pg_temp.val_as('authenticated', :'ana', format($q$
        SELECT report_save(%L, NULL, '[{"file_name":"big.pdf","file_type":"PDF","file_size_bytes":10485761}]')$q$, :'r1'))
        LIKE 'error:23514:big.pdf: files can be at most 10 MB%');
SELECT pg_temp.val_as('authenticated', :'ana', format($q$SELECT report_save(%L, %L::jsonb, NULL, TRUE)$q$, :'r1',
    json_build_object('category_id', :shop, 'description', 'Seller took my payment'))) AS miss \gset
SELECT pg_temp.val_as('authenticated', :'ana', format($q$SELECT report_save(%L, %L::jsonb, NULL, TRUE)$q$, :'r1',
    json_build_object('category_id', :shop, 'incident_at', '2026-12-01T10:00:00+08:00', 'city_id', :qc,
                      'description', 'Too short'))) AS short \gset
SELECT pg_temp.ok('Submit needs the required fields and a 20 to 1,000 character description; the draft stays a draft',
    :'miss' LIKE 'error:23514:Fill in the required fields: date and time, city%'
    AND :'short' LIKE 'error:23514:The description must be 20 to 1,000 characters%'
    AND (SELECT status = 'draft' AND description = 'Seller took my payment' FROM reports WHERE report_id = :'r1'));

SELECT evidence_id AS keep_file FROM evidence_files WHERE report_id = :'r1' AND file_name = 'chat.png' \gset
SELECT pg_temp.val_as('authenticated', :'ana', format($q$SELECT report_save(%L, %L::jsonb, %L::jsonb, TRUE)$q$, :'r1',
    json_build_object('category_id', :shop, 'incident_at', '2026-12-01T10:00:00+08:00', 'city_id', :qc,
                      'description', :'desc1', 'incident_platform', 'Facebook Marketplace',
                      'suspect_contact_number', '09181234567', 'ewallet_provider', 'GCash', 'amount_lost', 2500),
    json_build_array(json_build_object('evidence_id', :'keep_file'),
                     json_build_object('file_name', 'seller-profile.png', 'file_type', 'PNG', 'file_size_bytes', 90000))
    ))::jsonb AS s1 \gset
SELECT pg_temp.ok('Submit gives a reference number and the generated title, and keeps the chosen files',
    :'s1'::jsonb ->> 'status' = 'submitted'
    AND :'s1'::jsonb ->> 'reference_no' ~ '^ITP-[0-9]{4}-[0-9]{4}$'
    AND :'s1'::jsonb ->> 'title' = fn_report_title(:'desc1')
    AND (SELECT array_agg(file_name ORDER BY file_name) FROM evidence_files WHERE report_id = :'r1')
        = ARRAY['chat.png', 'seller-profile.png']::varchar[], :'s1');
SELECT pg_temp.ok('a submitted report cannot be edited or deleted',
    pg_temp.val_as('authenticated', :'ana', format($q$SELECT report_save(%L, '{}')$q$, :'r1'))
        LIKE 'error:23514:This report was already submitted%'
    AND pg_temp.val_as('authenticated', :'ana', format($q$SELECT report_delete_draft(%L)$q$, :'r1'))
        LIKE 'error:23514:Only a draft can be deleted%');
SELECT pg_temp.ok('tables cannot be changed directly, only through the functions',
    pg_temp.try_as('authenticated', :'ana', format($q$UPDATE reports SET priority = 'Urgent' WHERE report_id = %L$q$, :'r1')) = '42501'
    AND pg_temp.try_as('authenticated', :'ana', format($q$INSERT INTO evidence_files (report_id, file_name, file_type,
        file_size_bytes, storage_key, uploaded_by) VALUES (%L, 'y.png', 'PNG', 5, 'k/y', %L)$q$, :'r1', :'ana')) = '42501'
    AND pg_temp.try_as('authenticated', :'ana', 'DELETE FROM notifications') = '42501'
    AND pg_temp.try_as('authenticated', :'ana', 'DELETE FROM v_status_timeline') = '42501');
SELECT pg_temp.ok('the timeline shows Submitted; Ana and the city''s officer are notified',
    pg_temp.count_as('authenticated', :'ana', format($q$SELECT 1 FROM v_status_timeline
        WHERE report_id = %L AND event_type = 'submitted'$q$, :'r1')) = 1
    AND pg_temp.count_as('authenticated', :'ana', format($q$SELECT 1 FROM notifications
        WHERE report_id = %L AND type = 'report_submitted'$q$, :'r1')) = 1
    AND EXISTS (SELECT 1 FROM notifications WHERE recipient_id = :'officer' AND report_id = :'r1' AND type = 'new_report'));
SELECT pg_temp.ok('Ana reads only her own notifications',
    pg_temp.count_as('authenticated', :'ana', 'SELECT 1 FROM notifications')
      = (SELECT count(*) FROM notifications WHERE recipient_id = :'ana')
    AND pg_temp.count_as('authenticated', :'ben', 'SELECT 1 FROM notifications') = 0);
SELECT pg_temp.ok('the officer who acted is never readable',
    pg_temp.try_as('authenticated', :'ana', 'SELECT actor_id FROM report_events') = '42501'
    AND pg_temp.try_as('authenticated', :'ana', 'SELECT requested_by FROM information_requests') = '42501'
    AND pg_temp.try_as('authenticated', :'ana', 'SELECT rejected_by FROM report_rejections') = '42501'
    AND pg_temp.try_as('authenticated', :'ana', 'SELECT resolved_by FROM report_resolutions') = '42501');

-- ---------------------------------------------------------------------
-- Under Review, Needs More Information, Add More Evidence
-- ---------------------------------------------------------------------
SELECT pg_temp.as_officer(:'officer', format($q$UPDATE reports SET status = 'under_review' WHERE report_id = %L$q$, :'r1'));
SELECT pg_temp.val_as('authenticated', :'ana', format($q$SELECT report_withdraw(%L)$q$, :'r1')) AS w1 \gset
SELECT pg_temp.ok('once Under Review the report cannot be withdrawn',
    :'w1' LIKE 'error:23514:Only a Submitted report can be withdrawn or deleted%'
    AND (SELECT status FROM reports WHERE report_id = :'r1') = 'under_review');
SELECT pg_temp.as_officer(:'officer', format($q$INSERT INTO information_requests (report_id, requested_by, reason, info_needed)
    VALUES (%L, %L, 'Missing proof of payment', 'Please send the GCash receipt showing the reference number.')$q$, :'r1', :'officer'));
SELECT pg_temp.ok('Needs More Information: Ana sees the request and deadline, listed first as Action needed',
    pg_temp.count_as('authenticated', :'ana', format($q$SELECT 1 FROM information_requests
        WHERE report_id = %L AND reason = 'Missing proof of payment' AND due_at > now()$q$, :'r1')) = 1
    AND pg_temp.count_as('authenticated', :'ana', format($q$SELECT 1 FROM v_my_reports
        WHERE report_id = %L AND list_group = 1 AND response_deadline IS NOT NULL$q$, :'r1')) = 1);
SELECT pg_temp.ok('another user cannot add evidence to Ana''s report',
    pg_temp.val_as('authenticated', :'ben', format($q$SELECT report_add_more_evidence(%L, 'hi')$q$, :'r1'))
        LIKE 'error:P0002:%');
SELECT pg_temp.val_as('authenticated', :'ana', format($q$SELECT report_add_more_evidence(%L, '  ', '[]')$q$, :'r1')) AS empty \gset
SELECT pg_temp.val_as('authenticated', :'ana', format($q$SELECT report_add_more_evidence(%L, 'Here',
    '[{"file_name":"new.png","file_type":"PNG","file_size_bytes":7},
      {"file_name":"chat.png","file_type":"PNG","file_size_bytes":120000}]')$q$, :'r1')) AS again \gset
SELECT pg_temp.ok('Add More Evidence needs a file or a response; a file already attached is refused; nothing is saved',
    :'empty' LIKE 'error:23514:Add at least one file or write a response%'
    AND :'again' LIKE 'error:23505:%'
    AND NOT EXISTS (SELECT 1 FROM evidence_files WHERE report_id = :'r1' AND file_name = 'new.png')
    AND (SELECT responded_at IS NULL FROM information_requests WHERE report_id = :'r1')
    AND (SELECT status FROM reports WHERE report_id = :'r1') = 'needs_more_information');
SELECT pg_temp.val_as('authenticated', :'ana', format($q$SELECT report_add_more_evidence(%L,
    'Attached the receipt from GCash.', '[{"file_name":"gcash-receipt.jpg","file_type":"JPG","file_size_bytes":310000}]')$q$,
    :'r1'))::jsonb AS m1 \gset
SELECT pg_temp.ok('Add More Evidence sends the file and response and returns the report to Under Review',
    :'m1'::jsonb ->> 'status' = 'under_review' AND (:'m1'::jsonb ->> 'files_added')::int = 1
    AND :'m1'::jsonb ->> 'reference_no' = :'s1'::jsonb ->> 'reference_no'
    AND (SELECT request_id IS NOT NULL FROM evidence_files WHERE report_id = :'r1' AND file_name = 'gcash-receipt.jpg')
    AND (SELECT response_text FROM information_requests WHERE report_id = :'r1') = 'Attached the receipt from GCash.', :'m1');
SELECT pg_temp.ok('the timeline and both notifications follow',
    pg_temp.count_as('authenticated', :'ana', format($q$SELECT 1 FROM v_status_timeline
        WHERE report_id = %L AND event_type = 'info_provided'$q$, :'r1')) = 1
    AND EXISTS (SELECT 1 FROM notifications WHERE recipient_id = :'officer' AND report_id = :'r1' AND type = 'reporter_replied')
    AND EXISTS (SELECT 1 FROM notifications WHERE recipient_id = :'ana' AND report_id = :'r1' AND type = 'info_received_by_officer'));
SELECT pg_temp.ok('sending again: "This report no longer needs additional information."',
    pg_temp.val_as('authenticated', :'ana', format($q$SELECT report_add_more_evidence(%L, 'again')$q$, :'r1'))
        = 'error:23514:This report no longer needs additional information.');

-- A request whose deadline has passed (the clock is moved back for the test).
SELECT pg_temp.val_as('authenticated', :'ana', format($q$SELECT report_save(NULL, %L::jsonb, NULL, TRUE)$q$,
    json_build_object('category_id', :other, 'category_other_text', 'Fake raffle', 'incident_at', '2026-12-02T09:00:00+08:00',
                      'city_id', :qc, 'description', 'A page said I won a raffle and asked for a release fee.')))::jsonb ->> 'report_id' AS r2 \gset
SELECT pg_temp.ok('Other (Specify) keeps the typed incident type',
    (SELECT category_other_text FROM reports WHERE report_id = :'r2') = 'Fake raffle');
SELECT pg_temp.as_officer(:'officer', format($q$UPDATE reports SET status = 'under_review' WHERE report_id = %L$q$, :'r2'));
SELECT pg_temp.as_officer(:'officer', format($q$INSERT INTO information_requests (report_id, requested_by, reason, info_needed)
    VALUES (%L, %L, 'Unclear details', 'Please send the page link.')$q$, :'r2', :'officer'));
SET session_replication_role = replica;
UPDATE information_requests SET requested_at = now() - INTERVAL '3 days 1 minute',
                                due_at = now() - INTERVAL '1 minute'
 WHERE report_id = :'r2';
SET session_replication_role = origin;
SELECT pg_temp.ok('after the deadline Add More Evidence is closed',
    pg_temp.val_as('authenticated', :'ana', format($q$SELECT report_add_more_evidence(%L, 'late')$q$, :'r2'))
        = 'error:23514:The response deadline has passed.');

-- Rejected: Ana reads the reason and explanation, not who rejected it.
SELECT pg_temp.as_officer(:'officer', format($q$INSERT INTO report_rejections (report_id, reason_id, explanation, rejected_by)
    VALUES (%L, %s, 'No proof that a payment was made.', %L)$q$, :'r2', :no_evidence, :'officer'));
SELECT pg_temp.ok('a Rejected report shows its reason and explanation to its owner',
    pg_temp.val_as('authenticated', :'ana', format($q$SELECT rr.name || ' / ' || x.explanation
        FROM report_rejections x JOIN rejection_reasons rr ON rr.reason_id = x.reason_id WHERE x.report_id = %L$q$, :'r2'))
        = 'No supporting evidence / No proof that a payment was made.'
    AND pg_temp.count_as('authenticated', :'ben', 'SELECT 1 FROM report_rejections') = 0);

-- ---------------------------------------------------------------------
-- Withdraw or Delete Report, and deleting a draft
-- ---------------------------------------------------------------------
SELECT pg_temp.val_as('authenticated', :'ana', format($q$SELECT report_save(NULL, %L::jsonb, NULL, TRUE)$q$,
    json_build_object('category_id', :shop, 'incident_at', '2026-12-03T15:30:00+08:00', 'city_id', :qc,
                      'description', 'Ordered shoes online, paid by bank transfer, never delivered.')))::jsonb ->> 'report_id' AS r3 \gset
SELECT pg_temp.ok('another user cannot withdraw Ana''s report',
    pg_temp.val_as('authenticated', :'ben', format($q$SELECT report_withdraw(%L)$q$, :'r3')) LIKE 'error:P0002:%');
SELECT pg_temp.try_as('authenticated', :'ana', format($q$SELECT report_withdraw(%L)$q$, :'r3')) AS w3 \gset
SELECT pg_temp.ok('a Submitted report can be withdrawn; it leaves My Reports but stays in the database',
    :'w3' = 'ok'
    AND (SELECT status = 'withdrawn' AND withdrawn_at IS NOT NULL FROM reports WHERE report_id = :'r3')
    AND pg_temp.count_as('authenticated', :'ana', format('SELECT 1 FROM reports WHERE report_id = %L', :'r3')) = 0
    AND pg_temp.count_as('authenticated', :'ana', format('SELECT 1 FROM v_my_reports WHERE report_id = %L', :'r3')) = 0);

SELECT pg_temp.val_as('authenticated', :'ana', $q$SELECT report_save(NULL, '{"description":"Draft to delete"}',
    '[{"file_name":"d.png","file_type":"PNG","file_size_bytes":5}]')$q$)::jsonb ->> 'report_id' AS r4 \gset
SELECT pg_temp.try_as('authenticated', :'ana', format($q$SELECT report_delete_draft(%L)$q$, :'r4')) AS del4 \gset
SELECT pg_temp.ok('a draft can be deleted with its evidence',
    :'del4' = 'ok'
    AND NOT EXISTS (SELECT 1 FROM reports WHERE report_id = :'r4')
    AND NOT EXISTS (SELECT 1 FROM evidence_files WHERE report_id = :'r4'));

-- ---------------------------------------------------------------------
-- Notifications: read one, Mark all read
-- ---------------------------------------------------------------------
SELECT notification_id AS n1 FROM notifications WHERE recipient_id = :'ana' AND read_at IS NULL LIMIT 1 \gset
SELECT pg_temp.try_as('authenticated', :'ben', format($q$SELECT notification_mark_read(%L)$q$, :'n1')) AS ben_n1 \gset
SELECT pg_temp.ok('another user cannot mark Ana''s notification as read',
    :'ben_n1' = 'ok'
    AND (SELECT read_at IS NULL FROM notifications WHERE notification_id = :'n1'));
SELECT (SELECT count(*) FROM notifications WHERE recipient_id = :'ana' AND read_at IS NULL) AS unread_before \gset
SELECT pg_temp.try_as('authenticated', :'ana', format($q$SELECT notification_mark_read(%L)$q$, :'n1')) AS ana_n1 \gset
SELECT pg_temp.ok('opening a notification marks it read',
    :'ana_n1' = 'ok'
    AND (SELECT read_at IS NOT NULL FROM notifications WHERE notification_id = :'n1'));
SELECT pg_temp.val_as('authenticated', :'ana', 'SELECT notifications_mark_all_read()') AS marked \gset
SELECT pg_temp.ok('Mark all read sets the unread count to zero and deletes nothing',
    :'marked'::int = :unread_before - 1
    AND pg_temp.count_as('authenticated', :'ana', 'SELECT 1 FROM notifications WHERE read_at IS NULL') = 0
    AND pg_temp.count_as('authenticated', :'ana', 'SELECT 1 FROM notifications') > 0);

-- ---------------------------------------------------------------------
-- Suspension: My Reports closes, the reports stay
-- ---------------------------------------------------------------------
INSERT INTO account_status_changes (user_id, new_status, reason, changed_by)
VALUES (:'ana', 'suspended', 'Confirmed platform misuse: fraudulent report activity', '00000000-0000-0000-0000-00000000ad01');
SELECT pg_temp.ok('a suspended user reads no reports or notifications; the reports stay stored',
    pg_temp.count_as('authenticated', :'ana', 'SELECT 1 FROM v_my_reports') = 0
    AND pg_temp.count_as('authenticated', :'ana', 'SELECT 1 FROM notifications') = 0
    AND (SELECT count(*) FROM reports WHERE reporter_id = :'ana') = 3);
INSERT INTO account_status_changes (user_id, new_status, reason, changed_by)
VALUES (:'ana', 'active', 'Restriction lifted after review', '00000000-0000-0000-0000-00000000ad01');
SELECT pg_temp.ok('after the restriction is lifted, My Reports opens again',
    pg_temp.count_as('authenticated', :'ana', 'SELECT 1 FROM v_my_reports') = 2);

-- ---------------------------------------------------------------------
-- Functions are open only to signed-in people
-- ---------------------------------------------------------------------
SELECT pg_temp.ok('the report functions are not callable by guests; the helpers by no one',
    NOT has_function_privilege('anon', 'report_save(uuid, jsonb, jsonb, boolean)', 'EXECUTE')
    AND NOT has_function_privilege('anon', 'notifications_mark_all_read()', 'EXECUTE')
    AND has_function_privilege('authenticated', 'report_add_more_evidence(uuid, text, jsonb)', 'EXECUTE')
    AND NOT has_function_privilege('authenticated', 'fn_add_evidence_descriptions(uuid, uuid, uuid, jsonb)', 'EXECUTE')
    AND NOT has_function_privilege('authenticated', 'fn_my_report_for_update(uuid, uuid)', 'EXECUTE'));

SELECT format('%s  %s%s', CASE WHEN ok THEN 'PASS' ELSE 'FAIL' END, name,
              COALESCE('  (' || detail || ')', '')) AS result
  FROM results ORDER BY n;
SELECT format('%s passed, %s failed', count(*) FILTER (WHERE ok), count(*) FILTER (WHERE NOT ok)) AS summary
  FROM results;
