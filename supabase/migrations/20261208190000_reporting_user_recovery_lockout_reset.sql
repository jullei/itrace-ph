-- A verified password recovery updates auth.users only after Supabase Auth
-- accepts the recovery code and saves the new password. Reset the matching
-- Reporting User's lock in that same transaction.
CREATE FUNCTION fn_reset_reporting_user_lock_after_password_change()
RETURNS TRIGGER
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
    IF NEW.encrypted_password IS DISTINCT FROM OLD.encrypted_password THEN
        UPDATE public.users
           SET failed_login_attempts = 0, locked_until = NULL
         WHERE user_id = NEW.id
           AND role = 'reporting_user';
    END IF;
    RETURN NEW;
END $$;

COMMENT ON FUNCTION fn_reset_reporting_user_lock_after_password_change() IS
    'Clears a Reporting User''s failed-login count and temporary lock only when Supabase Auth changes the password.';

REVOKE ALL ON FUNCTION fn_reset_reporting_user_lock_after_password_change()
    FROM PUBLIC, anon, authenticated;

CREATE TRIGGER trg_auth_user_lockout_reset
    AFTER UPDATE OF encrypted_password ON auth.users
    FOR EACH ROW EXECUTE FUNCTION fn_reset_reporting_user_lock_after_password_change();
