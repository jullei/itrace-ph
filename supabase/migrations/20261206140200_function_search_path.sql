-- Hardening (Supabase security advisor, lint 0011): every function in the
-- public schema runs with a fixed search_path, so a caller cannot make it use
-- a look-alike table or function from another schema. Functions that already
-- set one are left as they are. New functions in later slots must declare
-- SET search_path = public themselves.
DO $$
DECLARE f RECORD;
BEGIN
    FOR f IN
        SELECT p.oid::regprocedure AS sig
          FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
         WHERE n.nspname = 'public'
           AND p.prokind = 'f'
           AND NOT EXISTS (SELECT 1 FROM unnest(COALESCE(p.proconfig, '{}')) c WHERE c LIKE 'search_path=%')
    LOOP
        EXECUTE format('ALTER FUNCTION %s SET search_path = public', f.sig);
    END LOOP;
END $$;
