-- Stored evidence files: uploads into the private "evidence" bucket, who may
-- open or remove them, and evidence items that point to an uploaded file.
-- Runs after 10_ to 40_: uses Ana Cruz and Ben Santos (Reporting Users), the
-- suspended account, the Admin and Officer One (Quezon City); adds Officer
-- Two (Makati City). An upload is simulated the way Supabase Storage records
-- it: a row in storage.objects inserted as the signed-in person. Sample data only.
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

-- Runs the query p_sql as p_role; returns its first value as text, or
-- 'error:<code>:<message>'.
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

-- An upload of p_name by p_sub (size and type as Storage records them).
CREATE FUNCTION pg_temp.upload_sql(p_sub TEXT, p_name TEXT, p_size INT, p_mime TEXT) RETURNS TEXT
LANGUAGE sql AS $$
    SELECT format($q$INSERT INTO storage.objects (bucket_id, name, owner, owner_id, metadata)
                     VALUES ('evidence', %L, %L, %L, %L::jsonb)$q$,
                  p_name, p_sub, p_sub, json_build_object('size', p_size, 'mimetype', p_mime))
$$;

-- An officer's action, as the backend does it (server connection, actor set).
CREATE FUNCTION pg_temp.as_officer(p_officer UUID, p_sql TEXT) RETURNS VOID
LANGUAGE plpgsql AS $$
BEGIN
    PERFORM set_config('app.user_id', p_officer::text, TRUE);
    EXECUTE p_sql;
    PERFORM set_config('app.user_id', '', TRUE);
END $$;

SELECT setup_personnel_account('authorized_officer', 'officer.two@example.com', 'Sample#2026',
                               'Officer Two', '09170000002', 'Makati City') AS officer2 \gset
SELECT user_id AS ana FROM users WHERE email = 'ana.cruz@example.com' \gset
SELECT user_id AS ben FROM users WHERE email = 'ben.santos@example.com' \gset
SELECT user_id AS officer FROM users WHERE email = 'officer.one@example.com' \gset
SELECT user_id AS suspended FROM users WHERE email = 'r.tan@example.com' \gset
\set admin '00000000-0000-0000-0000-00000000ad01'
SELECT city_id AS qc FROM cities WHERE name = 'Quezon City' \gset
SELECT category_id AS shop FROM incident_categories WHERE name = 'Online shopping scam' \gset

SELECT pg_temp.ok('the evidence bucket is private: 10 MB, PNG, JPG/JPEG or PDF',
    (SELECT NOT public AND file_size_limit = 10485760
            AND allowed_mime_types = ARRAY['image/png', 'image/jpeg', 'application/pdf']
       FROM storage.buckets WHERE id = 'evidence'));

-- ---------------------------------------------------------------------
-- Uploads
-- ---------------------------------------------------------------------
SELECT pg_temp.try_as('authenticated', :'ana', pg_temp.upload_sql(:'ana', :'ana' || '/chat.png', 2048, 'image/png')) AS up1 \gset
SELECT pg_temp.try_as('authenticated', :'ana', pg_temp.upload_sql(:'ana', :'ben' || '/x.png', 10, 'image/png')) AS up_other \gset
SELECT pg_temp.try_as('anon', NULL, pg_temp.upload_sql(:'ana', :'ana' || '/g.png', 10, 'image/png')) AS up_guest \gset
SELECT pg_temp.try_as('authenticated', :'officer', pg_temp.upload_sql(:'officer', :'officer' || '/o.png', 10, 'image/png')) AS up_officer \gset
SELECT pg_temp.try_as('authenticated', :'suspended', pg_temp.upload_sql(:'suspended', :'suspended' || '/s.png', 10, 'image/png')) AS up_susp \gset
SELECT pg_temp.ok('a Reporting User uploads into their own folder only',
    :'up1' = 'ok' AND :'up_other' = '42501', :'up1' || ' / ' || :'up_other');
SELECT pg_temp.ok('guests, officers and suspended accounts cannot upload',
    :'up_guest' = '42501' AND :'up_officer' = '42501' AND :'up_susp' = '42501');

-- ---------------------------------------------------------------------
-- Evidence items that point to the uploaded file
-- ---------------------------------------------------------------------
SELECT pg_temp.val_as('authenticated', :'ana', format($q$SELECT report_save(NULL, %L::jsonb, %L::jsonb)$q$,
    json_build_object('category_id', :shop, 'incident_at', '2026-12-04T11:00:00+08:00', 'city_id', :qc,
                      'description', 'Paid for a gadget on a page that disappeared after payment.'),
    json_build_array(json_build_object('file_name', 'chat.png', 'storage_key', :'ana' || '/chat.png',
                                       'file_type', 'PDF', 'file_size_bytes', 1))))::jsonb ->> 'report_id' AS r5 \gset
