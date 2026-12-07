-- Slot 4 Admin screens on Supabase: Dashboard, Second Screening, User
-- Management, Officer Accounts and Account, with the 15-minute session.
-- Runs after 10_ to 60_: uses the Admin and Officer One from 20_. Adds one
-- Reporting User, Dina Cruz, with one report. Sample data only.
\set QUIET on
\set ON_ERROR_STOP on

CREATE TEMP TABLE results (n SERIAL, name TEXT, ok BOOLEAN, detail TEXT);
GRANT ALL ON results, results_n_seq TO PUBLIC;
CREATE FUNCTION pg_temp.ok(p_name TEXT, p_ok BOOLEAN, p_detail TEXT DEFAULT NULL) RETURNS VOID
LANGUAGE sql AS $$ INSERT INTO results (name, ok, detail) VALUES (p_name, COALESCE(p_ok, FALSE), p_detail) $$;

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

-- An officer's action, as the backend does it (server connection, actor set).
CREATE FUNCTION pg_temp.as_officer(p_officer UUID, p_sql TEXT) RETURNS VOID
LANGUAGE plpgsql AS $$
BEGIN
    PERFORM set_config('app.user_id', p_officer::text, TRUE);
    EXECUTE p_sql;
    PERFORM set_config('app.user_id', '', TRUE);
END $$;

-- The new Reporting User, registered in Quezon City.
INSERT INTO auth.users (id, email, encrypted_password, raw_user_meta_data)
VALUES ('00000000-0000-0000-0000-000000000106', 'dina.cruz@example.com',
        extensions.crypt('Sample#2026', extensions.gen_salt('bf')),
        '{"first_name":"Dina","surname":"Cruz","birthdate":"1990-05-02","sex":"Female",
          "contact_number":"09170000006","city":"Quezon City","privacy_accepted":true}');
UPDATE auth.users SET email_confirmed_at = now() WHERE email = 'dina.cruz@example.com';

SELECT user_id AS dina FROM users WHERE email = 'dina.cruz@example.com' \gset
SELECT user_id AS admin FROM users WHERE role = 'admin' \gset
SELECT user_id AS officer FROM users WHERE email = 'officer.one@example.com' \gset
SELECT city_id AS qc FROM cities WHERE name = 'Quezon City' \gset
SELECT category_id AS shop FROM incident_categories WHERE name = 'Online shopping scam' \gset

-- Dina submits a report with two files; Officer One reviews it and
-- completes the five checks.
SELECT pg_temp.val_as('authenticated', :'dina', format($q$SELECT report_save(NULL, %L::jsonb, %L::jsonb, TRUE)$q$,
    json_build_object('category_id', :shop, 'incident_at', '2026-11-21T20:15:00+08:00', 'city_id', :qc,
                      'description', 'Paid 4,800 via e-wallet for a pre-loved camera. The seller blocked me.',
                      'incident_platform', 'Facebook Marketplace', 'suspect_contact_number', '09181234567',
                      'ewallet_provider', 'GCash', 'amount_lost', 4800),
    json_build_array(json_build_object('file_name', 'chat.png', 'file_type', 'PNG', 'file_size_bytes', 120000),
                     json_build_object('file_name', 'receipt.jpg', 'file_type', 'JPG', 'file_size_bytes', 1200000))
    ))::jsonb ->> 'report_id' AS report \gset
SELECT pg_temp.as_officer(:'officer', format($q$UPDATE reports SET status = 'under_review' WHERE report_id = %L$q$, :'report'));

CREATE FUNCTION pg_temp.screen(p_report UUID, p_officer UUID) RETURNS UUID
LANGUAGE sql AS $$
    INSERT INTO first_screenings (report_id, officer_id, chk_information_reviewed, chk_evidence_examined,
                                  chk_details_complete, chk_incident_legitimate, chk_report_relevant)
    VALUES (p_report, p_officer, TRUE, TRUE, TRUE, TRUE, TRUE)
    RETURNING screening_id
$$;
SELECT pg_temp.screen(:'report', :'officer') AS screening \gset

-- ---------------------------------------------------------------------
-- Only the Admin, with an open session
-- ---------------------------------------------------------------------
SELECT pg_temp.ok('a guest, a Reporting User and an officer cannot open the Admin screens (42501)',
    pg_temp.val_as('anon', NULL, 'SELECT admin_dashboard()::text') LIKE 'error:42501:%'
    AND pg_temp.val_as('authenticated', :'dina', 'SELECT admin_dashboard()::text') LIKE 'error:42501:%'
    AND pg_temp.val_as('authenticated', :'officer', 'SELECT admin_user_list()::text') LIKE 'error:42501:%'
    AND pg_temp.val_as('authenticated', :'officer',
        format($q$SELECT admin_decide_screening(%L, 'approved')::text$q$, :'screening')) LIKE 'error:42501:%');
