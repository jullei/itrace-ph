-- Slot 4 Profile and Settings on Supabase: Personal Information,
-- Notification Preferences, the 15-minute session and Change Password's
-- "used before" check. Runs after 10_ to 50_: uses Officer One from 20_ and
-- the suspended account from 10_. Adds one Reporting User, Carla Reyes.
-- Sample data only.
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

-- The Personal Information call with the values of Figma 4.14, changed by
-- the named arguments.
CREATE FUNCTION pg_temp.save_sql(
    p_first TEXT DEFAULT 'Carla', p_middle TEXT DEFAULT '', p_surname TEXT DEFAULT 'Reyes',
    p_city TEXT DEFAULT 'Makati City', p_birth TEXT DEFAULT '1992-03-09', p_sex TEXT DEFAULT 'Female')
RETURNS TEXT LANGUAGE sql AS $$
    SELECT format('SELECT reporting_user_update_profile(%L, %L, %L, %L, %L::date, %L)::text',
                  p_first, p_middle, p_surname, p_city, p_birth, p_sex)
$$;

-- The new Reporting User, registered in Quezon City.
INSERT INTO auth.users (id, email, encrypted_password, raw_user_meta_data)
VALUES ('00000000-0000-0000-0000-000000000105', 'carla.reyes@example.com',
        extensions.crypt('Sample#2026', extensions.gen_salt('bf')),
        '{"first_name":"Carla","surname":"Reyes","birthdate":"1992-03-09","sex":"Female",
          "contact_number":"09170000005","city":"Quezon City","privacy_accepted":true,
          "push_notifications":false,"email_notifications":false}');
UPDATE auth.users SET email_confirmed_at = now() WHERE email = 'carla.reyes@example.com';

SELECT user_id AS carla FROM users WHERE email = 'carla.reyes@example.com' \gset
SELECT user_id AS officer FROM users WHERE email = 'officer.one@example.com' \gset
SELECT user_id AS suspended FROM users WHERE account_status = 'suspended' LIMIT 1 \gset
SELECT city_id AS qc FROM cities WHERE name = 'Quezon City' \gset
SELECT city_id AS makati FROM cities WHERE name = 'Makati City' \gset
SELECT category_id AS shop FROM incident_categories WHERE name = 'Online shopping scam' \gset

-- ---------------------------------------------------------------------
-- Who may save
-- ---------------------------------------------------------------------
SELECT pg_temp.ok('a guest cannot save a profile, a preference or check a password',
    pg_temp.val_as('anon', NULL, pg_temp.save_sql()) LIKE 'error:42501:%'
    AND pg_temp.val_as('anon', NULL, 'SELECT account_set_notification_preferences(TRUE)::text') LIKE 'error:42501:%'
    AND pg_temp.val_as('anon', NULL, $q$SELECT account_password_used_before('Sample#2026')::text$q$) LIKE 'error:42501:%');
SELECT pg_temp.ok('a suspended account cannot save',
    pg_temp.val_as('authenticated', :'suspended', pg_temp.save_sql()) LIKE 'error:42501:%');
SELECT pg_temp.ok('an officer has no Personal Information to save here',
    pg_temp.val_as('authenticated', :'officer', pg_temp.save_sql()) LIKE 'error:42501:%');
SELECT pg_temp.ok('without an open session, saving says the session expired (28000)',
    pg_temp.val_as('authenticated', :'carla', pg_temp.save_sql()) LIKE 'error:28000:%'
    AND pg_temp.val_as('authenticated', :'carla', 'SELECT account_set_notification_preferences(TRUE)::text')
        LIKE 'error:28000:%');

-- Log in: the app opens the 15-minute session.
SELECT pg_temp.val_as('authenticated', :'carla', 'SELECT account_open_backend_session()::text')::jsonb ->> 'token' AS token \gset

-- A draft filed in Quezon City before the city changes.
SELECT pg_temp.val_as('authenticated', :'carla', format($q$SELECT report_save(NULL, %L::jsonb)::text$q$,
    json_build_object('category_id', :shop, 'description', 'Seller kept my payment', 'city_id', :qc)))::jsonb ->> 'report_id' AS draft \gset

-- ---------------------------------------------------------------------
-- Personal Information
-- ---------------------------------------------------------------------
SELECT pg_temp.val_as('authenticated', :'carla', pg_temp.save_sql(
    p_first => '  Carla ', p_middle => 'De la Cruz', p_city => 'Makati City', p_birth => '1992-03-10', p_sex => 'Prefer not to say')) AS saved \gset
