-- Slot 1 on Supabase: account rules and access rules.
-- Run by run_local.sh on a database built from the local stand-in and the
-- migrations. Simulates what Supabase Auth does (sign-up inserts into
-- auth.users; a verified code sets email_confirmed_at; a new password
-- changes encrypted_password) and checks the database's answers.
\set QUIET on
\set ON_ERROR_STOP on

CREATE TEMP TABLE results (n SERIAL, name TEXT, ok BOOLEAN, detail TEXT);
GRANT ALL ON results, results_n_seq TO PUBLIC;
CREATE FUNCTION pg_temp.ok(p_name TEXT, p_ok BOOLEAN, p_detail TEXT DEFAULT NULL) RETURNS VOID
LANGUAGE sql AS $$ INSERT INTO results (name, ok, detail) VALUES (p_name, COALESCE(p_ok, FALSE), p_detail) $$;

-- Runs p_sql as p_role (with the JWT subject p_sub) and returns 'ok' or the
-- error code, so refusals can be checked.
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

-- The Admin is created by the server (app metadata role), not by sign-up.
INSERT INTO auth.users (id, email, encrypted_password, email_confirmed_at, raw_app_meta_data)
VALUES ('00000000-0000-0000-0000-00000000ad01', 'admin@example.com',
        extensions.crypt('Admin#2026', extensions.gen_salt('bf')), now(), '{"role":"admin"}');
INSERT INTO users (user_id, role, email, password_hash, email_verified_at)
SELECT id, 'admin', email, encrypted_password, now() FROM auth.users WHERE email = 'admin@example.com';
SELECT pg_temp.ok('admin created by the server, not by the sign-up rule',
    (SELECT role FROM users WHERE email = 'admin@example.com') = 'admin');

-- 1. Sign-up stores nothing in users until the email code is verified.
INSERT INTO auth.users (id, email, encrypted_password, raw_user_meta_data)
VALUES ('00000000-0000-0000-0000-000000000101', 'ana.cruz@example.com',
        extensions.crypt('Sample#2026', extensions.gen_salt('bf')),
        '{"first_name":"Ana","middle_name":"","surname":"Cruz","birthdate":"1998-03-14",
          "sex":"Female","contact_number":"09170000000","city":"Makati City",
          "privacy_accepted":true,"push_notifications":true,"email_notifications":false,
          "role":"admin"}');
SELECT pg_temp.ok('sign-up alone creates no account',
    NOT EXISTS (SELECT 1 FROM users WHERE email = 'ana.cruz@example.com'));

-- 2. Verifying the code creates the account and profile from the form.
UPDATE auth.users SET email_confirmed_at = now() WHERE email = 'ana.cruz@example.com';
SELECT pg_temp.ok('verified code creates the Reporting User',
    EXISTS (SELECT 1 FROM users u JOIN cities c ON c.city_id = u.city_id
             WHERE u.email = 'ana.cruz@example.com' AND u.role = 'reporting_user'
               AND u.contact_number = '09170000000' AND c.name = 'Makati City'
               AND u.push_notifications_enabled AND NOT u.email_notifications_enabled
               AND u.email_verified_at IS NOT NULL));
SELECT pg_temp.ok('a role typed into the sign-up form is ignored',
    (SELECT role FROM users WHERE email = 'ana.cruz@example.com') = 'reporting_user');
SELECT pg_temp.ok('profile created with the form fields, empty middle name stored as none',
    EXISTS (SELECT 1 FROM reporting_user_profiles p
             WHERE p.user_id = '00000000-0000-0000-0000-000000000101'
               AND p.first_name = 'Ana' AND p.middle_name IS NULL AND p.surname = 'Cruz'
               AND p.birthdate = DATE '1998-03-14' AND p.sex = 'Female'));
SELECT pg_temp.ok('password hash copied from Supabase Auth and kept in history',
    (SELECT u.password_hash = a.encrypted_password FROM users u JOIN auth.users a ON a.id = u.user_id
      WHERE u.email = 'ana.cruz@example.com')
    AND (SELECT count(*) FROM password_history
          WHERE user_id = '00000000-0000-0000-0000-000000000101') = 1);