SELECT pg_temp.ok('without an open session, the Admin is told the session expired (28000)',
    pg_temp.val_as('authenticated', :'admin', 'SELECT admin_dashboard()::text') LIKE 'error:28000:%'
    AND pg_temp.val_as('authenticated', :'admin', 'SELECT admin_officer_list()::text') LIKE 'error:28000:%');

-- Log in: the app opens the 15-minute session.
SELECT pg_temp.val_as('authenticated', :'admin', 'SELECT account_open_backend_session()::text') IS NOT NULL AS opened \gset

-- ---------------------------------------------------------------------
-- Account and Dashboard (Figma 4.23, 4.42)
-- ---------------------------------------------------------------------
SELECT pg_temp.val_as('authenticated', :'admin', 'SELECT admin_dashboard()::text') AS dash \gset
SELECT pg_temp.ok('Account gives the Admin''s name and email',
    pg_temp.val_as('authenticated', :'admin', 'SELECT admin_account()::text')::jsonb
        = jsonb_build_object('name', (SELECT full_name FROM personnel_profiles WHERE user_id = :'admin'),
                             'email', 'admin@example.com'));
SELECT pg_temp.ok('the dashboard counts match the saved records',
    (:'dash'::jsonb ->> 'pending_screenings')::int = (SELECT count(*) FROM v_second_screening_queue)
    AND (:'dash'::jsonb ->> 'authorized_officers')::int
        = (SELECT count(*) FROM users WHERE role = 'authorized_officer')
    AND (:'dash'::jsonb ->> 'active_users')::int
        = (SELECT count(*) FROM users WHERE role <> 'admin' AND account_status = 'active')
    AND (:'dash'::jsonb ->> 'suspended_users')::int
        = (SELECT count(*) FROM users WHERE role <> 'admin' AND account_status = 'suspended'),
    :'dash');
SELECT pg_temp.ok('Waiting for final review shows the oldest report in the queue',
    :'dash'::jsonb -> 'oldest' ->> 'screening_id'
        = (SELECT screening_id::text FROM v_second_screening_queue ORDER BY screened_at, reference_no LIMIT 1)
    AND :'dash'::jsonb -> 'oldest' ?& ARRAY['reference_no', 'title', 'category', 'city', 'officer_name']);

-- ---------------------------------------------------------------------
-- Second Screening (Figma 4.26-4.33)
-- ---------------------------------------------------------------------
SELECT pg_temp.val_as('authenticated', :'admin', 'SELECT admin_second_screening_queue()::text') AS queue \gset
SELECT pg_temp.ok('the list has the screened report, oldest first',
    EXISTS (SELECT 1 FROM jsonb_array_elements(:'queue'::jsonb) e
             WHERE e ->> 'screening_id' = :'screening' AND e ->> 'city' = 'Quezon City'
               AND e ->> 'officer_name' = 'Officer One')
    AND (SELECT bool_and(a.v ->> 'screened_at' <= b.v ->> 'screened_at')
           FROM jsonb_array_elements(:'queue'::jsonb) WITH ORDINALITY a(v, i)
           JOIN jsonb_array_elements(:'queue'::jsonb) WITH ORDINALITY b(v, i) ON b.i = a.i + 1) IS NOT FALSE);

SELECT pg_temp.val_as('authenticated', :'admin',
    format('SELECT admin_screening_details(%L)::text', :'screening')) AS details \gset
SELECT pg_temp.ok('Screening Details: the report, five checks, the evidence, and the reporter''s name and city only',
    :'details'::jsonb ->> 'status' = 'under_review'
    AND :'details'::jsonb -> 'checks' = '[true, true, true, true, true]'::jsonb
    AND jsonb_array_length(:'details'::jsonb -> 'evidence') = 2
    AND :'details'::jsonb -> 'evidence' -> 0 ?& ARRAY['file_name', 'file_type', 'file_size_bytes', 'storage_key']
    AND :'details'::jsonb ->> 'reporter_name' = 'Dina Cruz'
    AND :'details'::jsonb ->> 'reporter_city' = 'Quezon City'
    AND NOT (:'details'::jsonb ?| ARRAY['reporter_email', 'email', 'contact_number']),
    :'details');

