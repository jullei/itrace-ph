-- Evidence files are stored (Slots 2, 3, 4 and 5), as the team decided on
-- Dec 7, 2026: a Reporting User uploads the real file (PNG, JPG/JPEG or PDF,
-- at most 10 MB) and the people allowed to open the evidence can view it.
--
-- Files live in the private Supabase Storage bucket "evidence", in a folder
-- named after the uploader's user id: <user id>/<file>. The app uploads the
-- file first, then passes its path as "storage_key" to report_save or
-- report_add_more_evidence, which check that the file is really there and
-- take its size and type from Storage.
--
-- Who may open a file is the schema's rule fn_can_open_evidence: the
-- reporter, the Admin, officers of the report's city (unless access was
-- turned off for them) and, for Verified or Resolved reports, officers of
-- other cities.

-- ---------------------------------------------------------------------
-- 1. The bucket: private, 10 MB per file, PNG, JPG/JPEG or PDF only.
-- ---------------------------------------------------------------------
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES ('evidence', 'evidence', FALSE, 10485760, ARRAY['image/png', 'image/jpeg', 'application/pdf'])
ON CONFLICT (id) DO NOTHING;

-- ---------------------------------------------------------------------
-- 2. Helpers for the access rules.
-- ---------------------------------------------------------------------

-- TRUE when the signed-in person may open the stored evidence file p_name.
CREATE FUNCTION fn_can_open_evidence_object(p_name TEXT) RETURNS BOOLEAN
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
    SELECT fn_account_usable() AND EXISTS (
        SELECT 1 FROM evidence_files e
         WHERE e.storage_key = p_name
           AND COALESCE(fn_can_open_evidence(auth.uid(), e.report_id), FALSE))
$$;
COMMENT ON FUNCTION fn_can_open_evidence_object(TEXT) IS
    'Access rule for stored evidence: TRUE when the signed-in person may open the file (fn_can_open_evidence).';

-- TRUE when the file is part of a report (then it cannot be removed).
CREATE FUNCTION fn_evidence_object_attached(p_name TEXT) RETURNS BOOLEAN
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
    SELECT EXISTS (SELECT 1 FROM evidence_files WHERE storage_key = p_name)
$$;
COMMENT ON FUNCTION fn_evidence_object_attached(TEXT) IS
    'Access rule for stored evidence: TRUE when the file is recorded on a report.';

-- TRUE when the signed-in person is an active Reporting User.
CREATE FUNCTION fn_is_active_reporter() RETURNS BOOLEAN
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
    SELECT fn_account_usable()
       AND EXISTS (SELECT 1 FROM users WHERE user_id = auth.uid() AND role = 'reporting_user')
$$;
COMMENT ON FUNCTION fn_is_active_reporter() IS
    'Access rule for uploads: TRUE when the signed-in person is an active Reporting User.';

REVOKE EXECUTE ON FUNCTION fn_can_open_evidence_object(TEXT), fn_evidence_object_attached(TEXT),
    fn_is_active_reporter() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION fn_can_open_evidence_object(TEXT), fn_evidence_object_attached(TEXT),
    fn_is_active_reporter() TO authenticated;

-- ---------------------------------------------------------------------
-- 3. Access rules on the stored files.
-- ---------------------------------------------------------------------

-- Upload: an active Reporting User, into their own folder only.
CREATE POLICY evidence_upload_own ON storage.objects FOR INSERT TO authenticated
    WITH CHECK (bucket_id = 'evidence'
                AND (storage.foldername(name))[1] = (SELECT auth.uid())::text
                AND (SELECT fn_is_active_reporter()));

-- Open: your own uploads, and any evidence file you are allowed to open.
CREATE POLICY evidence_open ON storage.objects FOR SELECT TO authenticated
    USING (bucket_id = 'evidence'
           AND (((storage.foldername(name))[1] = (SELECT auth.uid())::text AND (SELECT fn_account_usable()))
                OR fn_can_open_evidence_object(name)));

-- Remove: your own upload, only while it is not part of a report (remove it
-- from the draft with report_save first). Files are never replaced.
CREATE POLICY evidence_remove_own ON storage.objects FOR DELETE TO authenticated
    USING (bucket_id = 'evidence'
           AND (storage.foldername(name))[1] = (SELECT auth.uid())::text
           AND (SELECT fn_account_usable())
           AND NOT fn_evidence_object_attached(name));

