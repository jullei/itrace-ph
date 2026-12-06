-- Slot 2 (Incident Report Submission) and Slot 3 (Report Tracking) on Supabase.
--
-- A Reporting User signed in with Supabase Auth:
--   * reads only their own reports and what belongs to them: the evidence
--     list, the officer's requests for more information, the Status Timeline,
--     the rejection reason, the outcome, and their own notifications;
--   * changes data only through the functions in part 3. Each one checks the
--     Final Paper's rules and saves everything in one step, so nothing is
--     partly saved.
-- A suspended or locked account reads and changes nothing (fn_account_usable()).
-- Officers stay anonymous: the reporter cannot read which officer acted.
--
-- Evidence: the Final Paper's Project Limitations say evidence is kept as a
-- description only (file name, type, size and upload date); the files
-- themselves are not uploaded. The functions record that description and
-- fill storage_key with a unique label (evidence/<report id>/<file id>);
-- no file is stored there.

-- ---------------------------------------------------------------------
-- 1. Reading: your own reports only. A withdrawn report is removed from
--    your reports (Withdraw or Delete Report), so it is not readable.
-- ---------------------------------------------------------------------
CREATE POLICY reports_read_own ON reports FOR SELECT TO authenticated
    USING (reporter_id = (SELECT auth.uid()) AND status <> 'withdrawn' AND (SELECT fn_account_usable()));

-- What belongs to a report follows the report's rule above.
CREATE POLICY evidence_read_own ON evidence_files FOR SELECT TO authenticated
    USING (report_id IN (SELECT r.report_id FROM reports r WHERE r.reporter_id = (SELECT auth.uid())));
CREATE POLICY info_requests_read_own ON information_requests FOR SELECT TO authenticated
    USING (report_id IN (SELECT r.report_id FROM reports r WHERE r.reporter_id = (SELECT auth.uid())));
CREATE POLICY timeline_read_own ON report_events FOR SELECT TO authenticated
    USING (visible_to_reporter
           AND report_id IN (SELECT r.report_id FROM reports r WHERE r.reporter_id = (SELECT auth.uid())));
CREATE POLICY rejections_read_own ON report_rejections FOR SELECT TO authenticated
    USING (report_id IN (SELECT r.report_id FROM reports r WHERE r.reporter_id = (SELECT auth.uid())));
CREATE POLICY resolutions_read_own ON report_resolutions FOR SELECT TO authenticated
    USING (report_id IN (SELECT r.report_id FROM reports r WHERE r.reporter_id = (SELECT auth.uid())));

-- The rejection reasons list (names shown on a Rejected report).
CREATE POLICY rejection_reasons_read ON rejection_reasons FOR SELECT TO authenticated USING (TRUE);

-- Your own notifications (report updates and announcements).
CREATE POLICY notifications_read_own ON notifications FOR SELECT TO authenticated
    USING (recipient_id = (SELECT auth.uid()) AND (SELECT fn_account_usable()));

-- ---------------------------------------------------------------------
-- 2. Column privileges: the reporter sees "an Authorized Officer", never
--    which one, so the officer's id columns are not readable. Changes are
--    made only through the functions in part 3.
-- ---------------------------------------------------------------------
REVOKE SELECT ON information_requests, report_events, report_rejections, report_resolutions
    FROM anon, authenticated;
GRANT SELECT (request_id, report_id, reason, info_needed, guidance_message,
              requested_at, due_at, responded_at, response_text)
    ON information_requests TO authenticated;
GRANT SELECT (event_id, report_id, event_type, status_after, message, visible_to_reporter, created_at)
    ON report_events TO authenticated;
GRANT SELECT (report_id, reason_id, explanation, rejected_at) ON report_rejections TO authenticated;
GRANT SELECT (report_id, outcome_message, resolved_at) ON report_resolutions TO authenticated;

REVOKE INSERT, UPDATE, DELETE, TRUNCATE
    ON reports, evidence_files, information_requests, report_events,
       report_rejections, report_resolutions, notifications
    FROM anon, authenticated;

-- ---------------------------------------------------------------------
-- 3. Functions the app calls (supabase.rpc). Internal helpers first.
-- ---------------------------------------------------------------------

-- The signed-in Reporting User's id, or an error.
CREATE FUNCTION fn_signed_in_reporter() RETURNS UUID
LANGUAGE plpgsql STABLE SET search_path = public AS $$
DECLARE v_user UUID := auth.uid();
BEGIN
    IF v_user IS NULL OR NOT fn_account_usable()
       OR NOT EXISTS (SELECT 1 FROM users WHERE user_id = v_user AND role = 'reporting_user') THEN
        RAISE EXCEPTION 'No active Reporting User is signed in' USING ERRCODE = 'insufficient_privilege';
    END IF;
    RETURN v_user;
