-- Log-in lockout for emails that have no account (Final Paper 3.3.1;
-- Figma 1.2.4 and 1.2.5).
--
-- The paper counts every unsuccessful log in with incorrect credentials,
-- so a wrong email counts the same as a wrong password. Until now an email
-- with no account always answered "2 attempts left" and never locked, which
-- also showed which emails are registered. Now such an email follows the
-- same rule as an account: the 1st and 2nd failures show the attempts left,
-- the 3rd locks that email for 15 minutes, and the app shows the remaining
-- time.
--
-- * unregistered_login_attempts: one row per email that has no account and
--   was used in a failed log in. Closed to the app (no data rules); only the
--   two functions below use it.
-- * account_sign_in_check, account_record_failed_sign_in: the same answers
--   as before for accounts; for an email with no account they now use the
--   table. The app is unchanged: it already shows what these functions
--   answer.

CREATE TABLE unregistered_login_attempts (
    email           VARCHAR(254) NOT NULL,
    failed_attempts SMALLINT     NOT NULL DEFAULT 0,
    locked_until    TIMESTAMPTZ,
    last_attempt_at TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_unregistered_login_attempts PRIMARY KEY (email),
    CONSTRAINT ck_ula_email CHECK (email = lower(btrim(email)) AND email <> ''),
    CONSTRAINT ck_ula_failed_attempts CHECK (failed_attempts BETWEEN 0 AND 3)
);
COMMENT ON TABLE unregistered_login_attempts IS 'Failed log-in attempts with an email that has no account, so a wrong email locks after 3 attempts like a wrong password (Final Paper 3.3.1). Used only by account_sign_in_check and account_record_failed_sign_in.';
COMMENT ON COLUMN unregistered_login_attempts.email IS 'The email typed at Log In, in lower case. No account uses it.';
COMMENT ON COLUMN unregistered_login_attempts.failed_attempts IS 'Consecutive failed attempts with this email (0 to 3). Starts again after a lock ends.';
COMMENT ON COLUMN unregistered_login_attempts.locked_until IS 'Set to 15 minutes after the 3rd failed attempt; log in with this email is refused until then.';
COMMENT ON COLUMN unregistered_login_attempts.last_attempt_at IS 'When the last failed attempt with this email was made.';

ALTER TABLE unregistered_login_attempts ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON unregistered_login_attempts FROM anon, authenticated;

CREATE OR REPLACE FUNCTION account_sign_in_check(p_email TEXT) RETURNS JSONB
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = public AS $$
DECLARE
    v_email  TEXT := lower(btrim(p_email));
    v_locked TIMESTAMPTZ;
BEGIN
    SELECT locked_until INTO v_locked FROM users WHERE email = v_email;
    IF NOT FOUND THEN
        -- No account: the lock of the email itself, if any.
        SELECT locked_until INTO v_locked
          FROM unregistered_login_attempts WHERE email = left(v_email, 254);
    END IF;
    IF v_locked IS NOT NULL AND v_locked > now() THEN
        RETURN jsonb_build_object(
            'status', 'locked',
            'locked_until', v_locked,
            'seconds', ceil(extract(epoch FROM v_locked - now()))::int);
    END IF;
    RETURN jsonb_build_object('status', 'ok');
END $$;

CREATE OR REPLACE FUNCTION account_record_failed_sign_in(p_email TEXT) RETURNS JSONB
LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = public AS $$
DECLARE
    v_email      TEXT := lower(btrim(p_email));
    v_user_id    UUID;
    v_count      SMALLINT;
    v_locked     TIMESTAMPTZ;
    v_attempts   SMALLINT;
BEGIN
    SELECT user_id, failed_login_attempts, locked_until
      INTO v_user_id, v_count, v_locked
      FROM users WHERE email = v_email FOR UPDATE;
    IF NOT FOUND THEN
        IF v_email IS NULL OR v_email = '' THEN
            RETURN jsonb_build_object('status', 'incorrect', 'attempts_left', 2);
        END IF;
        -- No account: count the attempts of the email itself, so a wrong
        -- email locks the same way as a wrong password.
        v_email := left(v_email, 254);
        INSERT INTO unregistered_login_attempts (email) VALUES (v_email)
            ON CONFLICT (email) DO NOTHING;
        SELECT failed_attempts, locked_until INTO v_count, v_locked
          FROM unregistered_login_attempts WHERE email = v_email FOR UPDATE;
    END IF;

    IF v_locked IS NOT NULL AND v_locked > now() THEN
        RETURN jsonb_build_object(
            'status', 'locked',
            'locked_until', v_locked,
            'seconds', ceil(extract(epoch FROM v_locked - now()))::int);
    END IF;
    -- A lock that has ended starts a new count.
    v_attempts := CASE WHEN v_locked IS NOT NULL THEN 0 ELSE v_count END + 1;
    IF v_attempts >= 3 THEN
        v_attempts := 3;
        v_locked := now() + INTERVAL '15 minutes';
    ELSE
        v_locked := NULL;
    END IF;

    IF v_user_id IS NOT NULL THEN
        UPDATE users SET failed_login_attempts = v_attempts, locked_until = v_locked
         WHERE user_id = v_user_id;
    ELSE
        UPDATE unregistered_login_attempts
           SET failed_attempts = v_attempts, locked_until = v_locked, last_attempt_at = now()
         WHERE email = v_email;
    END IF;

    IF v_locked IS NOT NULL THEN
        RETURN jsonb_build_object(
            'status', 'locked',
            'locked_until', v_locked,
            'seconds', 15 * 60);
    END IF;
    RETURN jsonb_build_object('status', 'incorrect', 'attempts_left', 3 - v_attempts);
END $$;
