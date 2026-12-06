-- Profile and Settings for Reporting Users (Slot 4, Final Paper 2.3.4.3).
--
-- * reporting_user_update_profile: saves Personal Information (first name,
--   middle name, surname, city or municipality, birthdate, sex) with the
--   rules of registration (Final Paper 2.3.1.4). The email address and the
--   mobile number cannot be changed in the app. Changing the city changes
--   the account only: every report keeps the city it was assigned to.
-- * account_set_notification_preferences: the push and email switches,
--   saved right away.
-- * account_password_used_before: Change Password refuses a password the
--   account has used for iTracePH before (password_history).
--
-- The app reads the profile itself from users, reporting_user_profiles and
-- cities, whose read rules already allow a person their own account.
--
-- Sessions: the app opens a 15-minute session in user_sessions at log in
-- (20261206140500_backend_sessions.sql). Saving Personal Information or a
-- notification preference after that session ended is refused with 28000,
-- and the app shows "Session expired" (Figma 4.18).

-- ---------------------------------------------------------------------
-- 1. Is the signed-in person's session still open?
-- ---------------------------------------------------------------------
CREATE FUNCTION fn_session_active() RETURNS BOOLEAN
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
    SELECT EXISTS (
        SELECT 1 FROM user_sessions
         WHERE user_id = auth.uid()
           AND ended_at IS NULL
           AND expires_at > now())
$$;
COMMENT ON FUNCTION fn_session_active() IS
    'TRUE while the signed-in person has a session that has not ended and is less than 15 minutes old.';

-- The signed-in Reporting User, or an error: 42501 when no active Reporting
-- User is signed in, 28000 when the 15-minute session has ended.
CREATE FUNCTION fn_require_reporting_user_session() RETURNS UUID
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = public AS $$
BEGIN
    IF auth.uid() IS NULL OR NOT fn_account_usable() THEN
        RAISE EXCEPTION 'No active account is signed in' USING ERRCODE = 'insufficient_privilege';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM users WHERE user_id = auth.uid() AND role = 'reporting_user') THEN
        RAISE EXCEPTION 'Only Reporting Users have Personal Information and notification preferences'
            USING ERRCODE = 'insufficient_privilege';
    END IF;
    IF NOT fn_session_active() THEN
        RAISE EXCEPTION 'The session has expired. Log in again'
            USING ERRCODE = 'invalid_authorization_specification';
    END IF;
    RETURN auth.uid();
END $$;

-- ---------------------------------------------------------------------
-- 2. Personal Information
-- ---------------------------------------------------------------------
CREATE FUNCTION reporting_user_update_profile(
    p_first_name  TEXT,
    p_middle_name TEXT,
    p_surname     TEXT,
    p_city        TEXT,
    p_birthdate   DATE,
    p_sex         TEXT
) RETURNS JSONB
LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = public AS $$
DECLARE
    v_user    UUID := fn_require_reporting_user_session();
    v_first   TEXT := btrim(COALESCE(p_first_name, ''));
    v_middle  TEXT := NULLIF(btrim(COALESCE(p_middle_name, '')), '');
    v_surname TEXT := btrim(COALESCE(p_surname, ''));
    v_city    SMALLINT;
    v_name    CONSTANT TEXT := '^[[:alpha:]][[:alpha:] .''-]*$';
BEGIN
    -- The same checks as Create Account (fn_registration_city).
    IF v_first = '' OR v_surname = '' OR p_birthdate IS NULL
       OR COALESCE(p_sex, '') = '' OR COALESCE(btrim(p_city), '') = '' THEN
        RAISE EXCEPTION 'All required fields must be completed' USING ERRCODE = 'check_violation';
    END IF;
    IF v_first !~ v_name OR v_surname !~ v_name OR (v_middle IS NOT NULL AND v_middle !~ v_name) THEN
        RAISE EXCEPTION 'Names use letters only' USING ERRCODE = 'check_violation';
    END IF;
    IF length(v_first) > 50 OR length(v_surname) > 50 OR length(COALESCE(v_middle, '')) > 50 THEN
        RAISE EXCEPTION 'Names are at most 50 characters' USING ERRCODE = 'check_violation';
    END IF;
    IF p_sex NOT IN ('Female', 'Male', 'Prefer not to say') THEN
        RAISE EXCEPTION 'Unknown sex option' USING ERRCODE = 'check_violation';
    END IF;
    IF p_birthdate < DATE '1900-01-01' OR p_birthdate > current_date THEN
        RAISE EXCEPTION 'Birthdate must be a real date that is not in the future' USING ERRCODE = 'check_violation';
    END IF;
    IF p_birthdate > (current_date - INTERVAL '18 years')::date THEN
        RAISE EXCEPTION 'Reporting Users must be at least 18 years old' USING ERRCODE = 'check_violation';
    END IF;
    SELECT city_id INTO v_city FROM cities WHERE name = btrim(p_city);
    IF v_city IS NULL THEN
        RAISE EXCEPTION 'Unknown city or municipality' USING ERRCODE = 'check_violation';
    END IF;

    UPDATE reporting_user_profiles
       SET first_name = v_first, middle_name = v_middle, surname = v_surname,
           birthdate = p_birthdate, sex = p_sex
     WHERE user_id = v_user;
    -- Reports keep their own city_id, so filed reports do not move.
    UPDATE users SET city_id = v_city WHERE user_id = v_user AND city_id IS DISTINCT FROM v_city;

    RETURN jsonb_build_object(
        'first_name', v_first,
        'middle_name', v_middle,
        'surname', v_surname,
        'city', btrim(p_city),
        'birthdate', p_birthdate,
        'sex', p_sex);