END $$;

-- One of the user's own reports, locked while it changes. Anyone else's
-- report, or a withdrawn one, is "not found" (the app shows Access Blocked).
CREATE FUNCTION fn_my_report_for_update(p_report UUID, p_user UUID) RETURNS reports
LANGUAGE plpgsql VOLATILE SET search_path = public AS $$
DECLARE v reports;
BEGIN
    SELECT * INTO v FROM reports
     WHERE report_id = p_report AND reporter_id = p_user AND status <> 'withdrawn'
       FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Report not found' USING ERRCODE = 'no_data_found';
    END IF;
    RETURN v;
END $$;

-- Records evidence descriptions on a report (p_request set for Add More
-- Evidence). p_items: [{"file_name": "receipt.jpg", "file_type": "JPG",
-- "file_size_bytes": 482133}, ...]. PNG, JPG/JPEG or PDF, at most 10 MB,
-- and a file already attached (same name and size) is not added again.
CREATE FUNCTION fn_add_evidence_descriptions(p_report UUID, p_request UUID, p_user UUID, p_items JSONB)
RETURNS INTEGER
LANGUAGE plpgsql VOLATILE SET search_path = public AS $$
DECLARE
    v_item  JSONB;
    v_name  TEXT;
    v_type  TEXT;
    v_size  BIGINT;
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
        v_type := upper(btrim(v_item ->> 'file_type'));
        IF v_type = 'JPEG' THEN
            v_type := 'JPG';
        END IF;
        v_size := (v_item ->> 'file_size_bytes')::BIGINT;
        IF v_name IS NULL THEN
            RAISE EXCEPTION 'Each file needs its file name' USING ERRCODE = 'invalid_parameter_value';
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
                'evidence/' || p_report || '/' || v_id, p_user);
        v_count := v_count + 1;
    END LOOP;
    RETURN v_count;
END $$;

-- Report form (Section 2.3.2): Save as Draft, edit a draft, and Submit.
--   p_report_id  NULL for a new report, or the draft being edited.
--   p_details    the form's fields (keys as in the reports table):
--                category_id, category_other_text, incident_at, city_id,
--                description, incident_platform, platform_other_text,
--                suspect_contact_number, ewallet_provider, suspect_name,
--                suspect_link, amount_lost, evidence_note. Leave out or send
--                null for an empty field. The title is made from the
--                description; status, reference number and dates are set by
--                the database.
--   p_evidence   NULL keeps the draft's files as they are. A list replaces
--                them: items with "evidence_id" are files already on the
--                draft and are kept; items without it are new files; files
--                left out are removed.
--   p_submit     TRUE submits the report after saving it.
CREATE FUNCTION report_save(p_report_id UUID, p_details JSONB,
                            p_evidence JSONB DEFAULT NULL, p_submit BOOLEAN DEFAULT FALSE)
RETURNS JSONB
LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = public AS $$
DECLARE
    v_user    UUID := fn_signed_in_reporter();
    v_in      reports;
    v_rep     reports;
    v_other   BOOLEAN;
    v_keep    UUID[];
    v_missing TEXT[] := '{}';
