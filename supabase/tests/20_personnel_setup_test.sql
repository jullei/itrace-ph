-- Setting up the Admin and Authorized Officers (setup_personnel_account).
-- Runs after 10_slot1_accounts_test.sql, which already created the Admin
-- admin@example.com. Sample data only.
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

-- Runs p_sql as the owner; returns 'ok' or the error message.
CREATE FUNCTION pg_temp.try_msg(p_sql TEXT) RETURNS TEXT
LANGUAGE plpgsql AS $$
BEGIN
    EXECUTE p_sql;
    RETURN 'ok';
EXCEPTION WHEN OTHERS THEN
    RETURN SQLERRM;
END $$;

SELECT pg_temp.ok('only one Admin',
    pg_temp.try_msg($q$SELECT setup_personnel_account('admin', 'second.admin@example.com', 'Sample#2026', 'Second Admin')$q$)
        = 'The Admin account already exists');
SELECT pg_temp.ok('the role must be a personnel role',
    pg_temp.try_msg($q$SELECT setup_personnel_account('reporting_user', 'x@example.com', 'Sample#2026', 'X')$q$)
        = 'Role must be admin or authorized_officer');
SELECT pg_temp.ok('the password follows the app''s rules',
    pg_temp.try_msg($q$SELECT setup_personnel_account('authorized_officer', 'o1@example.com', 'short1!', 'Officer One', '09170000001', 'Quezon City')$q$)
        LIKE 'The password needs%'
    AND pg_temp.try_msg($q$SELECT setup_personnel_account('authorized_officer', 'o1@example.com', 'NoNumber!', 'Officer One', '09170000001', 'Quezon City')$q$)
        LIKE 'The password needs%'
    AND pg_temp.try_msg($q$SELECT setup_personnel_account('authorized_officer', 'o1@example.com', 'NoSpecial1', 'Officer One', '09170000001', 'Quezon City')$q$)
        LIKE 'The password needs%');
SELECT pg_temp.ok('an officer needs an 11-digit mobile number and a known city',
    pg_temp.try_msg($q$SELECT setup_personnel_account('authorized_officer', 'o1@example.com', 'Sample#2026', 'Officer One', '0917', 'Quezon City')$q$)
        = 'Officer mobile number must be exactly 11 digits'
    AND pg_temp.try_msg($q$SELECT setup_personnel_account('authorized_officer', 'o1@example.com', 'Sample#2026', 'Officer One', '09170000001', 'Atlantis')$q$)
        = 'Unknown city or municipality');
SELECT pg_temp.ok('an email that already has an account is refused',
    pg_temp.try_msg($q$SELECT setup_personnel_account('authorized_officer', ' ADMIN@example.com ', 'Sample#2026', 'Officer One', '09170000001', 'Quezon City')$q$)
        = 'This email already has an account');

SELECT setup_personnel_account('authorized_officer', 'Officer.One@Example.com', 'Sample#2026',
                               '  Officer One ', '09170000001', 'Quezon City') IS NOT NULL AS created \gset
SELECT pg_temp.ok('officer created: Auth user, sign-in identity, account and profile',
    :'created'::boolean
    AND (SELECT count(*) FROM auth.users a JOIN auth.identities i ON i.user_id = a.id
          WHERE a.email = 'officer.one@example.com' AND i.provider = 'email'
            AND a.raw_app_meta_data ->> 'role' = 'authorized_officer'
            AND a.email_confirmed_at IS NOT NULL AND a.confirmation_token = '') = 1
    AND (SELECT count(*) FROM users u JOIN personnel_profiles p USING (user_id) JOIN cities c ON c.city_id = u.city_id
          WHERE u.email = 'officer.one@example.com' AND u.role = 'authorized_officer'
            AND c.name = 'Quezon City' AND p.full_name = 'Officer One'
            AND p.created_by = (SELECT user_id FROM users WHERE role = 'admin')) = 1);
SELECT pg_temp.ok('the password is stored as a bcrypt hash that checks out',
    (SELECT encrypted_password = extensions.crypt('Sample#2026', encrypted_password)
       FROM auth.users WHERE email = 'officer.one@example.com')
    AND (SELECT password_hash FROM users WHERE email = 'officer.one@example.com')
        = (SELECT encrypted_password FROM auth.users WHERE email = 'officer.one@example.com')
    AND (SELECT count(*) FROM password_history h JOIN users u USING (user_id)
          WHERE u.email = 'officer.one@example.com') = 1);

SELECT user_id AS officer_id FROM users WHERE email = 'officer.one@example.com' \gset
SELECT pg_temp.ok('the officer signs in with the officer role',
    pg_temp.try_as('authenticated', :'officer_id', $q$SELECT account_record_sign_in()$q$) = 'ok');
SET ROLE authenticated;
SELECT set_config('request.jwt.claims', json_build_object('sub', :'officer_id')::text, FALSE);
SELECT account_record_sign_in() ->> 'role' AS signed_in_role \gset
SELECT account_record_sign_in() ->> 'name' AS signed_in_name \gset
SELECT count(*) AS own_profile FROM personnel_profiles \gset
RESET ROLE;
SELECT set_config('request.jwt.claims', '', FALSE);
SELECT pg_temp.ok('sign-in answers authorized_officer, and the officer reads their own profile',
    :'signed_in_role' = 'authorized_officer' AND :'own_profile' = 1);
SELECT pg_temp.ok('the officer is greeted by the name the Admin entered',
    :'signed_in_name' = 'Officer One');

SELECT pg_temp.ok('the app cannot create personnel accounts',
    pg_temp.try_as('anon', NULL,
        $q$SELECT setup_personnel_account('admin', 'x@example.com', 'Sample#2026', 'X')$q$) = '42501'
    AND pg_temp.try_as('authenticated', :'officer_id',
        $q$SELECT setup_personnel_account('authorized_officer', 'y@example.com', 'Sample#2026', 'Y', '09170000002', 'Manila')$q$) = '42501');

SELECT format('%s  %s%s', CASE WHEN ok THEN 'PASS' ELSE 'FAIL' END, name,
              COALESCE('  (' || detail || ')', '')) AS result
  FROM results ORDER BY n;
SELECT format('%s passed, %s failed', count(*) FILTER (WHERE ok), count(*) FILTER (WHERE NOT ok)) AS summary
  FROM results;
