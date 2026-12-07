-- LOCAL TESTS ONLY. Never run this on Supabase.
-- A small stand-in for the parts of a Supabase project that the migrations
-- use: the anon, authenticated and service_role roles, the auth schema with
-- auth.users and auth.uid(), pgcrypto in the extensions schema, the default
-- grants Supabase gives those roles on the public schema, and the Storage
-- tables (storage.buckets, storage.objects) with storage.foldername().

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

-- Supabase Storage: the tables the access rules use, and storage.foldername.
-- (In Supabase the files themselves are kept outside the database; a row in
-- storage.objects stands for one uploaded file.)
CREATE SCHEMA storage;
CREATE TABLE storage.buckets (
    id                 TEXT        PRIMARY KEY,
    name               TEXT        NOT NULL,
    owner              UUID,
    public             BOOLEAN     DEFAULT FALSE,
    file_size_limit    BIGINT,
    allowed_mime_types TEXT[],
    created_at         TIMESTAMPTZ DEFAULT now(),
    updated_at         TIMESTAMPTZ DEFAULT now()
);
CREATE TABLE storage.objects (
    id         UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    bucket_id  TEXT        REFERENCES storage.buckets (id),
    name       TEXT,
    owner      UUID,
    owner_id   TEXT,
    metadata   JSONB,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now(),
    UNIQUE (bucket_id, name)
);
ALTER TABLE storage.objects ENABLE ROW LEVEL SECURITY;
CREATE FUNCTION storage.foldername(name TEXT) RETURNS TEXT[]
LANGUAGE plpgsql IMMUTABLE AS $$
DECLARE _parts TEXT[];
BEGIN
    SELECT string_to_array(name, '/') INTO _parts;
    RETURN _parts[1:array_length(_parts, 1) - 1];
END $$;
GRANT USAGE ON SCHEMA storage TO anon, authenticated, service_role;
GRANT ALL ON storage.objects, storage.buckets TO anon, authenticated, service_role;

-- Supabase puts the extensions schema on the search path.
ALTER DATABASE itraceph_supabase_test SET search_path = public, extensions;