SELECT pg_temp.ok('the evidence item uses the uploaded file; its size and type come from Storage',
    (SELECT storage_key = :'ana' || '/chat.png' AND file_type = 'PNG' AND file_size_bytes = 2048
       FROM evidence_files WHERE report_id = :'r5'));
SELECT pg_temp.val_as('authenticated', :'ana', format($q$SELECT report_save(%L, NULL,
    '[{"file_name":"ghost.png","storage_key":"%s/ghost.png"}]')$q$, :'r5', :'ana')) AS ghost \gset
SELECT pg_temp.val_as('authenticated', :'ben', format($q$SELECT report_save(NULL, '{}',
    '[{"file_name":"chat.png","storage_key":"%s/chat.png"}]')$q$, :'ana')) AS stolen \gset
SELECT pg_temp.val_as('authenticated', :'ana', format($q$SELECT report_save(NULL, '{}',
    '[{"file_name":"chat-copy.png","storage_key":"%s/chat.png"}]')$q$, :'ana')) AS twice \gset
SELECT pg_temp.ok('a file that was not uploaded, or is someone else''s, is refused',
    :'ghost' LIKE 'error:P0002:ghost.png: the file was not uploaded%'
    AND :'stolen' LIKE 'error:P0002:%', :'ghost' || ' / ' || :'stolen');
SELECT pg_temp.ok('one uploaded file belongs to one evidence item',
    :'twice' LIKE 'error:23505:This file is already attached%', :'twice');
SELECT pg_temp.ok('an item without storage_key is still recorded as a description',
    pg_temp.val_as('authenticated', :'ana', format($q$SELECT report_save(%L, NULL,
        '[{"file_name":"note.pdf","file_type":"PDF","file_size_bytes":300}]')$q$, :'r5')) NOT LIKE 'error:%');
SELECT pg_temp.ok('a new list replaces the draft''s files; the description-only item gets a label',
    (SELECT array_agg(file_name ORDER BY file_name) FROM evidence_files WHERE report_id = :'r5')
        = ARRAY['note.pdf']::varchar[]
    AND (SELECT storage_key LIKE 'evidence/%' FROM evidence_files WHERE report_id = :'r5'));
SELECT pg_temp.val_as('authenticated', :'ana', format($q$SELECT report_save(%L, NULL, %L::jsonb)$q$, :'r5',
    json_build_array(json_build_object('evidence_id', (SELECT evidence_id FROM evidence_files WHERE report_id = :'r5')),
                     json_build_object('file_name', 'chat.png', 'storage_key', :'ana' || '/chat.png'))))
    AS readd \gset
SELECT pg_temp.ok('a file removed from a draft can be attached again',
    :'readd' NOT LIKE 'error:%'
    AND (SELECT count(*) FROM evidence_files WHERE report_id = :'r5') = 2, :'readd');

-- ---------------------------------------------------------------------
-- Removing uploads
-- ---------------------------------------------------------------------
SELECT pg_temp.try_as('authenticated', :'ana', pg_temp.upload_sql(:'ana', :'ana' || '/spare.jpg', 500, 'image/jpeg')) AS up2 \gset
SELECT pg_temp.try_as('authenticated', :'ana', format($q$DELETE FROM storage.objects WHERE name = %L$q$, :'ana' || '/chat.png')) AS del_attached \gset
SELECT pg_temp.try_as('authenticated', :'ben', format($q$DELETE FROM storage.objects WHERE name = %L$q$, :'ana' || '/spare.jpg')) AS del_other \gset
SELECT pg_temp.ok('an attached file and someone else''s file cannot be removed',
    EXISTS (SELECT 1 FROM storage.objects WHERE name = :'ana' || '/chat.png')
    AND EXISTS (SELECT 1 FROM storage.objects WHERE name = :'ana' || '/spare.jpg'));
SELECT pg_temp.try_as('authenticated', :'ana', format($q$DELETE FROM storage.objects WHERE name = %L$q$, :'ana' || '/spare.jpg')) AS del_spare \gset
SELECT pg_temp.ok('your own upload that is not on a report can be removed',
    :'del_spare' = 'ok' AND NOT EXISTS (SELECT 1 FROM storage.objects WHERE name = :'ana' || '/spare.jpg'));
SELECT pg_temp.try_as('authenticated', :'ana', format($q$UPDATE storage.objects SET metadata = '{}' WHERE name = %L$q$,
    :'ana' || '/chat.png')) AS upd \gset
SELECT pg_temp.ok('files cannot be replaced',
    :'upd' = 'ok'
    AND (SELECT metadata ->> 'size' FROM storage.objects WHERE name = :'ana' || '/chat.png') = '2048');