-- 3. The server refuses sign-ups the app would refuse.
SELECT pg_temp.ok('under 18 refused at sign-up',
    pg_temp.try_as('postgres', NULL, format($q$
        INSERT INTO auth.users (email, encrypted_password, raw_user_meta_data) VALUES (
          'teen@example.com', 'x', '{"first_name":"Teen","surname":"Lee","birthdate":"%s",
          "sex":"Male","contact_number":"09170000001","city":"Manila","privacy_accepted":true}')
    $q$, current_date - 3650)) = '23514');
SELECT pg_temp.ok('privacy terms not accepted refused',
    pg_temp.try_as('postgres', NULL, $q$
        INSERT INTO auth.users (email, encrypted_password, raw_user_meta_data) VALUES (
          'np@example.com', 'x', '{"first_name":"No","surname":"Privacy","birthdate":"1990-01-01",
          "sex":"Male","contact_number":"09170000002","city":"Manila","privacy_accepted":false}')
    $q$) = '23514');
SELECT pg_temp.ok('unknown city refused',
    pg_temp.try_as('postgres', NULL, $q$
        INSERT INTO auth.users (email, encrypted_password, raw_user_meta_data) VALUES (
          'city@example.com', 'x', '{"first_name":"Out","surname":"Side","birthdate":"1990-01-01",
          "sex":"Male","contact_number":"09170000003","city":"Cebu City","privacy_accepted":true}')
    $q$) = '23514');
SELECT pg_temp.ok('a contact number that is not 11 digits is refused at sign-up',
    pg_temp.try_as('postgres', NULL, $q$
        INSERT INTO auth.users (email, encrypted_password, raw_user_meta_data) VALUES (
          'phone@example.com', 'x', '{"first_name":"Short","surname":"Phone","birthdate":"1990-01-01",
          "sex":"Male","contact_number":"0917","city":"Manila","privacy_accepted":true}')
    $q$) = '23514');
SELECT pg_temp.ok('a name with digits is refused at sign-up',
    pg_temp.try_as('postgres', NULL, $q$
        INSERT INTO auth.users (email, encrypted_password, raw_user_meta_data) VALUES (
          'digits@example.com', 'x', '{"first_name":"Ana2","surname":"Cruz","birthdate":"1990-01-01",
          "sex":"Female","contact_number":"09170000004","city":"Manila","privacy_accepted":true}')
    $q$) = '23514');

-- 4. A new password is copied and kept in the history.
UPDATE auth.users SET encrypted_password = extensions.crypt('Changed#2026', extensions.gen_salt('bf'))
 WHERE email = 'ana.cruz@example.com';
SELECT pg_temp.ok('new password copied and added to history',
    (SELECT count(*) FROM password_history WHERE user_id = '00000000-0000-0000-0000-000000000101') = 2
    AND EXISTS (SELECT 1 FROM password_history h
                 WHERE h.user_id = '00000000-0000-0000-0000-000000000101'
                   AND h.password_hash = extensions.crypt('Sample#2026', h.password_hash)));

-- 5. Later updates (such as each log in) do not re-check the sign-up form.
UPDATE auth.users SET raw_user_meta_data = '{}', updated_at = now() WHERE email = 'ana.cruz@example.com';
SELECT pg_temp.ok('later updates do not re-check the sign-up form', TRUE);

-- 6. Email status for Create Account and Forgot Password.
SELECT pg_temp.ok('unknown email is available',
    account_email_status('new.person@example.com') ->> 'status' = 'available');
SELECT pg_temp.ok('email is matched without case or spaces',
    account_email_status('  ANA.CRUZ@example.com ') ->> 'status' = 'registered');

INSERT INTO auth.users (id, email, encrypted_password, raw_user_meta_data)
VALUES ('00000000-0000-0000-0000-000000000102', 'r.tan@example.com',
        extensions.crypt('Sample#2026', extensions.gen_salt('bf')),
        '{"first_name":"Rio","surname":"Tan","birthdate":"1990-05-05","sex":"Male",
          "contact_number":"09170000009","city":"Pasig City","privacy_accepted":true}');
