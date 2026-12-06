-- The log in answer also says who signed in, so the app can show the
-- person's own name and initials (for example "Abby Chu", "AC") instead of
-- sample data.
--
-- * Reporting Users: first name and surname from Create Account.
-- * Officers and the Admin: the full name the Admin entered.
-- * The email is the one the account logs in with; the role decides the
--   dashboard. The role always comes from the account, never from the
--   email's text: anyone can choose any email address.
CREATE OR REPLACE FUNCTION account_record_sign_in() RETURNS JSONB
LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = public AS $$
DECLARE
    v_user users%ROWTYPE;
    v_name TEXT;
    v_city TEXT;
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

    SELECT COALESCE(p.full_name, rp.first_name || ' ' || rp.surname)
      INTO v_name
      FROM users u
      LEFT JOIN personnel_profiles p ON p.user_id = u.user_id
      LEFT JOIN reporting_user_profiles rp ON rp.user_id = u.user_id
     WHERE u.user_id = v_user.user_id;
    SELECT name INTO v_city FROM cities WHERE city_id = v_user.city_id;

    RETURN jsonb_build_object(
        'status', 'ok',
        'role', v_user.role,
        'name', v_name,
        'email', v_user.email,
        'city', v_city);
END $$;