-- ---------------------------------------------------------------------
-- Who may open a file
-- ---------------------------------------------------------------------
SELECT pg_temp.val_as('authenticated', :'ana', format($q$SELECT report_save(%L, %L::jsonb, NULL, TRUE)$q$, :'r5',
    json_build_object('category_id', :shop, 'incident_at', '2026-12-04T11:00:00+08:00', 'city_id', :qc,
                      'description', 'Paid for a gadget on a page that disappeared after payment.'))) AS sub5 \gset
\set chat_q 'SELECT 1 FROM storage.objects WHERE bucket_id = ''evidence'' AND name LIKE ''%/chat.png'''
SELECT pg_temp.ok('the reporter, the Admin and the officer of the report''s city can open it',
    :'sub5' NOT LIKE 'error:%'
    AND pg_temp.count_as('authenticated', :'ana', :'chat_q') = 1
    AND pg_temp.count_as('authenticated', :'admin', :'chat_q') = 1
    AND pg_temp.count_as('authenticated', :'officer', :'chat_q') = 1, :'sub5');
SELECT pg_temp.ok('another Reporting User, an officer of another city and guests cannot',
    pg_temp.count_as('authenticated', :'ben', :'chat_q') = 0
    AND pg_temp.count_as('authenticated', :'officer2', :'chat_q') = 0
    AND pg_temp.count_as('anon', NULL, :'chat_q') = 0);
SELECT pg_temp.try_as('authenticated', :'ana', format($q$DELETE FROM storage.objects WHERE name = %L$q$, :'ana' || '/chat.png')) AS del_sub \gset
SELECT pg_temp.ok('once submitted, the file can no longer be removed',
    :'del_sub' = 'ok'
    AND EXISTS (SELECT 1 FROM storage.objects WHERE name = :'ana' || '/chat.png'));

-- ---------------------------------------------------------------------
-- Add More Evidence with an uploaded file
-- ---------------------------------------------------------------------
SELECT pg_temp.as_officer(:'officer', format($q$UPDATE reports SET status = 'under_review' WHERE report_id = %L$q$, :'r5'));
SELECT pg_temp.as_officer(:'officer', format($q$INSERT INTO information_requests (report_id, requested_by, reason, info_needed)
    VALUES (%L, %L, 'Missing proof of payment', 'Please send the receipt.')$q$, :'r5', :'officer'));
SELECT pg_temp.try_as('authenticated', :'ana', pg_temp.upload_sql(:'ana', :'ana' || '/receipt.pdf', 90000, 'application/pdf')) AS up3 \gset
SELECT pg_temp.val_as('authenticated', :'ana', format($q$SELECT report_add_more_evidence(%L, NULL, %L::jsonb)$q$, :'r5',
    json_build_array(json_build_object('file_name', 'receipt.pdf', 'storage_key', :'ana' || '/receipt.pdf')))) AS more5 \gset
SELECT pg_temp.ok('Add More Evidence attaches the uploaded file to the request',
    :'up3' = 'ok' AND :'more5'::jsonb ->> 'status' = 'under_review'
    AND (SELECT request_id IS NOT NULL AND file_type = 'PDF' AND file_size_bytes = 90000
           FROM evidence_files WHERE storage_key = :'ana' || '/receipt.pdf')
    AND pg_temp.count_as('authenticated', :'officer',
        format('SELECT 1 FROM storage.objects WHERE name = %L', :'ana' || '/receipt.pdf')) = 1, :'more5');

-- ---------------------------------------------------------------------
-- Suspension closes access to stored files too
-- ---------------------------------------------------------------------
INSERT INTO account_status_changes (user_id, new_status, reason, changed_by)
VALUES (:'ana', 'suspended', 'Fraudulent report activity', :'admin');
SELECT pg_temp.ok('a suspended reporter cannot open their files',
    pg_temp.count_as('authenticated', :'ana', 'SELECT 1 FROM storage.objects') = 0);
INSERT INTO account_status_changes (user_id, new_status, reason, changed_by)
VALUES (:'ana', 'active', NULL, :'admin');

SELECT pg_temp.ok('the access helpers are not callable by guests',
    NOT has_function_privilege('anon', 'fn_can_open_evidence_object(text)', 'EXECUTE')
    AND NOT has_function_privilege('anon', 'fn_is_active_reporter()', 'EXECUTE')
    AND has_function_privilege('authenticated', 'fn_evidence_object_attached(text)', 'EXECUTE'));

SELECT format('%s  %s%s', CASE WHEN ok THEN 'PASS' ELSE 'FAIL' END, name,
              COALESCE('  (' || detail || ')', '')) AS result
  FROM results ORDER BY n;
SELECT format('%s passed, %s failed', count(*) FILTER (WHERE ok), count(*) FILTER (WHERE NOT ok)) AS summary
  FROM results;