END $$;
COMMENT ON FUNCTION reporting_user_update_profile(TEXT, TEXT, TEXT, TEXT, DATE, TEXT) IS
    'Personal Information (Final Paper 2.3.4.3): saves the signed-in Reporting User''s names, city, birthdate and sex with the registration rules. Email and mobile number are not changeable. Errors: 42501 not signed in, 28000 session expired, 23514 a rule.';

-- ---------------------------------------------------------------------
-- 3. Notification Preferences: each switch is saved when it changes.
--    A NULL argument leaves that preference as it is.
-- ---------------------------------------------------------------------
CREATE FUNCTION account_set_notification_preferences(
    p_push  BOOLEAN DEFAULT NULL,
    p_email BOOLEAN DEFAULT NULL
) RETURNS JSONB
LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = public AS $$
DECLARE
    v_user  UUID := fn_require_reporting_user_session();
    v_push  BOOLEAN;
    v_email BOOLEAN;
BEGIN
    UPDATE users
       SET push_notifications_enabled  = COALESCE(p_push, push_notifications_enabled),
           email_notifications_enabled = COALESCE(p_email, email_notifications_enabled)
     WHERE user_id = v_user
    RETURNING push_notifications_enabled, email_notifications_enabled INTO v_push, v_email;
    RETURN jsonb_build_object('push_notifications', v_push, 'email_notifications', v_email);
END $$;
COMMENT ON FUNCTION account_set_notification_preferences(BOOLEAN, BOOLEAN) IS
    'Notification Preferences (Final Paper 2.3.4.3): turns push or email notifications on or off for the signed-in Reporting User. In-app notifications are always kept. Errors: 42501 not signed in, 28000 session expired.';

-- ---------------------------------------------------------------------
-- 4. Change Password: has the account used this password before?
--    Called by the app after the 6-digit code is verified and before the
--    new password is given to Supabase Auth. Compares with the bcrypt
--    hashes the account has had; the password itself is never stored.
-- ---------------------------------------------------------------------
CREATE FUNCTION account_password_used_before(p_password TEXT) RETURNS BOOLEAN
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = public AS $$
BEGIN
    IF auth.uid() IS NULL OR NOT fn_account_usable() THEN
        RAISE EXCEPTION 'No active account is signed in' USING ERRCODE = 'insufficient_privilege';
    END IF;
    IF COALESCE(p_password, '') = '' THEN
        RETURN FALSE;
    END IF;
    RETURN EXISTS (
        SELECT 1 FROM password_history
         WHERE user_id = auth.uid()
           AND password_hash = extensions.crypt(p_password, password_hash))
        OR EXISTS (
        SELECT 1 FROM users
         WHERE user_id = auth.uid()
           AND password_hash IS NOT NULL
           AND password_hash = extensions.crypt(p_password, password_hash));
END $$;
COMMENT ON FUNCTION account_password_used_before(TEXT) IS
    'Change Password (Final Paper 2.3.4.3): TRUE when the signed-in account has used this password for iTracePH before.';

-- ---------------------------------------------------------------------
-- 5. Who may call what
-- ---------------------------------------------------------------------
REVOKE EXECUTE ON FUNCTION fn_session_active() FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION fn_require_reporting_user_session() FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION reporting_user_update_profile(TEXT, TEXT, TEXT, TEXT, DATE, TEXT) FROM PUBLIC, anon;
REVOKE EXECUTE ON FUNCTION account_set_notification_preferences(BOOLEAN, BOOLEAN) FROM PUBLIC, anon;
REVOKE EXECUTE ON FUNCTION account_password_used_before(TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION reporting_user_update_profile(TEXT, TEXT, TEXT, TEXT, DATE, TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION account_set_notification_preferences(BOOLEAN, BOOLEAN) TO authenticated;
GRANT EXECUTE ON FUNCTION account_password_used_before(TEXT) TO authenticated;
