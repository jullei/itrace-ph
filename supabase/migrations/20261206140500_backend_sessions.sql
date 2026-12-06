-- Sessions for the iTracePH backend (backend/, Node.js).
--
-- People log in with Supabase Auth (Slot 1). The backend's API does not read
-- Supabase tokens: it checks "Authorization: Bearer <token>" against
-- user_sessions, where the SHA-256 hash of the token is stored. Right after
-- a successful log in the app opens such a session here and gives the token
-- to the API clients; Log out ends it.
--
-- The rules are the schema's: a session lasts 15 minutes from log in
-- (ck_user_sessions_timeout), and an ended session no longer works. Only
-- the token's hash is stored, never the token.
CREATE FUNCTION account_open_backend_session() RETURNS JSONB
LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = public AS $$
DECLARE
    v_token TEXT;
    v_now   TIMESTAMPTZ := now();
BEGIN
    IF auth.uid() IS NULL OR NOT fn_account_usable() THEN
        RAISE EXCEPTION 'No active account is signed in' USING ERRCODE = 'insufficient_privilege';
    END IF;
    v_token := encode(extensions.gen_random_bytes(32), 'hex');
    INSERT INTO user_sessions (user_id, token_hash, created_at, expires_at)
    VALUES (auth.uid(), encode(sha256(convert_to(v_token, 'UTF8')), 'hex'),
            v_now, v_now + INTERVAL '15 minutes');
    RETURN jsonb_build_object('token', v_token, 'expires_at', v_now + INTERVAL '15 minutes');
END $$;
COMMENT ON FUNCTION account_open_backend_session() IS
    'Opens a 15-minute session for the backend API and returns its token (only the hash is stored). Called right after log in.';

CREATE FUNCTION account_close_backend_session(p_token TEXT) RETURNS VOID
LANGUAGE sql VOLATILE SECURITY DEFINER SET search_path = public AS $$
    UPDATE user_sessions
       SET ended_at = now()
     WHERE token_hash = encode(sha256(convert_to(p_token, 'UTF8')), 'hex')
       AND user_id = auth.uid()
       AND ended_at IS NULL;
$$;
COMMENT ON FUNCTION account_close_backend_session(TEXT) IS
    'Ends the signed-in person''s backend session at Log out.';

REVOKE EXECUTE ON FUNCTION account_open_backend_session() FROM PUBLIC, anon;
REVOKE EXECUTE ON FUNCTION account_close_backend_session(TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION account_open_backend_session() TO authenticated;
GRANT EXECUTE ON FUNCTION account_close_backend_session(TEXT) TO authenticated;