SELECT pg_temp.ok('Return Report needs a reason and a note',
    pg_temp.val_as('authenticated', :'admin',
        format($q$SELECT admin_decide_screening(%L, 'returned', '  ', 'Please check')::text$q$, :'screening'))
        LIKE 'error:23514:Choose a reason%'
    AND pg_temp.val_as('authenticated', :'admin',
        format($q$SELECT admin_decide_screening(%L, 'returned', 'Evidence doesn''t support the claim', '')::text$q$,
               :'screening')) LIKE 'error:23514:Write a note to the officer%'
    AND pg_temp.val_as('authenticated', :'admin',
        format($q$SELECT admin_decide_screening(%L, 'rejected')::text$q$, :'screening')) LIKE 'error:23514:%'
    AND (SELECT count(*) FROM second_screenings WHERE screening_id = :'screening') = 0);

SELECT pg_temp.val_as('authenticated', :'admin',
    format($q$SELECT admin_decide_screening(%L, 'returned', 'Evidence doesn''t support the claim',
                     'The receipt shows a different amount. Please confirm with the reporter.')::text$q$,
           :'screening')) AS returned \gset
SELECT pg_temp.ok('Return Report keeps the report Under Review, takes it off the list and tells the officer',
    :'returned'::jsonb ->> 'status' = 'under_review'
    AND (SELECT status FROM reports WHERE report_id = :'report') = 'under_review'
    AND NOT EXISTS (SELECT 1 FROM v_second_screening_queue WHERE screening_id = :'screening')
    AND (SELECT return_note FROM second_screenings WHERE screening_id = :'screening')
        = 'The receipt shows a different amount. Please confirm with the reporter.'
    AND EXISTS (SELECT 1 FROM notifications WHERE recipient_id = :'officer' AND type = 'returned_to_officer'
                   AND report_id = :'report'),
    :'returned');
SELECT pg_temp.ok('a decided report cannot be opened or decided again (P0002)',
    pg_temp.val_as('authenticated', :'admin',
        format('SELECT admin_screening_details(%L)::text', :'screening')) LIKE 'error:P0002:%'
    AND pg_temp.val_as('authenticated', :'admin',
        format($q$SELECT admin_decide_screening(%L, 'approved')::text$q$, :'screening')) LIKE 'error:P0002:%');

-- The officer checks again; the Admin approves.
SELECT pg_temp.screen(:'report', :'officer') AS screening2 \gset
SELECT pg_temp.val_as('authenticated', :'admin',
    format($q$SELECT admin_decide_screening(%L, 'approved', 'ignored', 'ignored')::text$q$, :'screening2')) AS approved \gset
SELECT pg_temp.ok('Approve as Verified makes the report Verified and tells the Reporting User and the officer',
    :'approved'::jsonb ->> 'status' = 'verified'
    AND :'approved'::jsonb ->> 'reporter_name' = 'Dina Cruz'
    AND (SELECT status FROM reports WHERE report_id = :'report') = 'verified'
    AND (SELECT return_reason IS NULL AND return_note IS NULL FROM second_screenings
          WHERE screening_id = :'screening2')
    AND EXISTS (SELECT 1 FROM notifications WHERE recipient_id = :'dina' AND type = 'status_verified'
                   AND report_id = :'report')
    AND EXISTS (SELECT 1 FROM notifications WHERE recipient_id = :'officer' AND type = 'final_review_complete'
                   AND report_id = :'report'),
    :'approved');

-- ---------------------------------------------------------------------
-- User Management (Figma 4.34-4.38)
-- ---------------------------------------------------------------------
SELECT pg_temp.val_as('authenticated', :'admin', 'SELECT admin_user_list()::text') AS users \gset
SELECT pg_temp.ok('the list has Reporting Users and officers, never the Admin',
    (SELECT count(*) FROM jsonb_array_elements(:'users'::jsonb))
        = (SELECT count(*) FROM users WHERE role <> 'admin')
    AND NOT EXISTS (SELECT 1 FROM jsonb_array_elements(:'users'::jsonb) e WHERE e ->> 'role' = 'admin')
    AND EXISTS (SELECT 1 FROM jsonb_array_elements(:'users'::jsonb) e
                 WHERE e ->> 'email' = 'dina.cruz@example.com' AND e ->> 'status' = 'active'
                   AND e ->> 'name' = 'Dina Cruz' AND e ->> 'city' = 'Quezon City'
                   AND (e ->> 'reports_filed')::int = 1 AND e ->> 'contact_number' = '09170000006'));

