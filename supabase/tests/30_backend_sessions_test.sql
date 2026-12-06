-- Sessions for the backend API (account_open_backend_session and
-- account_close_backend_session). Runs after 10_ and 20_: uses Ana Cruz
-- (Reporting User), the locked and suspended accounts from 10_, and the
-- officer from 20_. Sample data only.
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

-- Runs account_open_backend_session() as the signed-in p_sub; returns the
-- token, or the error code prefixed with "error:".
CREATE FUNCTION pg_temp.open_as(p_sub TEXT) RETURNS TEXT
LANGUAGE plpgsql AS $$
DECLARE v TEXT;
BEGIN
    PERFORM set_config('request.jwt.claims', json_build_object('sub', p_sub)::text, TRUE);
    SET LOCAL ROLE authenticated;
    BEGIN
        v := account_open_backend_session() ->> 'token';
    EXCEPTION WHEN OTHERS THEN
        v := 'error:' || SQLSTATE;
    END;
    RESET ROLE;
    PERFORM set_config('request.jwt.claims', '', TRUE);
    RETURN v;
END $$;

-- What the backend's requireOfficer does with a token: the active,
-- unexpired session's account, or nothing.
CREATE FUNCTION pg_temp.backend_finds(p_token TEXT) RETURNS TEXT
LANGUAGE sql AS $$
    SELECT u.role FROM user_sessions s JOIN users u ON u.user_id = s.user_id
     WHERE s.token_hash = encode(sha256(convert_to(p_token, 'UTF8')), 'hex')
       AND s.ended_at IS NULL AND s.expires_at > now()
$$;

SELECT user_id AS ana FROM users WHERE email = 'ana.cruz@example.com' \gset
SELECT user_id AS officer FROM users WHERE email = 'officer.one@example.com' \gset
SELECT pg_temp.open_as(:'officer') AS officer_token \gset
SELECT pg_temp.open_as(:'ana') AS ana_token \gset

SELECT pg_temp.ok('a signed-in officer gets a token the backend recognizes as an officer',
    :'officer_token' NOT LIKE 'error:%' AND char_length(:'officer_token') = 64
    AND pg_temp.backend_finds(:'officer_token') = 'authorized_officer');
SELECT pg_temp.ok('a Reporting User gets one too, for the other slots'' API',
    pg_temp.backend_finds(:'ana_token') = 'reporting_user');
SELECT pg_temp.ok('only the hash is stored, never the token',
    NOT EXISTS (SELECT 1 FROM user_sessions WHERE token_hash IN (:'officer_token', :'ana_token')));
SELECT pg_temp.ok('the session lasts 15 minutes from log in',
    (SELECT expires_at - created_at FROM user_sessions
      WHERE token_hash = encode(sha256(convert_to(:'officer_token', 'UTF8')), 'hex')) = INTERVAL '15 minutes');
SELECT pg_temp.ok('each log in gets its own token',
    pg_temp.open_as(:'officer') <> :'officer_token');

SELECT pg_temp.ok('a guest cannot open a session',
    pg_temp.try_as('anon', NULL, 'SELECT account_open_backend_session()') = '42501');
SELECT user_id AS suspended FROM users WHERE account_status = 'suspended' LIMIT 1 \gset
SELECT pg_temp.ok('a suspended account cannot open a session',
    pg_temp.open_as(:'suspended') = 'error:42501');

SELECT pg_temp.ok('someone else cannot end my session',
    pg_temp.try_as('authenticated', :'ana',
        format('SELECT account_close_backend_session(%L)', :'officer_token')) = 'ok'
    AND pg_temp.backend_finds(:'officer_token') = 'authorized_officer');
SELECT pg_temp.ok('Log out ends the session, and the backend no longer accepts it',
    pg_temp.try_as('authenticated', :'officer',
        format('SELECT account_close_backend_session(%L)', :'officer_token')) = 'ok'
    AND pg_temp.backend_finds(:'officer_token') IS NULL);
SELECT pg_temp.ok('an unknown token gives nothing',
    pg_temp.backend_finds('not-a-real-token') IS NULL);

SELECT format('%s  %s%s', CASE WHEN ok THEN 'PASS' ELSE 'FAIL' END, name,
              COALESCE('  (' || detail || ')', '')) AS result
  FROM results ORDER BY n;
SELECT format('%s passed, %s failed', count(*) FILTER (WHERE ok), count(*) FILTER (WHERE NOT ok)) AS summary
  FROM results;
