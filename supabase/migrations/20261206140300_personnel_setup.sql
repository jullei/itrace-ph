-- Setting up personnel accounts (the Admin and Authorized Officers).
--
-- Reporting Users register themselves in the app. Personnel do not: the
-- Final Paper has the Admin create officer accounts (Slot 4, Add Officer),
-- and the first Admin has to exist before that. Until Add Officer is built,
-- the team creates these accounts with this function in the Supabase SQL
-- editor, typing the password there. It is not reachable from the app or
-- the API: only the database owner may run it.
--
--   SELECT setup_personnel_account('admin', '<email>', '<password>', '<full name>');
--   SELECT setup_personnel_account('authorized_officer', '<email>', '<password>',
--                                  '<full name>', '<11-digit mobile>', '<city>');
--
-- Rules: one Admin only; an officer needs a mobile number and one of the 17
-- cities, and is recorded as created by the Admin; the password follows the
-- app's rules (8+ characters, a number, a special character).
CREATE FUNCTION setup_personnel_account(
    p_role TEXT, p_email TEXT, p_password TEXT, p_full_name TEXT,
    p_contact_number TEXT DEFAULT NULL, p_city TEXT DEFAULT NULL)
RETURNS UUID
LANGUAGE plpgsql SET search_path = public AS $$
DECLARE
    v_id    UUID := gen_random_uuid();
    v_email TEXT := lower(btrim(p_email));
    v_name  TEXT := btrim(p_full_name);
    v_admin UUID;
    v_city  SMALLINT;
    v_hash  TEXT;
BEGIN
    IF p_role NOT IN ('admin', 'authorized_officer') THEN
        RAISE EXCEPTION 'Role must be admin or authorized_officer' USING ERRCODE = 'check_violation';
    END IF;
    IF v_email IS NULL OR v_email !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' THEN
        RAISE EXCEPTION 'Enter a valid email address' USING ERRCODE = 'check_violation';
    END IF;
    IF EXISTS (SELECT 1 FROM auth.users WHERE lower(email) = v_email)
       OR EXISTS (SELECT 1 FROM users WHERE email = v_email) THEN
        RAISE EXCEPTION 'This email already has an account' USING ERRCODE = 'unique_violation';
    END IF;
    IF p_password IS NULL OR char_length(p_password) < 8
       OR p_password !~ '[0-9]' OR p_password !~ '[^A-Za-z0-9[:space:]]' THEN
        RAISE EXCEPTION 'The password needs 8 or more characters, a number and a special character'
            USING ERRCODE = 'check_violation';
    END IF;
    IF COALESCE(v_name, '') = '' OR char_length(v_name) > 100 THEN
        RAISE EXCEPTION 'Enter the full name (up to 100 characters)' USING ERRCODE = 'check_violation';
    END IF;

    SELECT user_id INTO v_admin FROM users WHERE role = 'admin' LIMIT 1;
    IF p_role = 'admin' THEN
        IF v_admin IS NOT NULL THEN
            RAISE EXCEPTION 'The Admin account already exists' USING ERRCODE = 'check_violation';
        END IF;
    ELSE
        IF v_admin IS NULL THEN
            RAISE EXCEPTION 'Create the Admin account first; officers are created by the Admin'
                USING ERRCODE = 'check_violation';
        END IF;
        IF COALESCE(p_contact_number, '') !~ '^[0-9]{11}$' THEN
            RAISE EXCEPTION 'Officer mobile number must be exactly 11 digits' USING ERRCODE = 'check_violation';
        END IF;
        SELECT city_id INTO v_city FROM cities WHERE name = p_city;
        IF v_city IS NULL THEN
            RAISE EXCEPTION 'Unknown city or municipality' USING ERRCODE = 'check_violation';
        END IF;
    END IF;

    v_hash := extensions.crypt(p_password, extensions.gen_salt('bf'));

    -- The Supabase Auth user. The role in the app metadata tells the sign-up
    -- rule (trg_auth_user_sync) to leave this account alone. Empty token
    -- fields are what Supabase Auth expects for a user it did not create.
    INSERT INTO auth.users (
        instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
        raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
        confirmation_token, recovery_token, email_change_token_new, email_change)
    VALUES (
        '00000000-0000-0000-0000-000000000000', v_id, 'authenticated', 'authenticated',
        v_email, v_hash, now(),
        jsonb_build_object('provider', 'email', 'providers', jsonb_build_array('email'), 'role', p_role),
        '{}'::jsonb, now(), now(), '', '', '', '');
    INSERT INTO auth.identities (provider_id, user_id, identity_data, provider, created_at, updated_at)
    VALUES (v_id::text, v_id,
            jsonb_build_object('sub', v_id::text, 'email', v_email, 'email_verified', TRUE),
            'email', now(), now());

    INSERT INTO users (user_id, role, email, contact_number, city_id, password_hash, email_verified_at)
    VALUES (v_id, p_role, v_email,
            CASE WHEN p_role = 'admin' THEN NULLIF(p_contact_number, '') ELSE p_contact_number END,
            v_city, v_hash, now());
    INSERT INTO personnel_profiles (user_id, full_name, created_by)
    VALUES (v_id, v_name, CASE WHEN p_role = 'admin' THEN NULL ELSE v_admin END);
    RETURN v_id;
END $$;
COMMENT ON FUNCTION setup_personnel_account(TEXT, TEXT, TEXT, TEXT, TEXT, TEXT) IS
    'Creates the Admin or an Authorized Officer (Supabase Auth user + account + profile). Run in the SQL editor only; not callable from the app.';

REVOKE EXECUTE ON FUNCTION setup_personnel_account(TEXT, TEXT, TEXT, TEXT, TEXT, TEXT)
    FROM PUBLIC, anon, authenticated;