SELECT pg_temp.val_as('authenticated', :'dina', 'SELECT account_open_backend_session()::text') IS NOT NULL AS dina_in \gset
SELECT pg_temp.ok('Suspend Account needs a reason, and details when the reason is Other',
    pg_temp.val_as('authenticated', :'admin',
        format($q$SELECT admin_suspend_account(%L, '')::text$q$, :'dina')) LIKE 'error:23514:Choose a reason%'
    AND pg_temp.val_as('authenticated', :'admin',
        format($q$SELECT admin_suspend_account(%L, 'Other confirmed policy or platform misuse', ' ')::text$q$, :'dina'))
        LIKE 'error:23514:Add details for this reason%'
    AND (SELECT account_status FROM users WHERE user_id = :'dina') = 'active');
SELECT pg_temp.ok('the Admin account cannot be suspended here',
    pg_temp.val_as('authenticated', :'admin',
        format($q$SELECT admin_suspend_account(%L, 'Confirmed dummy account')::text$q$, :'admin'))
        LIKE 'error:P0002:%');

SELECT pg_temp.val_as('authenticated', :'admin',
    format($q$SELECT admin_suspend_account(%L, 'Confirmed dummy account', 'Matched an earlier account.')::text$q$,
           :'dina')) AS suspended \gset
SELECT pg_temp.ok('Suspend Account moves the account to Suspended, ends its sessions and keeps its reports',
    :'suspended'::jsonb ->> 'status' = 'suspended'
    AND :'suspended'::jsonb ->> 'suspension_reason' = 'Confirmed dummy account'
    AND :'suspended'::jsonb ->> 'suspended_at' IS NOT NULL
    AND NOT EXISTS (SELECT 1 FROM user_sessions WHERE user_id = :'dina' AND ended_at IS NULL)
    AND pg_temp.val_as('authenticated', :'dina', 'SELECT count(*) FROM reports') = '0'
    AND (SELECT count(*) FROM reports WHERE reporter_id = :'dina') = 1
    AND (SELECT details FROM account_status_changes WHERE user_id = :'dina' ORDER BY change_id DESC LIMIT 1)
        = 'Matched an earlier account.',
    :'suspended');
SELECT pg_temp.ok('a suspended account cannot be suspended again',
    pg_temp.val_as('authenticated', :'admin',
        format($q$SELECT admin_suspend_account(%L, 'Confirmed dummy account')::text$q$, :'dina'))
        LIKE 'error:23514:The account is already suspended%');
SELECT pg_temp.val_as('authenticated', :'admin',
    format('SELECT admin_reactivate_account(%L)::text', :'dina')) AS reactivated \gset
SELECT pg_temp.ok('Reactivate moves the account back to Active',
    :'reactivated'::jsonb ->> 'status' = 'active'
    AND :'reactivated'::jsonb ->> 'suspension_reason' IS NULL
    AND (SELECT account_status FROM users WHERE user_id = :'dina') = 'active',
    :'reactivated');

-- ---------------------------------------------------------------------
-- Officer Accounts (Figma 4.39-4.41)
-- ---------------------------------------------------------------------
SELECT pg_temp.ok('the officer list has every officer with the assigned city',
    (SELECT count(*) FROM jsonb_array_elements(
        pg_temp.val_as('authenticated', :'admin', 'SELECT admin_officer_list()::text')::jsonb))
        = (SELECT count(*) FROM users WHERE role = 'authorized_officer')
    AND EXISTS (SELECT 1 FROM jsonb_array_elements(
        pg_temp.val_as('authenticated', :'admin', 'SELECT admin_officer_list()::text')::jsonb) e
         WHERE e ->> 'email' = 'officer.one@example.com' AND e ->> 'city' = 'Quezon City'
           AND e ->> 'name' = 'Officer One' AND e ->> 'status' = 'active'));

SELECT pg_temp.ok('Add Officer refuses a registered email, a city outside NCR, a bad mobile number or name',
    pg_temp.val_as('authenticated', :'admin',
        $q$SELECT admin_add_officer('Carla Navarro', ' Officer.One@example.com ', '0917 000 0000', 'Taguig City')::text$q$)
        LIKE 'error:23505:This email is already registered. Use another email.%'
    AND pg_temp.val_as('authenticated', :'admin',
        $q$SELECT admin_add_officer('Carla Navarro', 'c.navarro@example.com', '0917 000 0000', 'Cebu City')::text$q$)
        LIKE 'error:23514:Choose a city within NCR%'
    AND pg_temp.val_as('authenticated', :'admin',
        $q$SELECT admin_add_officer('Carla Navarro', 'c.navarro@example.com', '0917 000', 'Taguig City')::text$q$)
        LIKE 'error:23514:Mobile number must be exactly 11 digits%'
    AND pg_temp.val_as('authenticated', :'admin',
        $q$SELECT admin_add_officer('Carla 2', 'c.navarro@example.com', '0917 000 0000', 'Taguig City')::text$q$)
        LIKE 'error:23514:%'
    AND pg_temp.val_as('authenticated', :'admin',
        $q$SELECT admin_add_officer('Carla Navarro', 'not-an-email', '0917 000 0000', 'Taguig City')::text$q$)
        LIKE 'error:23514:%'
    AND NOT EXISTS (SELECT 1 FROM users WHERE email = 'c.navarro@example.com'));