SELECT pg_temp.ok('a valid save returns the saved details, trimmed',
    :'saved'::jsonb ->> 'first_name' = 'Carla'
    AND :'saved'::jsonb ->> 'middle_name' = 'De la Cruz'
    AND :'saved'::jsonb ->> 'city' = 'Makati City'
    AND :'saved'::jsonb ->> 'birthdate' = '1992-03-10', :'saved');
SELECT pg_temp.ok('the profile and the account city are updated',
    (SELECT first_name = 'Carla' AND middle_name = 'De la Cruz' AND birthdate = DATE '1992-03-10'
            AND sex = 'Prefer not to say'
       FROM reporting_user_profiles WHERE user_id = :'carla')
    AND (SELECT city_id FROM users WHERE user_id = :'carla') = :makati);
SELECT pg_temp.ok('a report filed before keeps its city',
    (SELECT city_id FROM reports WHERE report_id = :'draft') = :qc);
SELECT pg_temp.ok('email and mobile number are not changed',
    (SELECT email = 'carla.reyes@example.com' AND contact_number = '09170000005'
       FROM users WHERE user_id = :'carla'));
SELECT pg_temp.ok('the log-in answer shows the new name',
    pg_temp.val_as('authenticated', :'carla', 'SELECT account_record_sign_in()::text')::jsonb ->> 'name' = 'Carla Reyes');

SELECT pg_temp.val_as('authenticated', :'carla', pg_temp.save_sql(p_middle => '   ')) AS blank_middle \gset
SELECT pg_temp.ok('a blank middle name is cleared',
    (SELECT middle_name IS NULL FROM reporting_user_profiles WHERE user_id = :'carla'), :'blank_middle');

SELECT pg_temp.ok('the registration rules apply (23514)',
    pg_temp.val_as('authenticated', :'carla', pg_temp.save_sql(p_surname => '  ')) LIKE 'error:23514:All required%'
    AND pg_temp.val_as('authenticated', :'carla', pg_temp.save_sql(p_first => 'Carla2')) LIKE 'error:23514:Names use letters%'
    AND pg_temp.val_as('authenticated', :'carla', pg_temp.save_sql(p_middle => 'D3')) LIKE 'error:23514:Names use letters%'
    AND pg_temp.val_as('authenticated', :'carla', pg_temp.save_sql(p_first => repeat('a', 51))) LIKE 'error:23514:Names are at most%'
    AND pg_temp.val_as('authenticated', :'carla', pg_temp.save_sql(p_sex => 'Other')) LIKE 'error:23514:Unknown sex%'
    AND pg_temp.val_as('authenticated', :'carla', pg_temp.save_sql(p_birth => '1899-12-31')) LIKE 'error:23514:Birthdate must%'
    AND pg_temp.val_as('authenticated', :'carla', pg_temp.save_sql(p_birth => (current_date + 1)::text)) LIKE 'error:23514:Birthdate must%'
    AND pg_temp.val_as('authenticated', :'carla', pg_temp.save_sql(p_birth => (current_date - INTERVAL '17 years')::date::text))
        LIKE 'error:23514:Reporting Users must be at least 18%'
    AND pg_temp.val_as('authenticated', :'carla', pg_temp.save_sql(p_city => 'Cebu City')) LIKE 'error:23514:Unknown city%');
SELECT pg_temp.ok('a refused save changes nothing',
    (SELECT first_name = 'Carla' AND surname = 'Reyes' FROM reporting_user_profiles WHERE user_id = :'carla'));
-- Refused (42501) or no row changed: either way nothing is written.
SELECT pg_temp.ok('the profile cannot be changed directly, only through the function',
    COALESCE(pg_temp.val_as('authenticated', :'carla',
        $q$UPDATE reporting_user_profiles SET first_name = 'X' RETURNING 1$q$), 'none') <> '1'
    AND COALESCE(pg_temp.val_as('authenticated', :'carla',
        $q$UPDATE users SET contact_number = '09999999999' RETURNING 1$q$), 'none') <> '1'
    AND (SELECT first_name FROM reporting_user_profiles WHERE user_id = :'carla') = 'Carla'
    AND (SELECT contact_number FROM users WHERE user_id = :'carla') = '09170000005');

-- ---------------------------------------------------------------------
-- Notification Preferences
-- ---------------------------------------------------------------------
SELECT pg_temp.val_as('authenticated', :'carla', 'SELECT account_set_notification_preferences(p_push => TRUE)::text') AS push_on \gset
SELECT pg_temp.ok('turning push on keeps email as it was',
    :'push_on'::jsonb = '{"push_notifications": true, "email_notifications": false}'::jsonb
    AND (SELECT push_notifications_enabled AND NOT email_notifications_enabled FROM users WHERE user_id = :'carla'),
    :'push_on');