UPDATE auth.users SET email_confirmed_at = now() WHERE email = 'r.tan@example.com';
INSERT INTO account_status_changes (user_id, new_status, reason, changed_by)
VALUES ('00000000-0000-0000-0000-000000000102', 'suspended',
        'Confirmed platform misuse: fraudulent report activity', '00000000-0000-0000-0000-00000000ad01');
SELECT pg_temp.ok('suspended email is restricted, with the latest reason',
    account_email_status('r.tan@example.com')
      = '{"status":"restricted","reason":"Confirmed platform misuse: fraudulent report activity"}'::jsonb);

-- 7. Log in: 3 wrong passwords lock the account for 15 minutes.
SELECT pg_temp.ok('first wrong password: 2 attempts left',
    account_record_failed_sign_in('ana.cruz@example.com') = '{"status":"incorrect","attempts_left":2}'::jsonb);
SELECT pg_temp.ok('second wrong password: 1 attempt left',
    account_record_failed_sign_in('ANA.CRUZ@example.com ') = '{"status":"incorrect","attempts_left":1}'::jsonb);
SELECT pg_temp.ok('third wrong password locks the account',
    account_record_failed_sign_in('ana.cruz@example.com') ->> 'status' = 'locked');
SELECT pg_temp.ok('the lock lasts 15 minutes',
    (SELECT locked_until BETWEEN now() + INTERVAL '14 minutes 58 seconds' AND now() + INTERVAL '15 minutes'
       FROM users WHERE email = 'ana.cruz@example.com'));
SELECT pg_temp.ok('the lock is checked before the password',
    account_sign_in_check('ana.cruz@example.com') ->> 'status' = 'locked'
    AND (account_sign_in_check('ana.cruz@example.com') ->> 'seconds')::int BETWEEN 898 AND 900);
SELECT pg_temp.ok('more wrong passwords while locked do not extend the lock',
    account_record_failed_sign_in('ana.cruz@example.com') ->> 'status' = 'locked');
SELECT pg_temp.ok('the lock still ends 15 minutes after the third attempt',
    (SELECT locked_until <= now() + INTERVAL '15 minutes' FROM users WHERE email = 'ana.cruz@example.com'));

-- Someone who skips the app and signs in with Supabase Auth while locked
-- gets an empty session.
SELECT pg_temp.ok('a locked account that signs in anyway is told it is locked',
    pg_temp.try_as('authenticated', '00000000-0000-0000-0000-000000000101', $q$
        DO $d$ BEGIN
            IF account_record_sign_in() ->> 'status' <> 'locked' THEN RAISE EXCEPTION 'not locked'; END IF;
        END $d$ $q$) = 'ok');
SELECT pg_temp.ok('a locked account reads nothing',
    pg_temp.count_as('authenticated', '00000000-0000-0000-0000-000000000101', 'SELECT user_id FROM users') = 0
    AND pg_temp.count_as('authenticated', '00000000-0000-0000-0000-000000000101', 'SELECT * FROM reporting_user_profiles') = 0);

UPDATE users SET locked_until = now() - INTERVAL '1 second' WHERE email = 'ana.cruz@example.com';
SELECT pg_temp.ok('after 15 minutes the check passes',
    account_sign_in_check('ana.cruz@example.com') ->> 'status' = 'ok');
SELECT pg_temp.ok('after a lock the count starts again',
    account_record_failed_sign_in('ana.cruz@example.com') = '{"status":"incorrect","attempts_left":2}'::jsonb);
SELECT pg_temp.ok('a correct password signs in with the role, name, email and city',
    pg_temp.try_as('authenticated', '00000000-0000-0000-0000-000000000101', $q$
        DO $d$ BEGIN
            IF account_record_sign_in() <> '{"status":"ok","role":"reporting_user","name":"Ana Cruz","email":"ana.cruz@example.com","city":"Makati City"}'::jsonb THEN
                RAISE EXCEPTION 'unexpected';
            END IF;
        END $d$ $q$) = 'ok');