SELECT pg_temp.val_as('authenticated', :'admin',
    $q$SELECT admin_add_officer(' Carla Navarro ', 'C.Navarro@Example.com', '0917 000 0000', 'Taguig City')::text$q$)
    AS added \gset
SELECT pg_temp.ok('Add Officer creates an active officer in Taguig with no password, made by the Admin',
    :'added'::jsonb ->> 'email' = 'c.navarro@example.com'
    AND (SELECT u.role = 'authorized_officer' AND u.account_status = 'active' AND u.contact_number = '09170000000'
                AND c.name = 'Taguig City' AND u.password_hash IS NULL
                AND p.full_name = 'Carla Navarro' AND p.created_by = :'admin'
           FROM users u JOIN cities c ON c.city_id = u.city_id
           JOIN personnel_profiles p ON p.user_id = u.user_id
          WHERE u.email = 'c.navarro@example.com')
    AND (SELECT a.raw_app_meta_data ->> 'role' = 'authorized_officer' AND a.encrypted_password = ''
                AND a.email_confirmed_at IS NOT NULL
           FROM auth.users a WHERE a.email = 'c.navarro@example.com')
    AND EXISTS (SELECT 1 FROM auth.identities i JOIN auth.users a ON a.id = i.user_id
                 WHERE a.email = 'c.navarro@example.com' AND i.provider = 'email'),
    :'added');
SELECT pg_temp.ok('the new officer appears in the list and the count',
    EXISTS (SELECT 1 FROM jsonb_array_elements(
        pg_temp.val_as('authenticated', :'admin', 'SELECT admin_officer_list()::text')::jsonb) e
         WHERE e ->> 'email' = 'c.navarro@example.com' AND e ->> 'city' = 'Taguig City')
    AND (pg_temp.val_as('authenticated', :'admin', 'SELECT admin_dashboard()::text')::jsonb
            ->> 'authorized_officers')::int = (SELECT count(*) FROM users WHERE role = 'authorized_officer'));

-- ---------------------------------------------------------------------
-- The session ends after 15 minutes
-- ---------------------------------------------------------------------
UPDATE user_sessions SET created_at = now() - INTERVAL '16 minutes', expires_at = now() - INTERVAL '1 minute'
 WHERE user_id = :'admin' AND ended_at IS NULL;
SELECT pg_temp.ok('after the session ends, every Admin function says the session expired',
    pg_temp.val_as('authenticated', :'admin', 'SELECT admin_account()::text') LIKE 'error:28000:%'
    AND pg_temp.val_as('authenticated', :'admin', 'SELECT admin_second_screening_queue()::text') LIKE 'error:28000:%'
    AND pg_temp.val_as('authenticated', :'admin',
        $q$SELECT admin_add_officer('Mia Lopez', 'm.lopez@example.com', '09170000011', 'Manila')::text$q$)
        LIKE 'error:28000:%');

-- ---------------------------------------------------------------------
-- Functions are open only to signed-in people; helpers to no one
-- ---------------------------------------------------------------------
SELECT pg_temp.ok('the Admin functions need a signed-in person; the helpers cannot be called',
    has_function_privilege('authenticated', 'admin_dashboard()', 'EXECUTE')
    AND has_function_privilege('authenticated', 'admin_add_officer(text, text, text, text)', 'EXECUTE')
    AND NOT has_function_privilege('anon', 'admin_dashboard()', 'EXECUTE')
    AND NOT has_function_privilege('anon', 'admin_suspend_account(uuid, text, text)', 'EXECUTE')
    AND NOT has_function_privilege('anon', 'admin_add_officer(text, text, text, text)', 'EXECUTE')
    AND NOT has_function_privilege('authenticated', 'fn_require_admin_session()', 'EXECUTE')
    AND NOT has_function_privilege('authenticated', 'fn_admin_user(uuid)', 'EXECUTE'));

SELECT format('%s  %s%s', CASE WHEN ok THEN 'PASS' ELSE 'FAIL' END, name,
              COALESCE('  (' || detail || ')', '')) AS result
  FROM results ORDER BY n;
SELECT format('%s passed, %s failed', count(*) FILTER (WHERE ok), count(*) FILTER (WHERE NOT ok)) AS summary
  FROM results;
