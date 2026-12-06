-- iTracePH on Supabase: accounts, sign-in rules and access rules (Slot 1).
--
-- Who does what
-- * Supabase Auth keeps every password (bcrypt), sends the 6-digit email
--   codes (registration and password reset: valid 5 minutes, Resend after
--   60 seconds; set in the project's Auth settings) and issues the sign-in
--   token. The token's user id is users.user_id.
-- * This database keeps the Final Paper's account rules: the account row is
--   created only after the email code is verified, 3 failed log-ins lock the
--   account for 15 minutes, suspended accounts are refused, and registration
--   is refused for registered or restricted emails.
-- * Row Level Security: anyone may read the public lists (cities,
--   categories, safety tips, published scam alerts); a signed-in person may
--   read only their own account. Every other table is closed until the slot
--   that uses it adds its rules.
--
-- Not used on Supabase (documented in supabase/README.md): verification_codes
-- for email codes and user_sessions, because Supabase Auth keeps codes and
-- sessions in its own auth schema. verification_codes stays for SMS codes.

-- ---------------------------------------------------------------------
-- 1. Who is acting: the server may set app.user_id; otherwise the person
--    signed in with Supabase Auth.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_current_actor() RETURNS UUID
LANGUAGE sql STABLE AS $$
    SELECT COALESCE(NULLIF(current_setting('app.user_id', TRUE), '')::uuid, auth.uid())
$$;

-- ---------------------------------------------------------------------
-- 2. Every account is a Supabase Auth user with the same id.
-- ---------------------------------------------------------------------
ALTER TABLE users
    ADD CONSTRAINT fk_users_auth FOREIGN KEY (user_id)
        REFERENCES auth.users (id) ON UPDATE CASCADE ON DELETE CASCADE;
COMMENT ON COLUMN users.user_id IS 'Unique ID of the account. The same id as the Supabase Auth user (auth.users.id).';
COMMENT ON COLUMN users.password_hash IS 'Copy of the bcrypt hash Supabase Auth keeps, so password_history can refuse earlier passwords. Kept in step by trg_auth_user_sync.';

-- Checks the registration form sent with the sign-up (the server repeats the
-- app's rules) and returns the city's id.
CREATE FUNCTION fn_registration_city(p_meta JSONB) RETURNS SMALLINT
LANGUAGE plpgsql STABLE SET search_path = public AS $$
DECLARE
    v_city SMALLINT;
    v_birth DATE;
BEGIN
    IF COALESCE(btrim(p_meta ->> 'first_name'), '') = ''
       OR COALESCE(btrim(p_meta ->> 'surname'), '') = ''
       OR COALESCE(p_meta ->> 'birthdate', '') = ''
       OR COALESCE(p_meta ->> 'sex', '') = ''
       OR COALESCE(p_meta ->> 'contact_number', '') = ''
       OR COALESCE(p_meta ->> 'city', '') = '' THEN
        RAISE EXCEPTION 'All required fields must be completed' USING ERRCODE = 'check_violation';
    END IF;
    IF COALESCE((p_meta ->> 'privacy_accepted')::boolean, FALSE) IS NOT TRUE THEN
        RAISE EXCEPTION 'The Privacy Terms must be accepted' USING ERRCODE = 'check_violation';
    END IF;
    IF btrim(p_meta ->> 'first_name') !~ '^[[:alpha:]][[:alpha:] .''-]*$'
       OR btrim(p_meta ->> 'surname') !~ '^[[:alpha:]][[:alpha:] .''-]*$'
       OR (COALESCE(btrim(p_meta ->> 'middle_name'), '') <> ''
           AND btrim(p_meta ->> 'middle_name') !~ '^[[:alpha:]][[:alpha:] .''-]*$') THEN
        RAISE EXCEPTION 'Names use letters only' USING ERRCODE = 'check_violation';
    END IF;
    IF p_meta ->> 'sex' NOT IN ('Female', 'Male', 'Prefer not to say') THEN
        RAISE EXCEPTION 'Unknown sex option' USING ERRCODE = 'check_violation';
    END IF;
    IF p_meta ->> 'contact_number' !~ '^[0-9]{11}$' THEN
        RAISE EXCEPTION 'Contact number must be exactly 11 digits' USING ERRCODE = 'check_violation';
    END IF;
    v_birth := (p_meta ->> 'birthdate')::date;
    IF v_birth < DATE '1900-01-01' OR v_birth > current_date THEN
        RAISE EXCEPTION 'Birthdate must be a real date that is not in the future' USING ERRCODE = 'check_violation';
    END IF;
    IF v_birth > (current_date - INTERVAL '18 years')::date THEN
        RAISE EXCEPTION 'Reporting Users must be at least 18 years old' USING ERRCODE = 'check_violation';
    END IF;
    SELECT city_id INTO v_city FROM cities WHERE name = p_meta ->> 'city';
    IF v_city IS NULL THEN
        RAISE EXCEPTION 'Unknown city or municipality' USING ERRCODE = 'check_violation';
    END IF;
    RETURN v_city;
END $$;

-- Keeps users in step with Supabase Auth:
-- * sign-up (Reporting Users only): checks the form fields; no account yet;
-- * email confirmed with the code: creates the account and its profile;
-- * password changed: copies the new hash (adds it to password_history).
-- Officers and the Admin are created by the Admin's server function, which
-- marks them with app metadata, so they are skipped here.
CREATE FUNCTION fn_auth_user_sync() RETURNS TRIGGER
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
    v_meta JSONB := COALESCE(NEW.raw_user_meta_data, '{}'::jsonb);
    v_city SMALLINT;
BEGIN
    IF TG_OP = 'UPDATE' AND NEW.encrypted_password IS DISTINCT FROM OLD.encrypted_password THEN
        UPDATE users SET password_hash = NEW.encrypted_password WHERE user_id = NEW.id;
    END IF;

    IF COALESCE(NEW.raw_app_meta_data ->> 'role', 'reporting_user') <> 'reporting_user' THEN
        RETURN NEW;
    END IF;

    -- Only at sign-up and when the email code is confirmed, not on later
    -- updates such as each log in.
    IF TG_OP = 'INSERT'
       OR (OLD.email_confirmed_at IS NULL AND NEW.email_confirmed_at IS NOT NULL) THEN
        v_city := fn_registration_city(v_meta);
        IF NEW.email_confirmed_at IS NOT NULL
           AND NOT EXISTS (SELECT 1 FROM users WHERE user_id = NEW.id) THEN
            INSERT INTO users (
                user_id, role, email, contact_number, city_id, password_hash,
                email_verified_at, push_notifications_enabled, email_notifications_enabled)
            VALUES (
                NEW.id, 'reporting_user', lower(NEW.email), v_meta ->> 'contact_number', v_city,
                NEW.encrypted_password, NEW.email_confirmed_at,
                COALESCE((v_meta ->> 'push_notifications')::boolean, FALSE),
                COALESCE((v_meta ->> 'email_notifications')::boolean, FALSE));
            INSERT INTO reporting_user_profiles (
                user_id, first_name, middle_name, surname, birthdate, sex, privacy_accepted_at)
            VALUES (
                NEW.id, btrim(v_meta ->> 'first_name'), NULLIF(btrim(v_meta ->> 'middle_name'), ''),
                btrim(v_meta ->> 'surname'), (v_meta ->> 'birthdate')::date, v_meta ->> 'sex', now());
        END IF;
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER trg_auth_user_sync AFTER INSERT OR UPDATE ON auth.users
    FOR EACH ROW EXECUTE FUNCTION fn_auth_user_sync();

-- ---------------------------------------------------------------------
-- 3. Account checks the app may call before signing up or resetting a
--    password (the screens must say "already registered", "restricted" or
--    "no account", as the Final Paper requires).
-- ---------------------------------------------------------------------
CREATE FUNCTION account_email_status(p_email TEXT) RETURNS JSONB
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = public AS $$
DECLARE
    v_user users%ROWTYPE;
    v_reason TEXT;
BEGIN
    SELECT * INTO v_user FROM users WHERE email = lower(btrim(p_email));
    IF NOT FOUND THEN
        RETURN jsonb_build_object('status', 'available');
    END IF;
    IF v_user.account_status = 'suspended' THEN
        SELECT reason INTO v_reason FROM account_status_changes
         WHERE user_id = v_user.user_id AND new_status = 'suspended'
         ORDER BY changed_at DESC, change_id DESC LIMIT 1;
        RETURN jsonb_build_object('status', 'restricted', 'reason', v_reason);
    END IF;
    RETURN jsonb_build_object('status', 'registered');
END $$;
COMMENT ON FUNCTION account_email_status(TEXT) IS 'available, registered, or restricted with the latest suspension reason. Used by Create Account and Forgot Password.';

-- ---------------------------------------------------------------------
-- 4. Log in. The app signs in with Supabase Auth directly and asks the
--    database before and after:
--    * account_sign_in_check: is the account locked? (before the password)
--    * account_record_failed_sign_in: a wrong password; the 3rd locks it
--    * account_record_sign_in: the signed-in person's own success; resets
--      the count, or says the account is suspended or locked (the app then
--      signs out).
--    fn_account_usable() is part of every data rule, so a suspended or
--    locked account that skips the app's checks still reads nothing.
-- ---------------------------------------------------------------------
CREATE FUNCTION fn_account_usable() RETURNS BOOLEAN
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
    SELECT EXISTS (
        SELECT 1 FROM users
         WHERE user_id = auth.uid()
           AND account_status = 'active'
           AND (locked_until IS NULL OR locked_until <= now()))
$$;
COMMENT ON FUNCTION fn_account_usable() IS 'TRUE when the signed-in person has an active account that is not locked. Every data rule for signed-in people includes it.';

CREATE FUNCTION account_sign_in_check(p_email TEXT) RETURNS JSONB
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = public AS $$
DECLARE
    v_locked TIMESTAMPTZ;
BEGIN
    SELECT locked_until INTO v_locked FROM users WHERE email = lower(btrim(p_email));
    IF v_locked IS NOT NULL AND v_locked > now() THEN
        RETURN jsonb_build_object(
            'status', 'locked',
            'locked_until', v_locked,
            'seconds', ceil(extract(epoch FROM v_locked - now()))::int);
    END IF;
    RETURN jsonb_build_object('status', 'ok');
END $$;

CREATE FUNCTION account_record_failed_sign_in(p_email TEXT) RETURNS JSONB
LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = public AS $$
DECLARE
    v_user users%ROWTYPE;
    v_attempts SMALLINT;
BEGIN
    SELECT * INTO v_user FROM users WHERE email = lower(btrim(p_email)) FOR UPDATE;
    IF NOT FOUND THEN
        -- No account: the same answer as a first wrong password.
        RETURN jsonb_build_object('status', 'incorrect', 'attempts_left', 2);
    END IF;
    IF v_user.locked_until IS NOT NULL AND v_user.locked_until > now() THEN
        RETURN jsonb_build_object(
            'status', 'locked',
            'locked_until', v_user.locked_until,
            'seconds', ceil(extract(epoch FROM v_user.locked_until - now()))::int);
    END IF;
    -- A lock that has ended starts a new count.
    v_attempts := CASE WHEN v_user.locked_until IS NOT NULL THEN 0
                       ELSE v_user.failed_login_attempts END + 1;
    IF v_attempts >= 3 THEN
        UPDATE users SET failed_login_attempts = 3, locked_until = now() + INTERVAL '15 minutes'
         WHERE user_id = v_user.user_id;
        RETURN jsonb_build_object(
            'status', 'locked',
            'locked_until', now() + INTERVAL '15 minutes',
            'seconds', 15 * 60);
    END IF;
    UPDATE users SET failed_login_attempts = v_attempts, locked_until = NULL WHERE user_id = v_user.user_id;
    RETURN jsonb_build_object('status', 'incorrect', 'attempts_left', 3 - v_attempts);
END $$;

CREATE FUNCTION account_record_sign_in() RETURNS JSONB
LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = public AS $$
DECLARE
    v_user users%ROWTYPE;
BEGIN
    SELECT * INTO v_user FROM users WHERE user_id = auth.uid() FOR UPDATE;
    IF NOT FOUND THEN
        RETURN jsonb_build_object('status', 'no_account');
    END IF;
    IF v_user.locked_until IS NOT NULL AND v_user.locked_until > now() THEN
        RETURN jsonb_build_object(
            'status', 'locked',
            'locked_until', v_user.locked_until,
            'seconds', ceil(extract(epoch FROM v_user.locked_until - now()))::int);
    END IF;
    UPDATE users SET failed_login_attempts = 0, locked_until = NULL WHERE user_id = v_user.user_id;
    IF v_user.account_status = 'suspended' THEN
        RETURN jsonb_build_object('status', 'suspended');
    END IF;
    RETURN jsonb_build_object('status', 'ok', 'role', v_user.role);
END $$;

-- ---------------------------------------------------------------------
-- 5. Public lists for guests: published scam alerts with their reference
--    number and category, without any reporter information.
-- ---------------------------------------------------------------------
CREATE FUNCTION public_scam_alerts()
RETURNS TABLE (
    alert_id UUID, reference_no VARCHAR, category TEXT, status VARCHAR,
    title VARCHAR, summary VARCHAR, report_count INTEGER, updated_at TIMESTAMPTZ)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
    SELECT a.alert_id, r.reference_no, c.name::text, a.status, a.title, a.summary,
           a.report_count, a.updated_at
      FROM scam_alerts a
      JOIN incident_categories c ON c.category_id = a.category_id
      LEFT JOIN reports r ON r.report_id = a.reference_report_id
     WHERE a.is_published
     ORDER BY a.updated_at DESC
$$;

-- ---------------------------------------------------------------------
-- 6. Row Level Security. Every table is closed unless a rule opens it.
-- ---------------------------------------------------------------------
DO $$
DECLARE t RECORD;
BEGIN
    FOR t IN SELECT tablename FROM pg_tables WHERE schemaname = 'public' LOOP
        EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY', t.tablename);
    END LOOP;
END $$;

-- Public lists.
CREATE POLICY cities_read ON cities FOR SELECT TO anon, authenticated USING (TRUE);
CREATE POLICY categories_read ON incident_categories FOR SELECT TO anon, authenticated USING (TRUE);
CREATE POLICY safety_tips_read ON safety_tips FOR SELECT TO anon, authenticated USING (is_active);

-- Your own account.
CREATE POLICY users_read_own ON users FOR SELECT TO authenticated
    USING (user_id = auth.uid() AND fn_account_usable());
CREATE POLICY reporting_profile_read_own ON reporting_user_profiles FOR SELECT TO authenticated
    USING (user_id = auth.uid() AND fn_account_usable());
CREATE POLICY personnel_profile_read_own ON personnel_profiles FOR SELECT TO authenticated
    USING (user_id = auth.uid() AND fn_account_usable());

-- Views follow the rules of the person asking, not of their owner.
DO $$
DECLARE v RECORD;
BEGIN
    FOR v IN SELECT viewname FROM pg_views WHERE schemaname = 'public' LOOP
        EXECUTE format('ALTER VIEW public.%I SET (security_invoker = true)', v.viewname);
    END LOOP;
END $$;

-- Guests never change data.
REVOKE INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public FROM anon;

-- A signed-in person reads their own account, but never the password hash.
-- Guests read no account columns at all.
REVOKE SELECT ON users FROM anon, authenticated;
GRANT SELECT (user_id, role, email, contact_number, city_id, account_status, email_verified_at,
              push_notifications_enabled, email_notifications_enabled,
              failed_login_attempts, locked_until, created_at, updated_at)
    ON users TO authenticated;

-- ---------------------------------------------------------------------
-- 7. Functions: closed by default. Opened one by one as slots need them.
-- ---------------------------------------------------------------------
REVOKE EXECUTE ON ALL FUNCTIONS IN SCHEMA public FROM PUBLIC, anon, authenticated;
ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION account_email_status(TEXT) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public_scam_alerts() TO anon, authenticated;
GRANT EXECUTE ON FUNCTION fn_current_actor() TO authenticated;
GRANT EXECUTE ON FUNCTION fn_account_usable() TO authenticated;
GRANT EXECUTE ON FUNCTION account_sign_in_check(TEXT) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION account_record_failed_sign_in(TEXT) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION account_record_sign_in() TO authenticated;