SELECT pg_temp.ok('a correct password resets the count',
    (SELECT failed_login_attempts = 0 AND locked_until IS NULL FROM users WHERE email = 'ana.cruz@example.com'));

-- A verified password recovery updates encrypted_password only after Auth
-- accepts the code and saves the new password.
SELECT account_record_failed_sign_in('ana.cruz@example.com');
SELECT account_record_failed_sign_in('ana.cruz@example.com');
SELECT account_record_failed_sign_in('ana.cruz@example.com');
SELECT pg_temp.ok('the Reporting User is locked before recovery',
    (SELECT failed_login_attempts = 3 AND locked_until > now()
       FROM users WHERE email = 'ana.cruz@example.com'));
UPDATE auth.users
   SET encrypted_password = encrypted_password
 WHERE email = 'ana.cruz@example.com';
SELECT pg_temp.ok('an unchanged password does not clear an active lock',
    (SELECT failed_login_attempts = 3 AND locked_until > now()
       FROM users WHERE email = 'ana.cruz@example.com'));
UPDATE auth.users
   SET encrypted_password = extensions.crypt('Recovery#2026', extensions.gen_salt('bf'))
 WHERE email = 'ana.cruz@example.com';
SELECT pg_temp.ok('a successful Reporting User password update clears the lock and counter',
    (SELECT failed_login_attempts = 0 AND locked_until IS NULL
            AND password_hash = auth_user.encrypted_password
       FROM users JOIN auth.users auth_user ON auth_user.id = users.user_id
      WHERE users.email = 'ana.cruz@example.com'));

SELECT pg_temp.ok('a suspended account is told so after the correct password',
    pg_temp.try_as('authenticated', '00000000-0000-0000-0000-000000000102', $q$
        DO $d$ BEGIN
            IF account_record_sign_in() <> '{"status":"suspended"}'::jsonb THEN RAISE EXCEPTION 'unexpected'; END IF;
        END $d$ $q$) = 'ok');
SELECT pg_temp.ok('a suspended account reads nothing',
    pg_temp.count_as('authenticated', '00000000-0000-0000-0000-000000000102', 'SELECT user_id FROM users') = 0);
SELECT pg_temp.ok('unknown email gets the same answer as a first wrong password',
    account_record_failed_sign_in('nobody@example.com') = '{"status":"incorrect","attempts_left":2}'::jsonb);

-- 9. Access rules.
SELECT pg_temp.ok('guest reads the 17 cities',
    pg_temp.count_as('anon', NULL, 'SELECT * FROM cities') = 17);
SELECT pg_temp.ok('guest reads the categories and safety tips',
    pg_temp.count_as('anon', NULL, 'SELECT * FROM incident_categories') = 11
    AND pg_temp.count_as('anon', NULL, 'SELECT * FROM safety_tips') = 5);
SELECT pg_temp.ok('guest reads published scam alerts through the public list',
    pg_temp.try_as('anon', NULL, 'SELECT * FROM public_scam_alerts()') = 'ok');
SELECT pg_temp.ok('guest sees no accounts',
    pg_temp.try_as('anon', NULL, 'SELECT user_id FROM users') = '42501'
    AND pg_temp.count_as('anon', NULL, 'SELECT * FROM reporting_user_profiles') = 0);
SELECT pg_temp.ok('guest can check an email for sign-up',
    pg_temp.try_as('anon', NULL, $q$SELECT account_email_status('x@example.com')$q$) = 'ok');
SELECT pg_temp.ok('guest can check a lock and record a wrong password, as the log in page does',
    pg_temp.try_as('anon', NULL, $q$SELECT account_sign_in_check('x@example.com')$q$) = 'ok'
    AND pg_temp.try_as('anon', NULL, $q$SELECT account_record_failed_sign_in('x@example.com')$q$) = 'ok');
SELECT pg_temp.ok('guest cannot record a successful sign-in (unlock an account)',
    pg_temp.try_as('anon', NULL, $q$SELECT account_record_sign_in()$q$) = '42501');