BEGIN
    v_in := jsonb_populate_record(NULL::reports, COALESCE(p_details, '{}'::jsonb));

    IF p_report_id IS NULL THEN
        INSERT INTO reports (reporter_id, status) VALUES (v_user, 'draft') RETURNING * INTO v_rep;
    ELSE
        v_rep := fn_my_report_for_update(p_report_id, v_user);
        IF v_rep.status <> 'draft' THEN
            RAISE EXCEPTION 'This report was already submitted and can no longer be edited'
                USING ERRCODE = 'check_violation';
        END IF;
    END IF;

    -- The typed text goes with Other (Specify) and the platform Other only.
    SELECT requires_specification INTO v_other FROM incident_categories WHERE category_id = v_in.category_id;

    UPDATE reports SET
        category_id            = v_in.category_id,
        category_other_text    = CASE WHEN v_other THEN NULLIF(btrim(v_in.category_other_text), '') END,
        incident_at            = v_in.incident_at,
        city_id                = v_in.city_id,
        description            = NULLIF(btrim(v_in.description), ''),
        incident_platform      = NULLIF(btrim(v_in.incident_platform), ''),
        platform_other_text    = CASE WHEN btrim(v_in.incident_platform) = 'Other'
                                      THEN NULLIF(btrim(v_in.platform_other_text), '') END,
        suspect_contact_number = NULLIF(btrim(v_in.suspect_contact_number), ''),
        ewallet_provider       = NULLIF(btrim(v_in.ewallet_provider), ''),
        suspect_name           = NULLIF(btrim(v_in.suspect_name), ''),
        suspect_link           = NULLIF(btrim(v_in.suspect_link), ''),
        amount_lost            = v_in.amount_lost,
        evidence_note          = NULLIF(btrim(v_in.evidence_note), '')
     WHERE report_id = v_rep.report_id;

    IF p_evidence IS NOT NULL THEN
        IF jsonb_typeof(p_evidence) <> 'array' THEN
            RAISE EXCEPTION 'Evidence must be a list of files' USING ERRCODE = 'invalid_parameter_value';
        END IF;
        SELECT array_agg((e ->> 'evidence_id')::UUID) INTO v_keep
          FROM jsonb_array_elements(p_evidence) e
         WHERE e ->> 'evidence_id' IS NOT NULL;
        IF EXISTS (SELECT 1 FROM unnest(v_keep) k
                    WHERE NOT EXISTS (SELECT 1 FROM evidence_files f
                                       WHERE f.evidence_id = k AND f.report_id = v_rep.report_id)) THEN
            RAISE EXCEPTION 'Evidence file not found on this draft' USING ERRCODE = 'no_data_found';
        END IF;
        DELETE FROM evidence_files
         WHERE report_id = v_rep.report_id AND NOT (evidence_id = ANY (COALESCE(v_keep, '{}')));
        PERFORM fn_add_evidence_descriptions(v_rep.report_id, NULL, v_user,
            (SELECT COALESCE(jsonb_agg(e), '[]'::jsonb) FROM jsonb_array_elements(p_evidence) e
              WHERE e ->> 'evidence_id' IS NULL));
    END IF;

    IF p_submit THEN
        SELECT * INTO v_rep FROM reports WHERE report_id = v_rep.report_id;
        IF v_rep.category_id IS NULL THEN v_missing := v_missing || 'category'::TEXT; END IF;
        IF v_rep.incident_at IS NULL THEN v_missing := v_missing || 'date and time'::TEXT; END IF;
        IF v_rep.city_id IS NULL THEN v_missing := v_missing || 'city'::TEXT; END IF;
        IF v_rep.description IS NULL THEN v_missing := v_missing || 'description'::TEXT; END IF;
        IF cardinality(v_missing) > 0 THEN
            RAISE EXCEPTION 'Fill in the required fields: %', array_to_string(v_missing, ', ')
                USING ERRCODE = 'check_violation';
        END IF;
        IF char_length(v_rep.description) NOT BETWEEN 20 AND 1000 THEN
            RAISE EXCEPTION 'The description must be 20 to 1,000 characters' USING ERRCODE = 'check_violation';
        END IF;
        UPDATE reports SET status = 'submitted' WHERE report_id = v_rep.report_id;
    END IF;

    SELECT * INTO v_rep FROM reports WHERE report_id = v_rep.report_id;
    RETURN jsonb_build_object(
        'report_id', v_rep.report_id, 'status', v_rep.status, 'reference_no', v_rep.reference_no,
        'title', v_rep.title, 'last_saved_at', v_rep.updated_at, 'submitted_at', v_rep.submitted_at,
        'evidence_count', (SELECT count(*) FROM evidence_files WHERE report_id = v_rep.report_id));
END $$;
COMMENT ON FUNCTION report_save(UUID, JSONB, JSONB, BOOLEAN) IS
    'Report form: saves a new or existing draft with its evidence descriptions, and submits it when p_submit is TRUE. One step: nothing is partly saved.';