SELECT pg_temp.val_as('authenticated', :'carla', 'SELECT account_set_notification_preferences(p_email => TRUE)::text') AS email_on \gset
SELECT pg_temp.val_as('authenticated', :'carla', 'SELECT account_set_notification_preferences(p_push => FALSE)::text') AS push_off \gset
SELECT pg_temp.ok('each switch is saved on its own',
    :'push_off'::jsonb = '{"push_notifications": false, "email_notifications": true}'::jsonb, :'push_off');

-- ---------------------------------------------------------------------
-- The 15-minute session
-- ---------------------------------------------------------------------
UPDATE user_sessions SET created_at = now() - INTERVAL '16 minutes', expires_at = now() - INTERVAL '1 minute'
 WHERE user_id = :'carla';
SELECT pg_temp.ok('16 minutes after log in, saving says the session expired and changes nothing',
    pg_temp.val_as('authenticated', :'carla', pg_temp.save_sql(p_first => 'Carlota')) LIKE 'error:28000:%'
    AND pg_temp.val_as('authenticated', :'carla', 'SELECT account_set_notification_preferences(TRUE, TRUE)::text') LIKE 'error:28000:%'
    AND (SELECT first_name FROM reporting_user_profiles WHERE user_id = :'carla') = 'Carla'
    AND (SELECT NOT push_notifications_enabled FROM users WHERE user_id = :'carla'));

SELECT pg_temp.val_as('authenticated', :'carla', 'SELECT account_open_backend_session()::text')::jsonb ->> 'token' AS token2 \gset
SELECT pg_temp.ok('after logging in again, saving works again',
    pg_temp.val_as('authenticated', :'carla', pg_temp.save_sql(p_first => 'Carlota')) NOT LIKE 'error:%');
SELECT pg_temp.val_as('authenticated', :'carla', format('SELECT account_close_backend_session(%L)::text', :'token2')) AS closed \gset
SELECT pg_temp.ok('after Log out the session no longer allows saving',
    pg_temp.val_as('authenticated', :'carla', pg_temp.save_sql()) LIKE 'error:28000:%');

-- ---------------------------------------------------------------------
-- Change Password: passwords used before
-- ---------------------------------------------------------------------
SELECT pg_temp.ok('the current password counts as used before',
    pg_temp.val_as('authenticated', :'carla', $q$SELECT account_password_used_before('Sample#2026')::text$q$) = 'true');
UPDATE auth.users SET encrypted_password = extensions.crypt('Changed#2026', extensions.gen_salt('bf'))
 WHERE id = :'carla';
SELECT pg_temp.ok('after a change, the old and the new password count; a new one does not',
    pg_temp.val_as('authenticated', :'carla', $q$SELECT account_password_used_before('Sample#2026')::text$q$) = 'true'
    AND pg_temp.val_as('authenticated', :'carla', $q$SELECT account_password_used_before('Changed#2026')::text$q$) = 'true'
    AND pg_temp.val_as('authenticated', :'carla', $q$SELECT account_password_used_before('Fresh#2027')::text$q$) = 'false'
    AND pg_temp.val_as('authenticated', :'carla', $q$SELECT account_password_used_before('')::text$q$) = 'false');
SELECT pg_temp.ok('one account''s passwords say nothing about another''s',
    pg_temp.val_as('authenticated', :'officer', $q$SELECT account_password_used_before('Changed#2026')::text$q$) = 'false');

-- ---------------------------------------------------------------------
-- Functions are open only to signed-in people; helpers to no one
-- ---------------------------------------------------------------------
SELECT pg_temp.ok('only the three functions are callable, and only when signed in',
    has_function_privilege('authenticated', 'reporting_user_update_profile(text, text, text, text, date, text)', 'EXECUTE')
    AND has_function_privilege('authenticated', 'account_set_notification_preferences(boolean, boolean)', 'EXECUTE')
    AND has_function_privilege('authenticated', 'account_password_used_before(text)', 'EXECUTE')
    AND NOT has_function_privilege('anon', 'reporting_user_update_profile(text, text, text, text, date, text)', 'EXECUTE')
    AND NOT has_function_privilege('anon', 'account_password_used_before(text)', 'EXECUTE')
    AND NOT has_function_privilege('authenticated', 'fn_session_active()', 'EXECUTE')
    AND NOT has_function_privilege('authenticated', 'fn_require_reporting_user_session()', 'EXECUTE'));

SELECT format('%s  %s%s', CASE WHEN ok THEN 'PASS' ELSE 'FAIL' END, name,
              COALESCE('  (' || detail || ')', '')) AS result
  FROM results ORDER BY n;
SELECT format('%s passed, %s failed', count(*) FILTER (WHERE ok), count(*) FILTER (WHERE NOT ok)) AS summary
  FROM results;