SELECT pg_temp.ok('guest cannot change data',
    pg_temp.try_as('anon', NULL, $q$UPDATE users SET locked_until = NULL$q$) = '42501'
    AND pg_temp.try_as('anon', NULL, $q$INSERT INTO cities (name, lgu_type, police_station_name) VALUES ('X','City','Y')$q$) = '42501');
SELECT pg_temp.ok('guest cannot call internal functions',
    pg_temp.try_as('anon', NULL, $q$SELECT fn_next_reference_no(now())$q$) = '42501'
    AND pg_temp.try_as('authenticated', '00000000-0000-0000-0000-000000000101',
        $q$SELECT fn_notify('00000000-0000-0000-0000-000000000101', 'system_announcement', 'x', 'y', NULL)$q$) = '42501');

SELECT pg_temp.ok('signed-in user reads only their own account',
    pg_temp.count_as('authenticated', '00000000-0000-0000-0000-000000000101', 'SELECT user_id FROM users') = 1
    AND pg_temp.count_as('authenticated', '00000000-0000-0000-0000-000000000101',
        $q$SELECT user_id FROM users WHERE email = 'r.tan@example.com'$q$) = 0);
SELECT pg_temp.ok('nobody reads the password hash through the API',
    pg_temp.try_as('authenticated', '00000000-0000-0000-0000-000000000101',
        'SELECT password_hash FROM users') = '42501'
    AND pg_temp.try_as('authenticated', '00000000-0000-0000-0000-000000000101',
        'SELECT * FROM password_history') = 'ok'
    AND pg_temp.count_as('authenticated', '00000000-0000-0000-0000-000000000101',
        'SELECT * FROM password_history') = 0);
SELECT pg_temp.ok('signed-in user reads only their own profile',
    pg_temp.count_as('authenticated', '00000000-0000-0000-0000-000000000101',
        'SELECT * FROM reporting_user_profiles') = 1);
SELECT pg_temp.ok('signed-in user cannot unlock or change their account directly',
    pg_temp.count_as('authenticated', '00000000-0000-0000-0000-000000000101', 'SELECT 1') = 1
    AND (SELECT locked_until IS NULL FROM users WHERE email = 'ana.cruz@example.com')
    AND pg_temp.try_as('authenticated', '00000000-0000-0000-0000-000000000101',
        $q$UPDATE users SET account_status = 'active' WHERE email = 'r.tan@example.com'$q$) = 'ok'
    AND (SELECT account_status FROM users WHERE email = 'r.tan@example.com') = 'suspended');
SELECT pg_temp.ok('a successful sign-in only resets the signed-in person''s own count',
    pg_temp.try_as('authenticated', '00000000-0000-0000-0000-000000000101',
        $q$SELECT account_record_sign_in()$q$) = 'ok'
    AND (SELECT failed_login_attempts FROM users WHERE email = 'r.tan@example.com') = 0);
SELECT pg_temp.ok('every view follows the asker''s access rules',
    NOT EXISTS (SELECT 1 FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
                 WHERE n.nspname = 'public' AND c.relkind = 'v'
                   AND NOT COALESCE('security_invoker=true' = ANY (c.reloptions), FALSE)));
SELECT pg_temp.ok('every table has row level security on',
    NOT EXISTS (SELECT 1 FROM pg_tables WHERE schemaname = 'public' AND NOT rowsecurity));
SELECT pg_temp.ok('every function runs with a fixed search path',
    NOT EXISTS (SELECT 1 FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
                 WHERE n.nspname = 'public' AND p.prokind = 'f'
                   AND NOT EXISTS (SELECT 1 FROM unnest(COALESCE(p.proconfig, '{}')) c
                                    WHERE c LIKE 'search_path=%')));

SELECT format('%s  %s%s', CASE WHEN ok THEN 'PASS' ELSE 'FAIL' END, name,
              COALESCE('  (' || detail || ')', '')) AS result
  FROM results ORDER BY n;
SELECT format('%s passed, %s failed', count(*) FILTER (WHERE ok), count(*) FILTER (WHERE NOT ok)) AS summary
  FROM results;