-- Drafts section: delete a draft (after the app's confirmation).
CREATE FUNCTION report_delete_draft(p_report_id UUID) RETURNS VOID
LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = public AS $$
DECLARE
    v_user UUID := fn_signed_in_reporter();
    v_rep  reports;
BEGIN
    v_rep := fn_my_report_for_update(p_report_id, v_user);
    IF v_rep.status <> 'draft' THEN
        RAISE EXCEPTION 'Only a draft can be deleted' USING ERRCODE = 'check_violation';
    END IF;
    DELETE FROM reports WHERE report_id = p_report_id;
END $$;
COMMENT ON FUNCTION report_delete_draft(UUID) IS 'Drafts section: deletes one of your drafts and its evidence descriptions.';

-- Status Timeline: Withdraw or Delete Report, only while Submitted. The
-- report is kept in the database as withdrawn and removed from your reports.
CREATE FUNCTION report_withdraw(p_report_id UUID) RETURNS VOID
LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = public AS $$
DECLARE
    v_user UUID := fn_signed_in_reporter();
    v_rep  reports;
BEGIN
    v_rep := fn_my_report_for_update(p_report_id, v_user);
    IF v_rep.status <> 'submitted' THEN
        RAISE EXCEPTION 'Only a Submitted report can be withdrawn or deleted' USING ERRCODE = 'check_violation';
    END IF;
    UPDATE reports SET status = 'withdrawn' WHERE report_id = p_report_id;
END $$;
COMMENT ON FUNCTION report_withdraw(UUID) IS
    'Withdraw or Delete Report: only while Submitted. The report becomes withdrawn and leaves your reports.';

-- Add More Evidence (Section 2.3.3.4): answers the open request with files,
-- a written response, or both, before the deadline. The database then moves
-- the report back to Under Review, adds the timeline entry and notifies the
-- officer and the reporter.
CREATE FUNCTION report_add_more_evidence(p_report_id UUID, p_response TEXT DEFAULT NULL,
                                         p_evidence JSONB DEFAULT NULL)
RETURNS JSONB
LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = public AS $$
DECLARE
    v_user  UUID := fn_signed_in_reporter();
    v_rep   reports;
    v_req   information_requests;
    v_text  TEXT := NULLIF(btrim(p_response), '');
    v_files INTEGER;
BEGIN
    v_rep := fn_my_report_for_update(p_report_id, v_user);
    SELECT * INTO v_req FROM information_requests
     WHERE report_id = p_report_id AND responded_at IS NULL
     ORDER BY requested_at DESC LIMIT 1;
    IF v_rep.status <> 'needs_more_information' OR v_req.request_id IS NULL THEN
        RAISE EXCEPTION 'This report no longer needs additional information.' USING ERRCODE = 'check_violation';
    END IF;
    IF v_req.due_at <= now() THEN
        RAISE EXCEPTION 'The response deadline has passed.' USING ERRCODE = 'check_violation';
    END IF;

    v_files := fn_add_evidence_descriptions(p_report_id, v_req.request_id, v_user, p_evidence);
    IF v_files = 0 AND v_text IS NULL THEN
        RAISE EXCEPTION 'Add at least one file or write a response' USING ERRCODE = 'check_violation';
    END IF;
    UPDATE information_requests SET responded_at = now(), response_text = v_text
     WHERE request_id = v_req.request_id;

    RETURN jsonb_build_object(
        'reference_no', v_rep.reference_no, 'files_added', v_files,
        'status', (SELECT status FROM reports WHERE report_id = p_report_id));
END $$;
COMMENT ON FUNCTION report_add_more_evidence(UUID, TEXT, JSONB) IS
    'Add More Evidence: files and/or a written response to the open request, before its deadline. The report returns to Under Review.';

-- Notifications list: open one (marks it read), or Mark all read.
CREATE FUNCTION notification_mark_read(p_notification_id UUID) RETURNS VOID
LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = public AS $$
BEGIN
    IF auth.uid() IS NULL OR NOT fn_account_usable() THEN
        RAISE EXCEPTION 'No active account is signed in' USING ERRCODE = 'insufficient_privilege';
    END IF;
    UPDATE notifications SET read_at = now()
     WHERE notification_id = p_notification_id AND recipient_id = auth.uid() AND read_at IS NULL;
END $$;
COMMENT ON FUNCTION notification_mark_read(UUID) IS 'Marks one of your notifications as read.';

CREATE FUNCTION notifications_mark_all_read() RETURNS INTEGER
LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = public AS $$
DECLARE v_count INTEGER;
BEGIN
    IF auth.uid() IS NULL OR NOT fn_account_usable() THEN
        RAISE EXCEPTION 'No active account is signed in' USING ERRCODE = 'insufficient_privilege';
    END IF;
    UPDATE notifications SET read_at = now() WHERE recipient_id = auth.uid() AND read_at IS NULL;
    GET DIAGNOSTICS v_count = ROW_COUNT;
    RETURN v_count;
END $$;
COMMENT ON FUNCTION notifications_mark_all_read() IS
    'Mark all read: every unread notification of yours becomes read. Deletes nothing.';

-- Nothing is callable unless granted here.
REVOKE EXECUTE ON FUNCTION fn_signed_in_reporter(), fn_my_report_for_update(UUID, UUID),
    fn_add_evidence_descriptions(UUID, UUID, UUID, JSONB)
    FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION report_save(UUID, JSONB, JSONB, BOOLEAN), report_delete_draft(UUID),
    report_withdraw(UUID), report_add_more_evidence(UUID, TEXT, JSONB),
    notification_mark_read(UUID), notifications_mark_all_read()
    FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION report_save(UUID, JSONB, JSONB, BOOLEAN), report_delete_draft(UUID),
    report_withdraw(UUID), report_add_more_evidence(UUID, TEXT, JSONB),
    notification_mark_read(UUID), notifications_mark_all_read()
    TO authenticated;