-- ---------------------------------------------------------------------
-- 4. Evidence items may now point to the uploaded file.
--    {"file_name": "receipt.jpg", "storage_key": "<user id>/<file>"}:
--    the file must be in the uploader's folder of the evidence bucket; its
--    size and type are taken from Storage. An item without storage_key is
--    still recorded as a description only.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_add_evidence_descriptions(p_report UUID, p_request UUID, p_user UUID, p_items JSONB)
RETURNS INTEGER
LANGUAGE plpgsql VOLATILE SET search_path = public AS $$
DECLARE
    v_item  JSONB;
    v_name  TEXT;
    v_type  TEXT;
    v_size  BIGINT;
    v_key   TEXT;
    v_mime  TEXT;
    v_id    UUID;
    v_count INTEGER := 0;
BEGIN
    IF p_items IS NULL THEN
        RETURN 0;
    END IF;
    IF jsonb_typeof(p_items) <> 'array' THEN
        RAISE EXCEPTION 'Evidence must be a list of files' USING ERRCODE = 'invalid_parameter_value';
    END IF;
    FOR v_item IN SELECT value FROM jsonb_array_elements(p_items) LOOP
        v_name := NULLIF(btrim(v_item ->> 'file_name'), '');
        v_key  := NULLIF(btrim(v_item ->> 'storage_key'), '');
        IF v_name IS NULL THEN
            RAISE EXCEPTION 'Each file needs its file name' USING ERRCODE = 'invalid_parameter_value';
        END IF;
        IF v_key IS NOT NULL THEN
            -- The uploaded file: it must be in this user's folder.
            SELECT (o.metadata ->> 'size')::BIGINT, o.metadata ->> 'mimetype'
              INTO v_size, v_mime
              FROM storage.objects o
             WHERE o.bucket_id = 'evidence' AND o.name = v_key
               AND (storage.foldername(o.name))[1] = p_user::text;
            IF NOT FOUND THEN
                RAISE EXCEPTION '%: the file was not uploaded', v_name USING ERRCODE = 'no_data_found';
            END IF;
            IF EXISTS (SELECT 1 FROM evidence_files WHERE storage_key = v_key) THEN
                RAISE EXCEPTION 'This file is already attached: %', v_name USING ERRCODE = 'unique_violation';
            END IF;
            v_type := CASE v_mime WHEN 'image/png' THEN 'PNG' WHEN 'image/jpeg' THEN 'JPG'
                                  WHEN 'application/pdf' THEN 'PDF' END;
        ELSE
            v_type := upper(btrim(v_item ->> 'file_type'));
            IF v_type = 'JPEG' THEN
                v_type := 'JPG';
            END IF;
            v_size := (v_item ->> 'file_size_bytes')::BIGINT;
        END IF;
        IF v_type IS NULL OR v_type NOT IN ('PNG', 'JPG', 'PDF') THEN
            RAISE EXCEPTION '%: only PNG, JPG/JPEG or PDF files can be attached', v_name
                USING ERRCODE = 'check_violation';
        END IF;
        IF v_size IS NULL OR v_size < 1 THEN
            RAISE EXCEPTION '%: the file is empty', v_name USING ERRCODE = 'check_violation';
        END IF;
        IF v_size > 10485760 THEN
            RAISE EXCEPTION '%: files can be at most 10 MB', v_name USING ERRCODE = 'check_violation';
        END IF;
        IF EXISTS (SELECT 1 FROM evidence_files
                    WHERE report_id = p_report AND file_name = v_name AND file_size_bytes = v_size) THEN
            RAISE EXCEPTION 'This file is already attached: %', v_name USING ERRCODE = 'unique_violation';
        END IF;
        v_id := gen_random_uuid();
        INSERT INTO evidence_files (evidence_id, report_id, request_id, file_name, file_type,
                                    file_size_bytes, storage_key, uploaded_by)
        VALUES (v_id, p_report, p_request, v_name, v_type, v_size,
                COALESCE(v_key, 'evidence/' || p_report || '/' || v_id), p_user);
        v_count := v_count + 1;
    END LOOP;
    RETURN v_count;
END $$;
