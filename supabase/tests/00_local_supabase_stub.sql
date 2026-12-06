-- LOCAL TESTS ONLY. Never run this on Supabase.
-- A small stand-in for the parts of a Supabase project that the migrations
-- use: the anon, authenticated and service_role roles, the auth schema with
-- auth.users and auth.uid(), pgcrypto in the extensions schema, and the
-- default grants Supabase gives those roles on the public schema.

CREATE ROLE anon NOLOGIN;
CREATE ROLE authenticated NOLOGIN;
CREATE ROLE service_role NOLOGIN BYPASSRLS;

CREATE SCHEMA extensions;
CREATE EXTENSION pgcrypto WITH SCHEMA extensions;

CREATE SCHEMA auth;
CREATE TABLE auth.users (
    instance_id             UUID,
    id                      UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    aud                     VARCHAR(255),
    role                    VARCHAR(255),
    email                   TEXT,
    encrypted_password      TEXT,
    email_confirmed_at      TIMESTAMPTZ,
    raw_user_meta_data      JSONB       NOT NULL DEFAULT '{}',
    raw_app_meta_data       JSONB       NOT NULL DEFAULT '{}',
    confirmation_token      VARCHAR(255),
    recovery_token          VARCHAR(255),
    email_change_token_new  VARCHAR(255),
    email_change            VARCHAR(255),
    created_at              TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at              TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TABLE auth.identities (
    id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    provider_id     TEXT        NOT NULL,
    user_id         UUID        NOT NULL REFERENCES auth.users (id) ON DELETE CASCADE,
    identity_data   JSONB       NOT NULL,
    provider        TEXT        NOT NULL,
    last_sign_in_at TIMESTAMPTZ,
    created_at      TIMESTAMPTZ,
    updated_at      TIMESTAMPTZ,
    UNIQUE (provider_id, provider)
);

-- As in Supabase: the user id comes from the JWT the request carries.
CREATE FUNCTION auth.uid() RETURNS UUID LANGUAGE sql STABLE AS $$
    SELECT NULLIF(
        COALESCE(
            NULLIF(current_setting('request.jwt.claim.sub', TRUE), ''),
            NULLIF(current_setting('request.jwt.claims', TRUE), '')::jsonb ->> 'sub'
        ), '')::uuid
$$;

GRANT USAGE ON SCHEMA public, auth, extensions TO anon, authenticated, service_role;
ALTER DEFAULT PRIVILEGES IN SCHEMA public
    GRANT ALL ON TABLES TO anon, authenticated, service_role;
ALTER DEFAULT PRIVILEGES IN SCHEMA public
    GRANT ALL ON SEQUENCES TO anon, authenticated, service_role;
ALTER DEFAULT PRIVILEGES IN SCHEMA public
    GRANT EXECUTE ON FUNCTIONS TO anon, authenticated, service_role;

-- Supabase puts the extensions schema on the search path.
ALTER DATABASE itraceph_supabase_test SET search_path = public, extensions;
