--
-- PostgreSQL database dump
--

\restrict KfCup5NEgK88gp2mAiBM3JiTJgqj683g28g2OUaSoWjkqIm0igYbDh4UaACFfAv

-- Dumped from database version 16.15 (Ubuntu 16.15-0ubuntu0.24.04.1)
-- Dumped by pg_dump version 16.15 (Ubuntu 16.15-0ubuntu0.24.04.1)

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: fn_account_status_change(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_account_status_change() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE v_current TEXT; v_role TEXT;
BEGIN
    IF TG_WHEN = 'BEFORE' THEN
        PERFORM fn_assert_role(NEW.changed_by, ARRAY['admin'], 'The person suspending or reactivating');
        SELECT account_status, role INTO v_current, v_role FROM users WHERE user_id = NEW.user_id;
        IF v_role = 'admin' THEN
            RAISE EXCEPTION 'Admin accounts are not managed in User Management' USING ERRCODE = 'check_violation';
        END IF;
        IF v_current = NEW.new_status THEN
            RAISE EXCEPTION 'The account is already %', v_current USING ERRCODE = 'check_violation';
        END IF;
        RETURN NEW;
    END IF;
    UPDATE users SET account_status = NEW.new_status WHERE user_id = NEW.user_id;
    RETURN NULL;
END $$;


--
-- Name: fn_assert_officer_city(uuid, uuid, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_assert_officer_city(p_officer uuid, p_report uuid, p_what text) RETURNS void
    LANGUAGE plpgsql
    AS $$
BEGIN
    PERFORM fn_assert_role(p_officer, ARRAY['authorized_officer'], p_what);
    IF NOT EXISTS (SELECT 1 FROM users u JOIN reports r ON r.city_id = u.city_id
                   WHERE u.user_id = p_officer AND r.report_id = p_report) THEN
        RAISE EXCEPTION '% must be assigned to the city that handles this report', p_what
            USING ERRCODE = 'check_violation';
    END IF;
END $$;


--
-- Name: fn_assert_role(uuid, text[], text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_assert_role(p_user uuid, p_roles text[], p_what text) RETURNS void
    LANGUAGE plpgsql
    AS $$
DECLARE v_role TEXT;
BEGIN
    SELECT role INTO v_role FROM users WHERE user_id = p_user;
    IF v_role IS NULL OR NOT (v_role = ANY (p_roles)) THEN
        RAISE EXCEPTION '% must have the % role', p_what, array_to_string(p_roles, ' or ')
            USING ERRCODE = 'check_violation';
    END IF;
END $$;


--
-- Name: fn_block_change(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_block_change() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    RAISE EXCEPTION '% rows are a permanent record and cannot be changed or deleted', TG_TABLE_NAME
        USING ERRCODE = 'integrity_constraint_violation';
END $$;


--
-- Name: fn_can_open_evidence(uuid, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_can_open_evidence(p_user uuid, p_report uuid) RETURNS boolean
    LANGUAGE sql STABLE
    AS $$
    SELECT CASE
        WHEN u.role = 'admin' THEN TRUE
        WHEN u.role = 'reporting_user' THEN r.reporter_id = u.user_id
        WHEN u.role = 'authorized_officer' AND u.city_id = r.city_id
             THEN COALESCE((SELECT a.can_open FROM evidence_access a
                             WHERE a.report_id = r.report_id AND a.officer_id = u.user_id), TRUE)
        -- Other-city officers: evidence of Verified or Resolved reports only, through the Limited Report View.
        WHEN u.role = 'authorized_officer' THEN r.status IN ('verified', 'resolved')
        ELSE FALSE END
      FROM users u CROSS JOIN reports r
     WHERE u.user_id = p_user AND r.report_id = p_report AND u.account_status = 'active'
$$;


--
-- Name: fn_case_assignee_guard(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_case_assignee_guard() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    PERFORM fn_assert_role(NEW.officer_id, ARRAY['authorized_officer'], 'A case assignee');
    RETURN NEW;
END $$;


--
-- Name: fn_case_guard(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_case_guard() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    PERFORM fn_assert_role(NEW.created_by, ARRAY['authorized_officer'], 'The case creator');
    RETURN NEW;
END $$;


--
-- Name: fn_case_report(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_case_report() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE v_status TEXT;
BEGIN
    IF TG_WHEN = 'BEFORE' THEN
        -- Only an officer with access to the report (same city) can confirm a link.
        PERFORM fn_assert_officer_city(NEW.added_by, NEW.report_id, 'The officer confirming the link');
        SELECT status INTO v_status FROM reports WHERE report_id = NEW.report_id;
        IF v_status IN ('draft', 'withdrawn', 'rejected') THEN
            RAISE EXCEPTION 'A % report cannot be linked', v_status USING ERRCODE = 'check_violation';
        END IF;
        RETURN NEW;
    END IF;
    INSERT INTO audit_logs (actor_id, action, report_id, details)
    VALUES (NEW.added_by, 'link_confirmed', NEW.report_id,
            'Linked to ' || (SELECT case_no FROM cases WHERE case_id = NEW.case_id));
    INSERT INTO notifications (recipient_id, type, title, body, report_id)
    SELECT a.officer_id, 'case_updated', 'Case updated',
           (SELECT reference_no FROM reports WHERE report_id = NEW.report_id) || ' was linked to '
           || (SELECT case_no FROM cases WHERE case_id = NEW.case_id) || '.', NEW.report_id
      FROM case_assignees a WHERE a.case_id = NEW.case_id AND a.officer_id <> NEW.added_by;
    RETURN NULL;
END $$;


--
-- Name: fn_current_actor(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_current_actor() RETURNS uuid
    LANGUAGE sql STABLE
    AS $$
    SELECT NULLIF(current_setting('app.user_id', TRUE), '')::uuid
$$;


--
-- Name: fn_dismissal(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_dismissal() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF TG_OP = 'INSERT' AND TG_WHEN = 'BEFORE' THEN
        PERFORM fn_assert_officer_city(NEW.dismissed_by, NEW.source_report_id, 'The officer dismissing a suggestion');
        RETURN NEW;
    ELSIF TG_OP = 'INSERT' THEN
        INSERT INTO audit_logs (actor_id, action, report_id, details)
        VALUES (NEW.dismissed_by, 'suggestion_dismissed', NEW.source_report_id,
                'Dismissed ' || (SELECT reference_no FROM reports WHERE report_id = NEW.suggested_report_id)
                || '. Reason: ' || NEW.reason);
        RETURN NULL;
    ELSIF TG_OP = 'DELETE' THEN
        -- Undo restores the suggestion; the audit trail keeps both decisions.
        INSERT INTO audit_logs (actor_id, action, report_id, details)
        VALUES (COALESCE(fn_current_actor(), OLD.dismissed_by), 'suggestion_restored', OLD.source_report_id,
                'Restored ' || (SELECT reference_no FROM reports WHERE report_id = OLD.suggested_report_id));
        RETURN NULL;
    END IF;
    RAISE EXCEPTION 'A dismissal cannot be edited; Undo removes it' USING ERRCODE = 'check_violation';
END $$;


--
-- Name: fn_evidence_access(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_evidence_access() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE v_role TEXT; v_name TEXT;
BEGIN
    IF TG_WHEN = 'BEFORE' THEN
        -- Switches exist only for officers of the report's city (team decision, Dec 6).
        PERFORM fn_assert_officer_city(NEW.officer_id, NEW.report_id, 'The officer of an evidence switch');
        SELECT role INTO v_role FROM users WHERE user_id = NEW.updated_by;
        IF v_role = 'authorized_officer' THEN
            PERFORM fn_assert_officer_city(NEW.updated_by, NEW.report_id, 'The officer saving access');
        ELSIF v_role IS DISTINCT FROM 'admin' THEN
            RAISE EXCEPTION 'Only personnel can change evidence access' USING ERRCODE = 'check_violation';
        END IF;
        NEW.updated_at := now();
        RETURN NEW;
    END IF;
    SELECT full_name INTO v_name FROM personnel_profiles WHERE user_id = NEW.officer_id;
    INSERT INTO audit_logs (actor_id, action, report_id, details)
    VALUES (NEW.updated_by, 'access_changed', NEW.report_id,
            COALESCE(v_name, 'Officer') || CASE WHEN NEW.can_open THEN ' can open the evidence' ELSE ' can no longer open the evidence' END);
    RETURN NULL;
END $$;


--
-- Name: fn_evidence_guard(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_evidence_guard() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_status TEXT; v_owner UUID; v_req RECORD;
BEGIN
    IF TG_OP = 'INSERT' THEN
        SELECT status, reporter_id INTO v_status, v_owner FROM reports WHERE report_id = NEW.report_id;
        IF NEW.uploaded_by <> v_owner THEN
            RAISE EXCEPTION 'Only the report owner uploads evidence' USING ERRCODE = 'check_violation';
        END IF;
        IF NEW.request_id IS NULL THEN
            IF v_status <> 'draft' THEN
                RAISE EXCEPTION 'After submission, evidence is added only through Add More Evidence'
                    USING ERRCODE = 'check_violation';
            END IF;
        ELSE
            SELECT * INTO v_req FROM information_requests WHERE request_id = NEW.request_id;
            IF v_req.report_id <> NEW.report_id OR v_status <> 'needs_more_information'
               OR v_req.responded_at IS NOT NULL OR v_req.due_at <= now() THEN
                RAISE EXCEPTION 'Add More Evidence is open only while the request is open and before its deadline'
                    USING ERRCODE = 'check_violation';
            END IF;
        END IF;
        RETURN NEW;
    END IF;
    -- UPDATE or DELETE: only while the report is still a draft (or the draft itself is being deleted).
    SELECT status INTO v_status FROM reports WHERE report_id = OLD.report_id;
    IF v_status IS NOT NULL AND v_status <> 'draft' THEN
        RAISE EXCEPTION 'Evidence cannot be changed or removed after submission'
            USING ERRCODE = 'integrity_constraint_violation';
    END IF;
    RETURN CASE WHEN TG_OP = 'DELETE' THEN OLD ELSE NEW END;
END $$;


--
-- Name: fn_first_screening(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_first_screening() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF TG_WHEN = 'BEFORE' THEN
        PERFORM fn_assert_officer_city(NEW.officer_id, NEW.report_id, 'The screening officer');
        IF (SELECT status FROM reports WHERE report_id = NEW.report_id) <> 'under_review' THEN
            RAISE EXCEPTION 'Only a report Under Review can be screened' USING ERRCODE = 'check_violation';
        END IF;
        IF EXISTS (SELECT 1 FROM first_screenings f
                    WHERE f.report_id = NEW.report_id
                      AND NOT EXISTS (SELECT 1 FROM second_screenings s WHERE s.screening_id = f.screening_id)) THEN
            RAISE EXCEPTION 'This report is already waiting for second screening' USING ERRCODE = 'check_violation';
        END IF;
        RETURN NEW;
    END IF;
    INSERT INTO report_events (report_id, event_type, status_after, actor_id, message, visible_to_reporter)
    VALUES (NEW.report_id, 'first_screening_passed', NULL, NEW.officer_id,
            'All 5 checks completed. Waiting for second screening.', FALSE);
    RETURN NULL;
END $$;


--
-- Name: fn_info_request_after(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_info_request_after() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE v_ref TEXT; v_owner UUID;
BEGIN
    SELECT reference_no, reporter_id INTO v_ref, v_owner FROM reports WHERE report_id = NEW.report_id;
    IF TG_OP = 'INSERT' THEN
        PERFORM set_config('app.user_id', NEW.requested_by::text, TRUE);
        UPDATE reports SET status = 'needs_more_information' WHERE report_id = NEW.report_id;
    ELSIF OLD.responded_at IS NULL AND NEW.responded_at IS NOT NULL THEN
        PERFORM set_config('app.user_id', v_owner::text, TRUE);
        UPDATE reports SET status = 'under_review' WHERE report_id = NEW.report_id;
        PERFORM fn_notify(NEW.requested_by, 'reporter_replied', 'Additional information received',
                          'The reporter replied to your request on ' || v_ref || '.', NEW.report_id);
        PERFORM fn_notify(v_owner, 'info_received_by_officer', 'Information sent',
                          'Your additional information for ' || v_ref || ' was received.', NEW.report_id);
    END IF;
    RETURN NULL;
END $$;


--
-- Name: fn_info_request_before(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_info_request_before() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE v_status TEXT;
BEGIN
    IF TG_OP = 'INSERT' THEN
        PERFORM fn_assert_officer_city(NEW.requested_by, NEW.report_id, 'The officer requesting information');
        SELECT status INTO v_status FROM reports WHERE report_id = NEW.report_id;
        IF v_status <> 'under_review' THEN
            RAISE EXCEPTION 'Information can be requested only while the report is Under Review'
                USING ERRCODE = 'check_violation';
        END IF;
        NEW.requested_at := now();
        NEW.due_at := NEW.requested_at + INTERVAL '3 days';
        IF NEW.responded_at IS NOT NULL THEN
            RAISE EXCEPTION 'A new request cannot already be answered' USING ERRCODE = 'check_violation';
        END IF;
        RETURN NEW;
    END IF;
    IF OLD.responded_at IS NOT NULL
       OR NEW.report_id <> OLD.report_id OR NEW.requested_by <> OLD.requested_by
       OR NEW.reason <> OLD.reason OR NEW.info_needed <> OLD.info_needed
       OR NEW.guidance_message IS DISTINCT FROM OLD.guidance_message
       OR NEW.requested_at <> OLD.requested_at OR NEW.due_at <> OLD.due_at THEN
        RAISE EXCEPTION 'A request can only be answered once, and its details cannot change'
            USING ERRCODE = 'check_violation';
    END IF;
    IF NEW.responded_at IS NOT NULL AND NEW.response_text IS NULL
       AND NOT EXISTS (SELECT 1 FROM evidence_files WHERE request_id = NEW.request_id) THEN
        RAISE EXCEPTION 'Add More Evidence needs at least one file or a written response'
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NEW;
END $$;


--
-- Name: fn_next_reference_no(timestamp with time zone); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_next_reference_no(p_at timestamp with time zone) RETURNS character varying
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_year SMALLINT := EXTRACT(YEAR FROM (p_at AT TIME ZONE 'Asia/Manila'))::SMALLINT;
    v_no   INTEGER;
BEGIN
    INSERT INTO reference_counters (year, last_number) VALUES (v_year, 1)
    ON CONFLICT (year) DO UPDATE SET last_number = reference_counters.last_number + 1
    RETURNING last_number INTO v_no;
    RETURN 'ITP-' || v_year || '-' || lpad(v_no::text, 4, '0');
END $$;


--
-- Name: fn_notify(uuid, text, text, text, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_notify(p_recipient uuid, p_type text, p_title text, p_body text, p_report uuid) RETURNS void
    LANGUAGE sql
    AS $$
    INSERT INTO notifications (recipient_id, type, title, body, report_id)
    VALUES (p_recipient, p_type, p_title, p_body, p_report);
$$;


--
-- Name: fn_personnel_profile_guard(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_personnel_profile_guard() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    PERFORM fn_assert_role(NEW.user_id, ARRAY['authorized_officer', 'admin'], 'A personnel profile');
    IF NEW.created_by IS NOT NULL THEN
        PERFORM fn_assert_role(NEW.created_by, ARRAY['admin'], 'The creator of an officer account');
    END IF;
    RETURN NEW;
END $$;


--
-- Name: fn_rejection(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_rejection() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF TG_WHEN = 'BEFORE' THEN
        PERFORM fn_assert_officer_city(NEW.rejected_by, NEW.report_id, 'The rejecting officer');
        IF (SELECT status FROM reports WHERE report_id = NEW.report_id) NOT IN ('under_review', 'needs_more_information') THEN
            RAISE EXCEPTION 'Only a report Under Review or Needs More Information can be rejected'
                USING ERRCODE = 'check_violation';
        END IF;
        RETURN NEW;
    END IF;
    PERFORM set_config('app.user_id', NEW.rejected_by::text, TRUE);
    UPDATE reports SET status = 'rejected' WHERE report_id = NEW.report_id;
    RETURN NULL;
END $$;


--
-- Name: fn_report_title(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_report_title(p_description text) RETURNS character varying
    LANGUAGE plpgsql IMMUTABLE
    AS $_$
DECLARE v TEXT; v_cut TEXT;
BEGIN
    v := btrim(regexp_replace(COALESCE(p_description, ''), '\s+', ' ', 'g'));
    IF v = '' THEN
        RETURN NULL;
    END IF;
    IF char_length(v) <= 50 THEN
        RETURN v;
    END IF;
    v_cut := left(v, 50);
    IF substr(v, 51, 1) <> ' ' THEN
        v_cut := regexp_replace(v_cut, '\s+\S*$', '');   -- drop the word that the 50th character cuts
    END IF;
    RETURN rtrim(v_cut) || '…';
END $_$;


--
-- Name: fn_reporting_profile_guard(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_reporting_profile_guard() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    PERFORM fn_assert_role(NEW.user_id, ARRAY['reporting_user'], 'A reporting user profile');
    RETURN NEW;
END $$;


--
-- Name: fn_reports_after(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_reports_after() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_old    TEXT := CASE WHEN TG_OP = 'INSERT' THEN 'draft' ELSE OLD.status END;
    v_actor  UUID := COALESCE(fn_current_actor(), NEW.reporter_id);
    v_event  TEXT;
    v_msg    TEXT;
    v_req    RECORD;
    v_files  INTEGER;
    v_title  TEXT;
    v_body   TEXT;
    v_ntype  TEXT;
    v_reason TEXT;
BEGIN
    IF NEW.status = v_old THEN
        RETURN NULL;
    END IF;

    CASE NEW.status
    WHEN 'submitted' THEN
        v_event := 'submitted'; v_msg := 'Your report was received and is waiting for review.';
        v_actor := NEW.reporter_id;
        v_ntype := 'report_submitted'; v_title := 'Report submitted';
        v_body := NEW.reference_no || ' was received and is waiting for review.';
        -- Officers of the handling city are told about the new report.
        INSERT INTO notifications (recipient_id, type, title, body, report_id)
        SELECT u.user_id, 'new_report', 'New report submitted', NEW.reference_no || ' was filed in ' || c.name || '.', NEW.report_id
          FROM users u JOIN cities c ON c.city_id = NEW.city_id
         WHERE u.role = 'authorized_officer' AND u.city_id = NEW.city_id AND u.account_status = 'active';
    WHEN 'under_review' THEN
        SELECT * INTO v_req FROM information_requests
         WHERE report_id = NEW.report_id ORDER BY requested_at DESC LIMIT 1;
        IF v_old = 'needs_more_information' AND v_req.responded_at IS NOT NULL THEN
            SELECT count(*) INTO v_files FROM evidence_files WHERE request_id = v_req.request_id;
            v_event := 'info_provided';
            v_msg := 'You added ' || v_files || CASE WHEN v_files = 1 THEN ' file' ELSE ' files' END;
            v_actor := NEW.reporter_id;
        ELSE
            v_event := 'review_started'; v_msg := 'An Authorized Officer is reviewing your report.';
        END IF;
        v_ntype := 'status_under_review'; v_title := 'Report under review';
        v_body := NEW.reference_no || ' is now Under Review.';
    WHEN 'needs_more_information' THEN
        SELECT * INTO v_req FROM information_requests
         WHERE report_id = NEW.report_id AND responded_at IS NULL ORDER BY requested_at DESC LIMIT 1;
        v_event := 'info_requested'; v_msg := v_req.reason;
        v_ntype := 'status_needs_more_information'; v_title := 'Needs More Information';
        v_body := NEW.reference_no || ' needs more information. Respond by '
                  || to_char(v_req.due_at AT TIME ZONE 'Asia/Manila', 'Mon FMDD') || '.';
    WHEN 'verified' THEN
        v_event := 'verified'; v_msg := 'Your report was verified and is ready for monitoring.';
        v_ntype := 'status_verified'; v_title := 'Report verified';
        v_body := NEW.reference_no || ' was verified.';
        INSERT INTO incident_records (report_id) VALUES (NEW.report_id);
    WHEN 'rejected' THEN
        SELECT rr.name INTO v_reason FROM report_rejections x JOIN rejection_reasons rr ON rr.reason_id = x.reason_id
         WHERE x.report_id = NEW.report_id;
        v_event := 'rejected'; v_msg := 'Reason: ' || v_reason;
        v_ntype := 'status_rejected'; v_title := 'Report rejected';
        v_body := NEW.reference_no || ' was rejected.';
    WHEN 'resolved' THEN
        v_event := 'resolved'; v_msg := 'Your report was resolved.';
        v_ntype := 'status_resolved'; v_title := 'Report resolved';
        v_body := NEW.reference_no || ' has been resolved.';
    WHEN 'withdrawn' THEN
        v_event := 'withdrawn'; v_msg := 'The report was withdrawn by the reporter.';
        v_actor := NEW.reporter_id;
    ELSE
        RETURN NULL;
    END CASE;

    INSERT INTO report_events (report_id, event_type, status_after, actor_id, message, visible_to_reporter)
    VALUES (NEW.report_id, v_event, NEW.status, v_actor, v_msg, TRUE);

    IF v_ntype IS NOT NULL THEN
        PERFORM fn_notify(NEW.reporter_id, v_ntype, v_title, v_body, NEW.report_id);
    END IF;
    RETURN NULL;
END $$;


--
-- Name: fn_reports_before(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_reports_before() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_needs_text BOOLEAN;
    v_ok BOOLEAN;
BEGIN
    IF TG_OP = 'INSERT' THEN
        PERFORM fn_assert_role(NEW.reporter_id, ARRAY['reporting_user'], 'The report owner');
        IF NEW.status NOT IN ('draft', 'submitted') THEN
            RAISE EXCEPTION 'A new report must be a draft or submitted' USING ERRCODE = 'check_violation';
        END IF;
        IF NEW.status = 'submitted' THEN
            NEW.submitted_at := COALESCE(NEW.submitted_at, now());
            NEW.reference_no := fn_next_reference_no(NEW.submitted_at);
        END IF;
    ELSE
        IF NEW.reporter_id <> OLD.reporter_id OR NEW.created_at <> OLD.created_at THEN
            RAISE EXCEPTION 'The report owner and creation date cannot change' USING ERRCODE = 'check_violation';
        END IF;
        -- After submission the content is read-only for everyone (only status and priority change).
        IF OLD.status <> 'draft' AND (
               NEW.category_id IS DISTINCT FROM OLD.category_id
            OR NEW.category_other_text IS DISTINCT FROM OLD.category_other_text
            OR NEW.title IS DISTINCT FROM OLD.title
            OR NEW.incident_at IS DISTINCT FROM OLD.incident_at
            OR NEW.description IS DISTINCT FROM OLD.description
            OR NEW.city_id IS DISTINCT FROM OLD.city_id
            OR NEW.incident_platform IS DISTINCT FROM OLD.incident_platform
            OR NEW.suspect_name IS DISTINCT FROM OLD.suspect_name
            OR NEW.suspect_contact_number IS DISTINCT FROM OLD.suspect_contact_number
            OR NEW.ewallet_provider IS DISTINCT FROM OLD.ewallet_provider
            OR NEW.evidence_note IS DISTINCT FROM OLD.evidence_note
            OR NEW.platform_other_text IS DISTINCT FROM OLD.platform_other_text
            OR NEW.suspect_link IS DISTINCT FROM OLD.suspect_link
            OR NEW.amount_lost IS DISTINCT FROM OLD.amount_lost
            OR NEW.reference_no IS DISTINCT FROM OLD.reference_no
            OR NEW.submitted_at IS DISTINCT FROM OLD.submitted_at) THEN
            RAISE EXCEPTION 'A submitted report cannot be edited' USING ERRCODE = 'check_violation';
        END IF;

        IF NEW.status <> OLD.status THEN
            v_ok := (OLD.status, NEW.status) IN (
                ('draft', 'submitted'),
                ('submitted', 'under_review'), ('submitted', 'withdrawn'),
                ('under_review', 'needs_more_information'), ('under_review', 'verified'), ('under_review', 'rejected'),
                ('needs_more_information', 'under_review'), ('needs_more_information', 'rejected'),
                ('verified', 'resolved'));
            IF NOT v_ok THEN
                RAISE EXCEPTION 'Status cannot change from % to %', OLD.status, NEW.status
                    USING ERRCODE = 'check_violation';
            END IF;
            IF NEW.status = 'submitted' THEN
                NEW.submitted_at := now();
                NEW.reference_no := fn_next_reference_no(NEW.submitted_at);
            ELSIF NEW.status = 'withdrawn' THEN
                NEW.withdrawn_at := COALESCE(NEW.withdrawn_at, now());
            ELSIF NEW.status = 'needs_more_information' AND NOT EXISTS (
                    SELECT 1 FROM information_requests
                     WHERE report_id = NEW.report_id AND responded_at IS NULL AND due_at > now()) THEN
                RAISE EXCEPTION 'Needs More Information requires an open request' USING ERRCODE = 'check_violation';
            ELSIF NEW.status = 'verified' AND NOT EXISTS (
                    SELECT 1 FROM first_screenings f JOIN second_screenings s ON s.screening_id = f.screening_id
                     WHERE f.report_id = NEW.report_id AND s.decision = 'approved') THEN
                RAISE EXCEPTION 'Verified requires the officer''s first screening and the Admin''s approval'
                    USING ERRCODE = 'check_violation';
            ELSIF NEW.status = 'rejected' AND NOT EXISTS (
                    SELECT 1 FROM report_rejections WHERE report_id = NEW.report_id) THEN
                RAISE EXCEPTION 'Rejected requires a rejection reason and explanation' USING ERRCODE = 'check_violation';
            ELSIF NEW.status = 'resolved' AND NOT EXISTS (
                    SELECT 1 FROM report_resolutions WHERE report_id = NEW.report_id) THEN
                RAISE EXCEPTION 'Resolved requires a resolution record' USING ERRCODE = 'check_violation';
            END IF;
        ELSIF NEW.withdrawn_at IS DISTINCT FROM OLD.withdrawn_at THEN
            RAISE EXCEPTION 'withdrawn_at changes only with the status' USING ERRCODE = 'check_violation';
        END IF;
        NEW.updated_at := now();
    END IF;

    -- Other (Specify) needs the typed text; other categories must not carry it.
    IF NEW.category_id IS NOT NULL THEN
        SELECT requires_specification INTO v_needs_text FROM incident_categories WHERE category_id = NEW.category_id;
        IF NOT v_needs_text AND NEW.category_other_text IS NOT NULL THEN
            RAISE EXCEPTION 'Only Other (Specify) takes a specification' USING ERRCODE = 'check_violation';
        END IF;
        IF v_needs_text AND NEW.status <> 'draft' AND COALESCE(btrim(NEW.category_other_text), '') = '' THEN
            RAISE EXCEPTION 'Other (Specify) needs the incident type to be typed' USING ERRCODE = 'check_violation';
        END IF;
    END IF;
    RETURN NEW;
END $$;


--
-- Name: fn_reports_delete_guard(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_reports_delete_guard() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF OLD.status <> 'draft' THEN
        RAISE EXCEPTION 'Only drafts can be deleted. Submitted reports are withdrawn; officers resolve or reject.'
            USING ERRCODE = 'integrity_constraint_violation';
    END IF;
    RETURN OLD;
END $$;


--
-- Name: fn_reports_title(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_reports_title() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF TG_OP = 'INSERT' OR OLD.status = 'draft' THEN
        NEW.title := fn_report_title(NEW.description);
    END IF;
    RETURN NEW;
END $$;


--
-- Name: fn_resolution(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_resolution() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF TG_WHEN = 'BEFORE' THEN
        PERFORM fn_assert_officer_city(NEW.resolved_by, NEW.report_id, 'The resolving officer');
        IF (SELECT status FROM reports WHERE report_id = NEW.report_id) <> 'verified' THEN
            RAISE EXCEPTION 'Only a Verified report can be resolved' USING ERRCODE = 'check_violation';
        END IF;
        RETURN NEW;
    END IF;
    PERFORM set_config('app.user_id', NEW.resolved_by::text, TRUE);
    UPDATE reports SET status = 'resolved' WHERE report_id = NEW.report_id;
    RETURN NULL;
END $$;


--
-- Name: fn_second_screening(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_second_screening() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE v_report UUID; v_officer UUID; v_ref TEXT;
BEGIN
    SELECT f.report_id, f.officer_id, r.reference_no INTO v_report, v_officer, v_ref
      FROM first_screenings f JOIN reports r ON r.report_id = f.report_id
     WHERE f.screening_id = NEW.screening_id;
    IF TG_WHEN = 'BEFORE' THEN
        PERFORM fn_assert_role(NEW.admin_id, ARRAY['admin'], 'The second screener');
        IF (SELECT status FROM reports WHERE report_id = v_report) <> 'under_review' THEN
            RAISE EXCEPTION 'Only a report Under Review can be decided' USING ERRCODE = 'check_violation';
        END IF;
        RETURN NEW;
    END IF;
    PERFORM set_config('app.user_id', NEW.admin_id::text, TRUE);
    IF NEW.decision = 'approved' THEN
        UPDATE reports SET status = 'verified' WHERE report_id = v_report;
        PERFORM fn_notify(v_officer, 'final_review_complete', 'Final review complete',
                          v_ref || ' passed second screening and is now Verified.', v_report);
    ELSE
        INSERT INTO report_events (report_id, event_type, status_after, actor_id, message, visible_to_reporter)
        VALUES (v_report, 'returned_to_officer', NULL, NEW.admin_id, NEW.return_reason, FALSE);
        PERFORM fn_notify(v_officer, 'returned_to_officer', 'Report returned to you',
                          v_ref || ' was returned after second screening. Reason: ' || NEW.return_reason, v_report);
    END IF;
    RETURN NULL;
END $$;


--
-- Name: fn_set_updated_at(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_set_updated_at() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    NEW.updated_at := now();
    RETURN NEW;
END $$;


--
-- Name: fn_users_guard(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_users_guard() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NEW.role <> OLD.role THEN
        RAISE EXCEPTION 'An account role cannot be changed' USING ERRCODE = 'check_violation';
    END IF;
    RETURN NEW;
END $$;


--
-- Name: fn_users_password_history(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_users_password_history() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NEW.password_hash IS NOT NULL AND (TG_OP = 'INSERT' OR NEW.password_hash IS DISTINCT FROM OLD.password_hash) THEN
        INSERT INTO password_history (user_id, password_hash) VALUES (NEW.user_id, NEW.password_hash);
    END IF;
    RETURN NULL;
END $$;


--
-- Name: fn_verification_code_replace(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_verification_code_replace() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    UPDATE verification_codes
       SET invalidated_at = NEW.created_at
     WHERE subject_email = NEW.subject_email AND purpose = NEW.purpose
       AND consumed_at IS NULL AND invalidated_at IS NULL;
    RETURN NEW;
END $$;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: account_status_changes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.account_status_changes (
    change_id bigint NOT NULL,
    user_id uuid NOT NULL,
    new_status character varying(10) NOT NULL,
    reason character varying(100),
    details character varying(500),
    changed_by uuid NOT NULL,
    changed_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ck_asc_reason CHECK ((((new_status)::text <> 'suspended'::text) OR ((reason IS NOT NULL) AND (btrim((reason)::text) <> ''::text)))),
    CONSTRAINT ck_asc_status CHECK (((new_status)::text = ANY ((ARRAY['active'::character varying, 'suspended'::character varying])::text[])))
);


--
-- Name: TABLE account_status_changes; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.account_status_changes IS 'History of Suspend Account and Reactivate actions by the Admin. The Suspended tab shows the latest suspension reason and date.';


--
-- Name: COLUMN account_status_changes.change_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.account_status_changes.change_id IS 'Unique ID of the change.';


--
-- Name: COLUMN account_status_changes.user_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.account_status_changes.user_id IS 'Account that was suspended or reactivated (Reporting User or officer, never an Admin).';


--
-- Name: COLUMN account_status_changes.new_status; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.account_status_changes.new_status IS 'suspended or active.';


--
-- Name: COLUMN account_status_changes.reason; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.account_status_changes.reason IS 'Required for a suspension, e.g. Confirmed dummy account.';


--
-- Name: COLUMN account_status_changes.details; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.account_status_changes.details IS 'Optional details for the record.';


--
-- Name: COLUMN account_status_changes.changed_by; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.account_status_changes.changed_by IS 'Admin who made the change.';


--
-- Name: COLUMN account_status_changes.changed_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.account_status_changes.changed_at IS 'When the change was made.';


--
-- Name: account_status_changes_change_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.account_status_changes ALTER COLUMN change_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.account_status_changes_change_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: audit_logs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.audit_logs (
    log_id bigint NOT NULL,
    actor_id uuid,
    action character varying(25) NOT NULL,
    report_id uuid,
    evidence_id uuid,
    details character varying(500),
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ck_audit_logs_action CHECK (((action)::text = ANY ((ARRAY['evidence_opened'::character varying, 'access_blocked'::character varying, 'access_changed'::character varying, 'link_confirmed'::character varying, 'suggestion_dismissed'::character varying, 'suggestion_restored'::character varying])::text[])))
);


--
-- Name: TABLE audit_logs; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.audit_logs IS 'Append-only audit trail: evidence opened, blocked access attempts, access switch changes, and link and dismissal decisions (Access Log).';


--
-- Name: COLUMN audit_logs.log_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.audit_logs.log_id IS 'Unique ID of the entry.';


--
-- Name: COLUMN audit_logs.actor_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.audit_logs.actor_id IS 'Account that acted or was blocked.';


--
-- Name: COLUMN audit_logs.action; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.audit_logs.action IS 'evidence_opened, access_blocked, access_changed, link_confirmed, suggestion_dismissed or suggestion_restored.';


--
-- Name: COLUMN audit_logs.report_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.audit_logs.report_id IS 'Report concerned.';


--
-- Name: COLUMN audit_logs.evidence_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.audit_logs.evidence_id IS 'Evidence file concerned, if any.';


--
-- Name: COLUMN audit_logs.details; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.audit_logs.details IS 'Extra detail, e.g. dismissal reason, blocked: officer from Makati City.';


--
-- Name: COLUMN audit_logs.created_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.audit_logs.created_at IS 'When it happened.';


--
-- Name: audit_logs_log_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.audit_logs ALTER COLUMN log_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.audit_logs_log_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: authorities; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.authorities (
    authority_id smallint NOT NULL,
    name character varying(80) NOT NULL,
    short_name character varying(20) NOT NULL,
    description character varying(120) NOT NULL,
    contact_details character varying(255),
    sort_order smallint NOT NULL
);


--
-- Name: TABLE authorities; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.authorities IS 'Reporting authorities listed in Reporting Guide Step 3 (official contact details only).';


--
-- Name: COLUMN authorities.authority_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.authorities.authority_id IS 'Unique ID of the authority.';


--
-- Name: COLUMN authorities.name; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.authorities.name IS 'Full name, e.g. PNP Anti-Cybercrime Group.';


--
-- Name: COLUMN authorities.short_name; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.authorities.short_name IS 'Short label used in the guide summary, e.g. PNP-ACG, BSP.';


--
-- Name: COLUMN authorities.description; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.authorities.description IS 'One-line description, e.g. Online scams and cybercrime.';


--
-- Name: COLUMN authorities.contact_details; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.authorities.contact_details IS 'Official contact details shown in the app (phone, email or website), taken from each agency''s official website.';


--
-- Name: COLUMN authorities.sort_order; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.authorities.sort_order IS 'Default display order (recommended ones are listed first by the app).';


--
-- Name: authorities_authority_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.authorities ALTER COLUMN authority_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.authorities_authority_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: case_assignees; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.case_assignees (
    case_id uuid NOT NULL,
    officer_id uuid NOT NULL,
    assigned_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE case_assignees; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.case_assignees IS 'Junction: personnel assigned to a case (notified when a report is linked; shown as Assigned case on Personnel Access).';


--
-- Name: COLUMN case_assignees.case_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.case_assignees.case_id IS 'Case.';


--
-- Name: COLUMN case_assignees.officer_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.case_assignees.officer_id IS 'Assigned Authorized Officer.';


--
-- Name: COLUMN case_assignees.assigned_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.case_assignees.assigned_at IS 'When the officer was assigned.';


--
-- Name: case_no_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.case_no_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    MAXVALUE 99999
    CACHE 1;


--
-- Name: case_reports; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.case_reports (
    case_id uuid NOT NULL,
    report_id uuid NOT NULL,
    is_original boolean DEFAULT false NOT NULL,
    added_by uuid NOT NULL,
    added_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE case_reports; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.case_reports IS 'Junction: reports grouped in a case. A report belongs to at most one case, and a confirmed link cannot be removed.';


--
-- Name: COLUMN case_reports.case_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.case_reports.case_id IS 'Case.';


--
-- Name: COLUMN case_reports.report_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.case_reports.report_id IS 'Report in the case (unique: one case per report).';


--
-- Name: COLUMN case_reports.is_original; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.case_reports.is_original IS 'TRUE for the first report of the case (Original indicator). One per case.';


--
-- Name: COLUMN case_reports.added_by; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.case_reports.added_by IS 'Officer who confirmed the link.';


--
-- Name: COLUMN case_reports.added_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.case_reports.added_at IS 'When the report was linked (case activity).';


--
-- Name: cases; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.cases (
    case_id uuid DEFAULT gen_random_uuid() NOT NULL,
    case_no character varying(10) DEFAULT ('CASE-'::text || lpad((nextval('public.case_no_seq'::regclass))::text, 3, '0'::text)) NOT NULL,
    title character varying(150),
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ck_cases_no CHECK (((case_no)::text ~ '^CASE-[0-9]{3,5}$'::text))
);


--
-- Name: TABLE cases; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.cases IS 'A group of reports that personnel confirmed to be related (created by the first Confirm Link). It never merges or changes the reports.';


--
-- Name: COLUMN cases.case_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.cases.case_id IS 'Unique ID of the case.';


--
-- Name: COLUMN cases.case_no; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.cases.case_no IS 'Case number, format CASE-NNN (e.g. CASE-021).';


--
-- Name: COLUMN cases.title; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.cases.title IS 'Case title, e.g. Fake loan app campaign. NEEDS CONFIRMATION: no screen says who enters it.';


--
-- Name: COLUMN cases.created_by; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.cases.created_by IS 'Officer whose confirmed link created the case.';


--
-- Name: COLUMN cases.created_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.cases.created_at IS 'When the case was created.';


--
-- Name: category_authorities; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.category_authorities (
    category_id smallint NOT NULL,
    authority_id smallint NOT NULL
);


--
-- Name: TABLE category_authorities; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.category_authorities IS 'Junction: the two authorities marked Recommended for each incident category (Reporting Guide Step 3).';


--
-- Name: COLUMN category_authorities.category_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.category_authorities.category_id IS 'Incident category.';


--
-- Name: COLUMN category_authorities.authority_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.category_authorities.authority_id IS 'Authority recommended for that category.';


--
-- Name: cities; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.cities (
    city_id smallint NOT NULL,
    name character varying(60) NOT NULL,
    lgu_type character varying(12) NOT NULL,
    police_station_name character varying(120) NOT NULL,
    CONSTRAINT ck_cities_lgu_type CHECK (((lgu_type)::text = ANY ((ARRAY['City'::character varying, 'Municipality'::character varying])::text[])))
);


--
-- Name: TABLE cities; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.cities IS 'NCR / Metro Manila cities and the municipality of Pateros used in the demo. Each one has a designated police-station placeholder. Officers are assigned to one; reports are handled by one.';


--
-- Name: COLUMN cities.city_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.cities.city_id IS 'Unique ID of the city or municipality.';


--
-- Name: COLUMN cities.name; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.cities.name IS 'Display name, e.g. Quezon City, Manila, Pateros.';


--
-- Name: COLUMN cities.lgu_type; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.cities.lgu_type IS 'City or Municipality (Pateros is the only municipality).';


--
-- Name: COLUMN cities.police_station_name; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.cities.police_station_name IS 'Designated police-station placeholder for the demo, e.g. Makati City Police Station (demo placeholder).';


--
-- Name: cities_city_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.cities ALTER COLUMN city_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.cities_city_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: evidence_access; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.evidence_access (
    report_id uuid NOT NULL,
    officer_id uuid NOT NULL,
    can_open boolean NOT NULL,
    updated_by uuid NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE evidence_access; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.evidence_access IS 'Changeable switches in Who can open this evidence (Manage Evidence & Access), one per officer and report. Fixed switches are not stored: the owner always sees their own report, the Admin all reports. No row means the officer of the report''s city can open it.';


--
-- Name: COLUMN evidence_access.report_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.evidence_access.report_id IS 'Report whose evidence is controlled.';


--
-- Name: COLUMN evidence_access.officer_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.evidence_access.officer_id IS 'Officer of the report''s city the switch applies to. Officers of other cities see evidence only through the Limited Report View.';


--
-- Name: COLUMN evidence_access.can_open; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.evidence_access.can_open IS 'Switch state: TRUE can open, FALSE blocked.';


--
-- Name: COLUMN evidence_access.updated_by; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.evidence_access.updated_by IS 'Who saved the switch with Save Access: the Admin or an officer of the report''s city (team decision, Dec 6). Each save is also written to audit_logs (Access Log).';


--
-- Name: COLUMN evidence_access.updated_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.evidence_access.updated_at IS 'When the switch was saved.';


--
-- Name: evidence_files; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.evidence_files (
    evidence_id uuid DEFAULT gen_random_uuid() NOT NULL,
    report_id uuid NOT NULL,
    request_id uuid,
    file_name character varying(255) NOT NULL,
    file_type character varying(4) NOT NULL,
    file_size_bytes integer NOT NULL,
    storage_key character varying(500) NOT NULL,
    uploaded_by uuid NOT NULL,
    uploaded_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ck_evidence_files_size CHECK (((file_size_bytes >= 1) AND (file_size_bytes <= 10485760))),
    CONSTRAINT ck_evidence_files_type CHECK (((file_type)::text = ANY ((ARRAY['PNG'::character varying, 'JPG'::character varying, 'PDF'::character varying])::text[])))
);


--
-- Name: TABLE evidence_files; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.evidence_files IS 'Evidence attached to a report on the form or later through Add More Evidence. Files cannot be changed or removed after the report is submitted.';


--
-- Name: COLUMN evidence_files.evidence_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.evidence_files.evidence_id IS 'Unique ID of the file.';


--
-- Name: COLUMN evidence_files.report_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.evidence_files.report_id IS 'Report the file belongs to.';


--
-- Name: COLUMN evidence_files.request_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.evidence_files.request_id IS 'Set when the file answered a Request Additional Information (shown as Added after request).';


--
-- Name: COLUMN evidence_files.file_name; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.evidence_files.file_name IS 'Original file name, e.g. gcash-receipt.jpg.';


--
-- Name: COLUMN evidence_files.file_type; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.evidence_files.file_type IS 'PNG, JPG (JPG/JPEG) or PDF.';


--
-- Name: COLUMN evidence_files.file_size_bytes; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.evidence_files.file_size_bytes IS 'Size in bytes, at most 10 MB (10,485,760 bytes).';


--
-- Name: COLUMN evidence_files.storage_key; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.evidence_files.storage_key IS 'Location of the file in file storage. The file itself is not stored in the database.';


--
-- Name: COLUMN evidence_files.uploaded_by; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.evidence_files.uploaded_by IS 'Reporting User who uploaded it.';


--
-- Name: COLUMN evidence_files.uploaded_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.evidence_files.uploaded_at IS 'Upload date shown in the evidence list.';


--
-- Name: first_screenings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.first_screenings (
    screening_id uuid DEFAULT gen_random_uuid() NOT NULL,
    report_id uuid NOT NULL,
    officer_id uuid NOT NULL,
    chk_information_reviewed boolean NOT NULL,
    chk_evidence_examined boolean NOT NULL,
    chk_details_complete boolean NOT NULL,
    chk_incident_legitimate boolean NOT NULL,
    chk_report_relevant boolean NOT NULL,
    screened_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ck_first_screenings_all_checks CHECK ((chk_information_reviewed AND chk_evidence_examined AND chk_details_complete AND chk_incident_legitimate AND chk_report_relevant))
);


--
-- Name: TABLE first_screenings; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.first_screenings IS 'Officer''s first screening (Verify Report with all 5 checks). The report stays Under Review and goes to the Admin''s Second Screening.';


--
-- Name: COLUMN first_screenings.screening_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.first_screenings.screening_id IS 'Unique ID of the screening.';


--
-- Name: COLUMN first_screenings.report_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.first_screenings.report_id IS 'Report that was screened.';


--
-- Name: COLUMN first_screenings.officer_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.first_screenings.officer_id IS 'Authorized Officer who confirmed the checks.';


--
-- Name: COLUMN first_screenings.chk_information_reviewed; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.first_screenings.chk_information_reviewed IS 'Check 1: submitted information reviewed.';


--
-- Name: COLUMN first_screenings.chk_evidence_examined; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.first_screenings.chk_evidence_examined IS 'Check 2: evidence examined.';


--
-- Name: COLUMN first_screenings.chk_details_complete; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.first_screenings.chk_details_complete IS 'Check 3: details are complete.';


--
-- Name: COLUMN first_screenings.chk_incident_legitimate; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.first_screenings.chk_incident_legitimate IS 'Check 4: incident is legitimate.';


--
-- Name: COLUMN first_screenings.chk_report_relevant; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.first_screenings.chk_report_relevant IS 'Check 5: report is relevant and valid.';


--
-- Name: COLUMN first_screenings.screened_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.first_screenings.screened_at IS 'When the officer confirmed verification.';


--
-- Name: incident_categories; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.incident_categories (
    category_id smallint NOT NULL,
    name character varying(40) NOT NULL,
    requires_specification boolean DEFAULT false NOT NULL,
    sort_order smallint NOT NULL
);


--
-- Name: TABLE incident_categories; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.incident_categories IS 'The 11 agreed incident (crime) categories, shared by the report form, the Reporting Guide, the officer screens and scam alerts.';


--
-- Name: COLUMN incident_categories.category_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.incident_categories.category_id IS 'Unique ID of the category.';


--
-- Name: COLUMN incident_categories.name; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.incident_categories.name IS 'Category label, e.g. Online shopping scam, Other (Specify).';


--
-- Name: COLUMN incident_categories.requires_specification; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.incident_categories.requires_specification IS 'TRUE only for Other (Specify): the reporter must type what the incident is.';


--
-- Name: COLUMN incident_categories.sort_order; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.incident_categories.sort_order IS 'Display order in lists and chips.';


--
-- Name: incident_categories_category_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.incident_categories ALTER COLUMN category_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.incident_categories_category_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: incident_no_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.incident_no_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    MAXVALUE 99999
    CACHE 1;


--
-- Name: incident_records; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.incident_records (
    record_id uuid DEFAULT gen_random_uuid() NOT NULL,
    incident_no character varying(9) DEFAULT ('INC-'::text || lpad((nextval('public.incident_no_seq'::regclass))::text, 5, '0'::text)) NOT NULL,
    report_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ck_incident_records_no CHECK (((incident_no)::text ~ '^INC-[0-9]{5}$'::text))
);


--
-- Name: TABLE incident_records; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.incident_records IS 'Incident record created automatically when a report becomes Verified (Incident Records page).';


--
-- Name: COLUMN incident_records.record_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.incident_records.record_id IS 'Unique ID of the record.';


--
-- Name: COLUMN incident_records.incident_no; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.incident_records.incident_no IS 'Incident record number, format INC-NNNNN (e.g. INC-00122).';


--
-- Name: COLUMN incident_records.report_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.incident_records.report_id IS 'Verified report (one record per report).';


--
-- Name: COLUMN incident_records.created_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.incident_records.created_at IS 'When the record was created (date verified).';


--
-- Name: information_requests; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.information_requests (
    request_id uuid DEFAULT gen_random_uuid() NOT NULL,
    report_id uuid NOT NULL,
    requested_by uuid NOT NULL,
    reason character varying(100) NOT NULL,
    info_needed character varying(500) NOT NULL,
    guidance_message character varying(500),
    requested_at timestamp with time zone DEFAULT now() NOT NULL,
    due_at timestamp with time zone NOT NULL,
    responded_at timestamp with time zone,
    response_text character varying(1000),
    CONSTRAINT ck_ir_deadline CHECK ((due_at = (requested_at + '3 days'::interval))),
    CONSTRAINT ck_ir_response_in_time CHECK (((responded_at IS NULL) OR (responded_at <= due_at))),
    CONSTRAINT ck_ir_response_only_when_responded CHECK (((response_text IS NULL) OR (responded_at IS NOT NULL))),
    CONSTRAINT ck_ir_text CHECK (((btrim((reason)::text) <> ''::text) AND (btrim((info_needed)::text) <> ''::text)))
);


--
-- Name: TABLE information_requests; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.information_requests IS 'Request Additional Information by an officer and the reporter''s answer through Add More Evidence. Each request is a separate timeline entry.';


--
-- Name: COLUMN information_requests.request_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.information_requests.request_id IS 'Unique ID of the request.';


--
-- Name: COLUMN information_requests.report_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.information_requests.report_id IS 'Report the request is about.';


--
-- Name: COLUMN information_requests.requested_by; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.information_requests.requested_by IS 'Authorized Officer who sent the request (notified when the reporter answers).';


--
-- Name: COLUMN information_requests.reason; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.information_requests.reason IS 'Selected reason, e.g. Missing payment proof.';


--
-- Name: COLUMN information_requests.info_needed; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.information_requests.info_needed IS 'The specific information needed.';


--
-- Name: COLUMN information_requests.guidance_message; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.information_requests.guidance_message IS 'Optional guidance for the reporter.';


--
-- Name: COLUMN information_requests.requested_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.information_requests.requested_at IS 'When the request was sent.';


--
-- Name: COLUMN information_requests.due_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.information_requests.due_at IS 'Response deadline: 3 days after the request.';


--
-- Name: COLUMN information_requests.responded_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.information_requests.responded_at IS 'When the reporter submitted Add More Evidence (must be before the deadline).';


--
-- Name: COLUMN information_requests.response_text; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.information_requests.response_text IS 'Optional written response to the officer (same 1,000-character limit as the description).';


--
-- Name: notifications; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.notifications (
    notification_id uuid DEFAULT gen_random_uuid() NOT NULL,
    recipient_id uuid NOT NULL,
    type character varying(30) NOT NULL,
    title character varying(100) NOT NULL,
    body character varying(300) NOT NULL,
    report_id uuid,
    alert_id uuid,
    read_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ck_notifications_target CHECK ((NOT ((report_id IS NOT NULL) AND (alert_id IS NOT NULL)))),
    CONSTRAINT ck_notifications_type CHECK (((type)::text = ANY ((ARRAY['report_submitted'::character varying, 'status_under_review'::character varying, 'status_needs_more_information'::character varying, 'status_verified'::character varying, 'status_rejected'::character varying, 'status_resolved'::character varying, 'info_received_by_officer'::character varying, 'scam_alert'::character varying, 'safety_advisory'::character varying, 'system_announcement'::character varying, 'new_report'::character varying, 'reporter_replied'::character varying, 'possible_connection'::character varying, 'final_review_complete'::character varying, 'response_period_ended'::character varying, 'case_updated'::character varying, 'returned_to_officer'::character varying])::text[])))
);


--
-- Name: TABLE notifications; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.notifications IS 'In-app notifications for Reporting Users and personnel. Every event creates one, whether or not push or email is on. Mark all read sets read_at.';


--
-- Name: COLUMN notifications.notification_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.notifications.notification_id IS 'Unique ID of the notification.';


--
-- Name: COLUMN notifications.recipient_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.notifications.recipient_id IS 'Account that receives it.';


--
-- Name: COLUMN notifications.type; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.notifications.type IS 'Reporter types (report_submitted, status_*, info_received_by_officer, scam_alert, safety_advisory, system_announcement) or personnel types (new_report, reporter_replied, possible_connection, final_review_complete, response_period_ended, case_updated, returned_to_officer).';


--
-- Name: COLUMN notifications.title; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.notifications.title IS 'Title, e.g. Report verified.';


--
-- Name: COLUMN notifications.body; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.notifications.body IS 'Short description with the reference number. Never the description, evidence, officer message or personal data.';


--
-- Name: COLUMN notifications.report_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.notifications.report_id IS 'Report it opens (Status Timeline or Report Details).';


--
-- Name: COLUMN notifications.alert_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.notifications.alert_id IS 'Scam alert it opens, for alert notifications.';


--
-- Name: COLUMN notifications.read_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.notifications.read_at IS 'When it was read. Empty means unread (red dot).';


--
-- Name: COLUMN notifications.created_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.notifications.created_at IS 'When it was created (shown as time ago).';


--
-- Name: password_history; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.password_history (
    history_id bigint NOT NULL,
    user_id uuid NOT NULL,
    password_hash character varying(255) NOT NULL,
    set_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE password_history; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.password_history IS 'Earlier password hashes, so Change Password can refuse a password the user has used for iTracePH before.';


--
-- Name: COLUMN password_history.history_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.password_history.history_id IS 'Unique ID of the entry.';


--
-- Name: COLUMN password_history.user_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.password_history.user_id IS 'Account.';


--
-- Name: COLUMN password_history.password_hash; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.password_history.password_hash IS 'Hash of a password the account used.';


--
-- Name: COLUMN password_history.set_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.password_history.set_at IS 'When that password was set.';


--
-- Name: password_history_history_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.password_history ALTER COLUMN history_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.password_history_history_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: personnel_profiles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.personnel_profiles (
    user_id uuid NOT NULL,
    full_name character varying(100) NOT NULL,
    created_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE personnel_profiles; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.personnel_profiles IS 'Name of an Authorized Officer or the Admin (1:1 with users). Officers are created by the Admin with full name, official email, mobile number and assigned city.';


--
-- Name: COLUMN personnel_profiles.user_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.personnel_profiles.user_id IS 'The officer or Admin account.';


--
-- Name: COLUMN personnel_profiles.full_name; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.personnel_profiles.full_name IS 'Full name as entered in Add Officer, e.g. Carla Navarro.';


--
-- Name: COLUMN personnel_profiles.created_by; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.personnel_profiles.created_by IS 'Admin who created the officer account. Empty for the initial Admin.';


--
-- Name: COLUMN personnel_profiles.created_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.personnel_profiles.created_at IS 'When the profile was created.';


--
-- Name: reference_counters; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.reference_counters (
    year smallint NOT NULL,
    last_number integer DEFAULT 0 NOT NULL,
    CONSTRAINT ck_reference_counters_number CHECK (((last_number >= 0) AND (last_number <= 9999)))
);


--
-- Name: TABLE reference_counters; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.reference_counters IS 'Last report number used per year, for reference numbers in the format ITP-YYYY-NNNN.';


--
-- Name: COLUMN reference_counters.year; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.reference_counters.year IS 'Year of submission.';


--
-- Name: COLUMN reference_counters.last_number; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.reference_counters.last_number IS 'Last NNNN issued that year.';


--
-- Name: rejection_reasons; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.rejection_reasons (
    reason_id smallint NOT NULL,
    name character varying(60) NOT NULL,
    description character varying(200) NOT NULL,
    sort_order smallint NOT NULL
);


--
-- Name: TABLE rejection_reasons; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.rejection_reasons IS 'The 6 agreed reasons an Authorized Officer can select when rejecting a report.';


--
-- Name: COLUMN rejection_reasons.reason_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.rejection_reasons.reason_id IS 'Unique ID of the reason.';


--
-- Name: COLUMN rejection_reasons.name; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.rejection_reasons.name IS 'Reason label shown in the Reject Report sheet, e.g. Duplicate report.';


--
-- Name: COLUMN rejection_reasons.description; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.rejection_reasons.description IS 'What the reason means.';


--
-- Name: COLUMN rejection_reasons.sort_order; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.rejection_reasons.sort_order IS 'Display order in the reason list.';


--
-- Name: rejection_reasons_reason_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.rejection_reasons ALTER COLUMN reason_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.rejection_reasons_reason_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: report_events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.report_events (
    event_id bigint NOT NULL,
    report_id uuid NOT NULL,
    event_type character varying(30) NOT NULL,
    status_after character varying(25),
    actor_id uuid,
    message character varying(300),
    visible_to_reporter boolean NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ck_report_events_status CHECK (((status_after IS NULL) OR ((status_after)::text = ANY ((ARRAY['submitted'::character varying, 'under_review'::character varying, 'needs_more_information'::character varying, 'verified'::character varying, 'resolved'::character varying, 'rejected'::character varying, 'withdrawn'::character varying])::text[])))),
    CONSTRAINT ck_report_events_type CHECK (((event_type)::text = ANY ((ARRAY['submitted'::character varying, 'review_started'::character varying, 'info_requested'::character varying, 'info_provided'::character varying, 'first_screening_passed'::character varying, 'returned_to_officer'::character varying, 'verified'::character varying, 'rejected'::character varying, 'resolved'::character varying, 'withdrawn'::character varying])::text[])))
);


--
-- Name: TABLE report_events; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.report_events IS 'Append-only history of a report: the reporter''s Status Timeline (visible entries only) and the officers'' Incident History. Entries are added, never replaced.';


--
-- Name: COLUMN report_events.event_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.report_events.event_id IS 'Unique ID of the entry.';


--
-- Name: COLUMN report_events.report_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.report_events.report_id IS 'Report the entry belongs to.';


--
-- Name: COLUMN report_events.event_type; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.report_events.event_type IS 'submitted, review_started, info_requested, info_provided, first_screening_passed, returned_to_officer, verified, rejected, resolved or withdrawn.';


--
-- Name: COLUMN report_events.status_after; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.report_events.status_after IS 'Report status after the event (empty when the status did not change).';


--
-- Name: COLUMN report_events.actor_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.report_events.actor_id IS 'Who did it. Never shown to the reporter, who only sees an Authorized Officer.';


--
-- Name: COLUMN report_events.message; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.report_events.message IS 'Short message, e.g. Receipt needed, You added 2 files.';


--
-- Name: COLUMN report_events.visible_to_reporter; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.report_events.visible_to_reporter IS 'FALSE for steps the reporter must not see (first screening and Admin return).';


--
-- Name: COLUMN report_events.created_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.report_events.created_at IS 'Date and time of the event (Philippine time in the app).';


--
-- Name: report_events_event_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.report_events ALTER COLUMN event_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.report_events_event_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: report_rejections; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.report_rejections (
    report_id uuid NOT NULL,
    reason_id smallint NOT NULL,
    explanation character varying(1000) NOT NULL,
    rejected_by uuid NOT NULL,
    rejected_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ck_report_rejections_explanation CHECK ((btrim((explanation)::text) <> ''::text))
);


--
-- Name: TABLE report_rejections; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.report_rejections IS 'Reject Report decision (final). The report stays in the database with status Rejected.';


--
-- Name: COLUMN report_rejections.report_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.report_rejections.report_id IS 'Rejected report (one rejection per report).';


--
-- Name: COLUMN report_rejections.reason_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.report_rejections.reason_id IS 'Selected rejection reason.';


--
-- Name: COLUMN report_rejections.explanation; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.report_rejections.explanation IS 'Officer''s explanation, always required (and must explain Other).';


--
-- Name: COLUMN report_rejections.rejected_by; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.report_rejections.rejected_by IS 'Authorized Officer who rejected it.';


--
-- Name: COLUMN report_rejections.rejected_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.report_rejections.rejected_at IS 'When it was rejected.';


--
-- Name: report_resolutions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.report_resolutions (
    report_id uuid NOT NULL,
    outcome_message character varying(1000),
    resolved_by uuid NOT NULL,
    resolved_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE report_resolutions; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.report_resolutions IS 'Resolve Report on a Verified report (final). Feeds the reporter''s Outcome screen.';


--
-- Name: COLUMN report_resolutions.report_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.report_resolutions.report_id IS 'Resolved report (one resolution per report).';


--
-- Name: COLUMN report_resolutions.outcome_message; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.report_resolutions.outcome_message IS 'Optional outcome message by the officer. When empty the app shows: Your report was reviewed and handled by iTracePH.';


--
-- Name: COLUMN report_resolutions.resolved_by; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.report_resolutions.resolved_by IS 'Authorized Officer who resolved it.';


--
-- Name: COLUMN report_resolutions.resolved_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.report_resolutions.resolved_at IS 'Date resolved.';


--
-- Name: reporting_user_profiles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.reporting_user_profiles (
    user_id uuid NOT NULL,
    first_name character varying(50) NOT NULL,
    middle_name character varying(50),
    surname character varying(50) NOT NULL,
    birthdate date NOT NULL,
    sex character varying(17) NOT NULL,
    privacy_accepted_at timestamp with time zone NOT NULL,
    CONSTRAINT ck_rup_first_name CHECK (((first_name)::text ~ '^[[:alpha:]][[:alpha:] .''-]*$'::text)),
    CONSTRAINT ck_rup_middle_name CHECK (((middle_name IS NULL) OR ((middle_name)::text ~ '^[[:alpha:]][[:alpha:] .''-]*$'::text))),
    CONSTRAINT ck_rup_sex CHECK (((sex)::text = ANY ((ARRAY['Female'::character varying, 'Male'::character varying, 'Prefer not to say'::character varying])::text[]))),
    CONSTRAINT ck_rup_surname CHECK (((surname)::text ~ '^[[:alpha:]][[:alpha:] .''-]*$'::text))
);


--
-- Name: TABLE reporting_user_profiles; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.reporting_user_profiles IS 'Registration and Personal Information fields that only Reporting Users have (1:1 with users).';


--
-- Name: COLUMN reporting_user_profiles.user_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.reporting_user_profiles.user_id IS 'The Reporting User account.';


--
-- Name: COLUMN reporting_user_profiles.first_name; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.reporting_user_profiles.first_name IS 'First name (letters only; spaces, periods, hyphens and apostrophes allowed for compound names).';


--
-- Name: COLUMN reporting_user_profiles.middle_name; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.reporting_user_profiles.middle_name IS 'Middle name (optional).';


--
-- Name: COLUMN reporting_user_profiles.surname; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.reporting_user_profiles.surname IS 'Surname.';


--
-- Name: COLUMN reporting_user_profiles.birthdate; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.reporting_user_profiles.birthdate IS 'Birthdate.';


--
-- Name: COLUMN reporting_user_profiles.sex; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.reporting_user_profiles.sex IS 'Female, Male, or Prefer not to say.';


--
-- Name: COLUMN reporting_user_profiles.privacy_accepted_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.reporting_user_profiles.privacy_accepted_at IS 'When the user agreed to the Privacy Terms and acknowledged the Privacy Notice at registration.';


--
-- Name: reports; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.reports (
    report_id uuid DEFAULT gen_random_uuid() NOT NULL,
    reference_no character varying(13),
    reporter_id uuid NOT NULL,
    status character varying(25) DEFAULT 'draft'::character varying NOT NULL,
    category_id smallint,
    category_other_text character varying(100),
    title character varying(100),
    incident_at timestamp with time zone,
    description character varying(1000),
    city_id smallint,
    incident_platform character varying(100),
    suspect_name character varying(100),
    suspect_contact_number character varying(15),
    ewallet_provider character varying(50),
    evidence_note character varying(500),
    priority character varying(6),
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    submitted_at timestamp with time zone,
    withdrawn_at timestamp with time zone,
    platform_other_text character varying(100),
    suspect_link character varying(300),
    amount_lost numeric(12,2),
    CONSTRAINT ck_reports_amount_lost CHECK (((amount_lost IS NULL) OR (amount_lost >= (0)::numeric))),
    CONSTRAINT ck_reports_description_length CHECK ((((status)::text = 'draft'::text) OR ((char_length(btrim((description)::text)) >= 20) AND (char_length(btrim((description)::text)) <= 1000)))),
    CONSTRAINT ck_reports_platform CHECK (((incident_platform IS NULL) OR ((incident_platform)::text = ANY ((ARRAY['Facebook'::character varying, 'Facebook Marketplace'::character varying, 'GCash'::character varying, 'Telegram'::character varying, 'SMS'::character varying, 'Other'::character varying])::text[])))),
    CONSTRAINT ck_reports_platform_other CHECK (((platform_other_text IS NULL) OR (((incident_platform)::text = 'Other'::text) AND (btrim((platform_other_text)::text) <> ''::text)))),
    CONSTRAINT ck_reports_priority CHECK (((priority IS NULL) OR ((priority)::text = ANY ((ARRAY['Normal'::character varying, 'High'::character varying, 'Urgent'::character varying])::text[])))),
    CONSTRAINT ck_reports_reference_format CHECK (((reference_no IS NULL) OR ((reference_no)::text ~ '^ITP-[0-9]{4}-[0-9]{4}$'::text))),
    CONSTRAINT ck_reports_reference_when_filed CHECK ((((status)::text = 'draft'::text) = (reference_no IS NULL))),
    CONSTRAINT ck_reports_required_on_submit CHECK ((((status)::text = 'draft'::text) OR ((submitted_at IS NOT NULL) AND (category_id IS NOT NULL) AND (incident_at IS NOT NULL) AND (city_id IS NOT NULL) AND (description IS NOT NULL) AND (COALESCE(btrim((title)::text), ''::text) <> ''::text)))),
    CONSTRAINT ck_reports_status CHECK (((status)::text = ANY ((ARRAY['draft'::character varying, 'submitted'::character varying, 'under_review'::character varying, 'needs_more_information'::character varying, 'verified'::character varying, 'resolved'::character varying, 'rejected'::character varying, 'withdrawn'::character varying])::text[]))),
    CONSTRAINT ck_reports_suspect_contact CHECK (((suspect_contact_number IS NULL) OR ((suspect_contact_number)::text ~ '^[0-9]{7,15}$'::text))),
    CONSTRAINT ck_reports_suspect_link CHECK (((suspect_link IS NULL) OR (btrim((suspect_link)::text) <> ''::text))),
    CONSTRAINT ck_reports_withdrawn CHECK ((((status)::text = 'withdrawn'::text) = (withdrawn_at IS NOT NULL)))
);


--
-- Name: TABLE reports; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.reports IS 'One incident report by one Reporting User, from draft to its final status. Officers never hard-delete reports; only drafts can be deleted.';


--
-- Name: COLUMN reports.report_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.reports.report_id IS 'Unique ID of the report.';


--
-- Name: COLUMN reports.reference_no; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.reports.reference_no IS 'Report reference number, format ITP-YYYY-NNNN (e.g. ITP-2026-0124). Assigned on submit; empty for drafts.';


--
-- Name: COLUMN reports.reporter_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.reports.reporter_id IS 'Reporting User who owns the report.';


--
-- Name: COLUMN reports.status; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.reports.status IS 'draft, submitted, under_review, needs_more_information, verified, resolved, rejected or withdrawn. Drafts have no status for the user and are not counted.';


--
-- Name: COLUMN reports.category_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.reports.category_id IS 'Incident type selected on the form (required on submit).';


--
-- Name: COLUMN reports.category_other_text; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.reports.category_other_text IS 'What the incident is, required when the category is Other (Specify).';


--
-- Name: COLUMN reports.title; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.reports.title IS 'Report title shown on cards and searched. Not typed: generated from the first 50 characters of the description, cut at the last whole word, with … when shortened (trigger trg_reports_title, while the report is a draft). Read-only after submission.';


--
-- Name: COLUMN reports.incident_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.reports.incident_at IS 'Date and time the incident happened (required on submit).';


--
-- Name: COLUMN reports.description; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.reports.description IS 'What happened, 20 to 1,000 characters on submit. Must not contain passwords or OTPs.';


--
-- Name: COLUMN reports.city_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.reports.city_id IS 'City within NCR selected on the form; the report is handled by this city''s officers.';


--
-- Name: COLUMN reports.incident_platform; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.reports.incident_platform IS 'Platform where it happened, chosen on the form (optional): Facebook, Facebook Marketplace, GCash, Telegram, SMS or Other. Shown as Place/Where.';


--
-- Name: COLUMN reports.suspect_name; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.reports.suspect_name IS 'Scammer''s name, typed on the form (optional). Shown in suspect details and used by the cross-city search.';


--
-- Name: COLUMN reports.suspect_contact_number; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.reports.suspect_contact_number IS 'Scammer contact number (optional), digits only. Basis for connection detection (same contact number).';


--
-- Name: COLUMN reports.ewallet_provider; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.reports.ewallet_provider IS 'E-wallet used (optional), e.g. GCash. Shown as the scammer''s account in suspect details.';


--
-- Name: COLUMN reports.evidence_note; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.reports.evidence_note IS 'Optional note added on the evidence step.';


--
-- Name: COLUMN reports.priority; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.reports.priority IS 'Optional priority set by personnel (Normal, High, Urgent). NEEDS CONFIRMATION: values and who sets it.';


--
-- Name: COLUMN reports.created_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.reports.created_at IS 'When the draft was first saved.';


--
-- Name: COLUMN reports.updated_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.reports.updated_at IS 'Last saved (shown on drafts as Last saved on).';


--
-- Name: COLUMN reports.submitted_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.reports.submitted_at IS 'Date submitted. Empty for drafts.';


--
-- Name: COLUMN reports.withdrawn_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.reports.withdrawn_at IS 'When the reporter withdrew or deleted it (allowed only while Submitted). The row is kept but removed from the user''s reports.';


--
-- Name: COLUMN reports.platform_other_text; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.reports.platform_other_text IS 'What the platform is when Other is chosen (the form''s Please specify box, optional).';


--
-- Name: COLUMN reports.suspect_link; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.reports.suspect_link IS 'Link to the scammer''s profile or page (optional). Shown in suspect details.';


--
-- Name: COLUMN reports.amount_lost; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.reports.amount_lost IS 'Amount lost in pesos (optional, not negative). Seen by the reporter and the officers of the report''s city; not in the Limited Report View.';


--
-- Name: safety_tips; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.safety_tips (
    tip_id smallint NOT NULL,
    title character varying(100) NOT NULL,
    body character varying(300) NOT NULL,
    sort_order smallint NOT NULL,
    is_active boolean DEFAULT true NOT NULL
);


--
-- Name: TABLE safety_tips; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.safety_tips IS 'Safety Tips shown on the Explore page of the Public Dashboard.';


--
-- Name: COLUMN safety_tips.tip_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.safety_tips.tip_id IS 'Unique ID of the tip.';


--
-- Name: COLUMN safety_tips.title; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.safety_tips.title IS 'Tip headline, e.g. Protect your info and OTPs.';


--
-- Name: COLUMN safety_tips.body; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.safety_tips.body IS 'Tip text.';


--
-- Name: COLUMN safety_tips.sort_order; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.safety_tips.sort_order IS 'Display order.';


--
-- Name: COLUMN safety_tips.is_active; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.safety_tips.is_active IS 'FALSE hides the tip without deleting it.';


--
-- Name: safety_tips_tip_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.safety_tips ALTER COLUMN tip_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.safety_tips_tip_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: scam_alerts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.scam_alerts (
    alert_id uuid DEFAULT gen_random_uuid() NOT NULL,
    category_id smallint NOT NULL,
    title character varying(120) NOT NULL,
    summary character varying(300) NOT NULL,
    status character varying(10) NOT NULL,
    reference_report_id uuid,
    report_count integer DEFAULT 0 NOT NULL,
    is_published boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ck_scam_alerts_count CHECK ((report_count >= 0)),
    CONSTRAINT ck_scam_alerts_status CHECK (((status)::text = ANY ((ARRAY['verified'::character varying, 'resolved'::character varying])::text[])))
);


--
-- Name: TABLE scam_alerts; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.scam_alerts IS 'Scam Alerts and Updates on the Public Dashboard (Guest Home and Explore). Contains no reporter information. NEEDS CONFIRMATION: who publishes alerts.';


--
-- Name: COLUMN scam_alerts.alert_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.scam_alerts.alert_id IS 'Unique ID of the alert.';


--
-- Name: COLUMN scam_alerts.category_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.scam_alerts.category_id IS 'Category chip and filter.';


--
-- Name: COLUMN scam_alerts.title; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.scam_alerts.title IS 'Alert title, e.g. Phishing link via SMS.';


--
-- Name: COLUMN scam_alerts.summary; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.scam_alerts.summary IS 'Short description.';


--
-- Name: COLUMN scam_alerts.status; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.scam_alerts.status IS 'verified or resolved (status chip).';


--
-- Name: COLUMN scam_alerts.reference_report_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.scam_alerts.reference_report_id IS 'Representative verified report whose reference number is shown.';


--
-- Name: COLUMN scam_alerts.report_count; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.scam_alerts.report_count IS 'Number of related reports shown, e.g. 128 reports.';


--
-- Name: COLUMN scam_alerts.is_published; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.scam_alerts.is_published IS 'FALSE hides the alert.';


--
-- Name: COLUMN scam_alerts.created_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.scam_alerts.created_at IS 'When the alert was created.';


--
-- Name: COLUMN scam_alerts.updated_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.scam_alerts.updated_at IS 'Shown as Updated ...';


--
-- Name: second_screenings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.second_screenings (
    second_screening_id uuid DEFAULT gen_random_uuid() NOT NULL,
    screening_id uuid NOT NULL,
    admin_id uuid NOT NULL,
    decision character varying(8) NOT NULL,
    return_reason character varying(100),
    return_note character varying(500),
    decided_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ck_second_screenings_decision CHECK (((decision)::text = ANY ((ARRAY['approved'::character varying, 'returned'::character varying])::text[]))),
    CONSTRAINT ck_second_screenings_return CHECK (((((decision)::text = 'approved'::text) AND (return_reason IS NULL) AND (return_note IS NULL)) OR (((decision)::text = 'returned'::text) AND (COALESCE(btrim((return_reason)::text), ''::text) <> ''::text) AND (COALESCE(btrim((return_note)::text), ''::text) <> ''::text))))
);


--
-- Name: TABLE second_screenings; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.second_screenings IS 'Admin''s second screening (QA / HR layer) of a first screening: Approve as Verified, or Return to Officer with a reason and a note.';


--
-- Name: COLUMN second_screenings.second_screening_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.second_screenings.second_screening_id IS 'Unique ID of the decision.';


--
-- Name: COLUMN second_screenings.screening_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.second_screenings.screening_id IS 'First screening being decided (one decision each).';


--
-- Name: COLUMN second_screenings.admin_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.second_screenings.admin_id IS 'Admin who decided.';


--
-- Name: COLUMN second_screenings.decision; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.second_screenings.decision IS 'approved (report becomes Verified) or returned (report stays Under Review).';


--
-- Name: COLUMN second_screenings.return_reason; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.second_screenings.return_reason IS 'Required when returned, e.g. Evidence doesn''t support the claim.';


--
-- Name: COLUMN second_screenings.return_note; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.second_screenings.return_note IS 'Required note to the officer when returned.';


--
-- Name: COLUMN second_screenings.decided_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.second_screenings.decided_at IS 'When the Admin decided.';


--
-- Name: suggestion_dismissals; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.suggestion_dismissals (
    dismissal_id uuid DEFAULT gen_random_uuid() NOT NULL,
    source_report_id uuid NOT NULL,
    suggested_report_id uuid NOT NULL,
    reason character varying(500) NOT NULL,
    dismissed_by uuid NOT NULL,
    dismissed_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ck_sd_different CHECK ((source_report_id <> suggested_report_id)),
    CONSTRAINT ck_sd_reason CHECK ((btrim((reason)::text) <> ''::text))
);


--
-- Name: TABLE suggestion_dismissals; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.suggestion_dismissals IS 'Dismissed Related Incident suggestions with the required reason. Suggestions themselves are computed (same contact number), not stored. Undo deletes the row; the audit log keeps the history.';


--
-- Name: COLUMN suggestion_dismissals.dismissal_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.suggestion_dismissals.dismissal_id IS 'Unique ID of the dismissal.';


--
-- Name: COLUMN suggestion_dismissals.source_report_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.suggestion_dismissals.source_report_id IS 'Report being examined.';


--
-- Name: COLUMN suggestion_dismissals.suggested_report_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.suggestion_dismissals.suggested_report_id IS 'Suggested report that was dismissed.';


--
-- Name: COLUMN suggestion_dismissals.reason; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.suggestion_dismissals.reason IS 'Required reason; spaces alone are not accepted.';


--
-- Name: COLUMN suggestion_dismissals.dismissed_by; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.suggestion_dismissals.dismissed_by IS 'Officer who dismissed it.';


--
-- Name: COLUMN suggestion_dismissals.dismissed_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.suggestion_dismissals.dismissed_at IS 'When it was dismissed.';


--
-- Name: user_sessions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_sessions (
    session_id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    token_hash character varying(255) NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    expires_at timestamp with time zone NOT NULL,
    ended_at timestamp with time zone,
    CONSTRAINT ck_user_sessions_end CHECK (((ended_at IS NULL) OR (ended_at >= created_at))),
    CONSTRAINT ck_user_sessions_timeout CHECK ((expires_at = (created_at + '00:15:00'::interval)))
);


--
-- Name: TABLE user_sessions; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.user_sessions IS 'Signed-in sessions. A session expires 15 minutes after log in; Log out ends it so protected pages cannot be reopened.';


--
-- Name: COLUMN user_sessions.session_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.user_sessions.session_id IS 'Unique ID of the session.';


--
-- Name: COLUMN user_sessions.user_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.user_sessions.user_id IS 'Signed-in account.';


--
-- Name: COLUMN user_sessions.token_hash; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.user_sessions.token_hash IS 'Hash of the session token held by the app.';


--
-- Name: COLUMN user_sessions.created_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.user_sessions.created_at IS 'Log-in time.';


--
-- Name: COLUMN user_sessions.expires_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.user_sessions.expires_at IS 'Log-in time plus 15 minutes.';


--
-- Name: COLUMN user_sessions.ended_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.user_sessions.ended_at IS 'When the user logged out. Empty while active or after it simply expired.';


--
-- Name: users; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.users (
    user_id uuid DEFAULT gen_random_uuid() NOT NULL,
    role character varying(20) NOT NULL,
    email character varying(254) NOT NULL,
    contact_number character(11),
    city_id smallint,
    password_hash character varying(255),
    account_status character varying(10) DEFAULT 'active'::character varying NOT NULL,
    email_verified_at timestamp with time zone,
    push_notifications_enabled boolean DEFAULT false NOT NULL,
    email_notifications_enabled boolean DEFAULT false NOT NULL,
    failed_login_attempts smallint DEFAULT 0 NOT NULL,
    locked_until timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ck_users_city_and_mobile CHECK ((((role)::text = 'admin'::text) OR ((city_id IS NOT NULL) AND (contact_number IS NOT NULL)))),
    CONSTRAINT ck_users_contact_number CHECK (((contact_number IS NULL) OR (contact_number ~ '^[0-9]{11}$'::text))),
    CONSTRAINT ck_users_email_format CHECK ((((email)::text = lower((email)::text)) AND ((email)::text ~ '^[^@\s]+@[^@\s]+\.[^@\s]+$'::text))),
    CONSTRAINT ck_users_failed_attempts CHECK (((failed_login_attempts >= 0) AND (failed_login_attempts <= 3))),
    CONSTRAINT ck_users_password CHECK ((((role)::text = 'authorized_officer'::text) OR (password_hash IS NOT NULL))),
    CONSTRAINT ck_users_reporter_verified CHECK ((((role)::text <> 'reporting_user'::text) OR (email_verified_at IS NOT NULL))),
    CONSTRAINT ck_users_role CHECK (((role)::text = ANY ((ARRAY['reporting_user'::character varying, 'authorized_officer'::character varying, 'admin'::character varying])::text[]))),
    CONSTRAINT ck_users_status CHECK (((account_status)::text = ANY ((ARRAY['active'::character varying, 'suspended'::character varying])::text[])))
);


--
-- Name: TABLE users; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.users IS 'Every account: Reporting Users (self-registered after OTP verification), Authorized Officers (created by the Admin) and the Admin. One Log In page for all roles; the role decides the dashboard.';


--
-- Name: COLUMN users.user_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.users.user_id IS 'Unique ID of the account.';


--
-- Name: COLUMN users.role; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.users.role IS 'reporting_user, authorized_officer or admin. Set by the system, never chosen at log in.';


--
-- Name: COLUMN users.email; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.users.email IS 'Log-in email, stored in lower case. Personal email for Reporting Users, official email for officers. Cannot be changed in the app.';


--
-- Name: COLUMN users.contact_number; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.users.contact_number IS 'Mobile number, exactly 11 digits (e.g. 09171234567). Used for SMS codes. Cannot be changed in the app.';


--
-- Name: COLUMN users.city_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.users.city_id IS 'Reporting User: city or municipality of residence. Authorized Officer: assigned city (decides which reports they handle). Empty for the Admin.';


--
-- Name: COLUMN users.password_hash; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.users.password_hash IS 'Hash of the password (at least 8 characters, one number, one special character; checked by the app before hashing). Empty only for a new officer who has not set a password yet.';


--
-- Name: COLUMN users.account_status; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.users.account_status IS 'active or suspended. Suspended accounts are denied at log in. Changes are recorded in account_status_changes.';


--
-- Name: COLUMN users.email_verified_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.users.email_verified_at IS 'When the email was verified (Verified badge). Reporting Users are created only after OTP verification.';


--
-- Name: COLUMN users.push_notifications_enabled; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.users.push_notifications_enabled IS 'Push notifications preference. Off by default.';


--
-- Name: COLUMN users.email_notifications_enabled; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.users.email_notifications_enabled IS 'Email notifications preference. Off by default.';


--
-- Name: COLUMN users.failed_login_attempts; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.users.failed_login_attempts IS 'Consecutive failed log-in attempts (0 to 3). Resets after a successful log in.';


--
-- Name: COLUMN users.locked_until; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.users.locked_until IS 'Set to 15 minutes after the 3rd failed attempt; log in is refused until then.';


--
-- Name: COLUMN users.created_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.users.created_at IS 'When the account was created (shown as Joined).';


--
-- Name: COLUMN users.updated_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.users.updated_at IS 'When the account row last changed.';


--
-- Name: v_user_display_names; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.v_user_display_names AS
 SELECT u.user_id,
    COALESCE(p.full_name, ((((rp.first_name)::text || ' '::text) || (rp.surname)::text))::character varying) AS display_name
   FROM ((public.users u
     LEFT JOIN public.personnel_profiles p ON ((p.user_id = u.user_id)))
     LEFT JOIN public.reporting_user_profiles rp ON ((rp.user_id = u.user_id)));


--
-- Name: VIEW v_user_display_names; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON VIEW public.v_user_display_names IS 'Name shown for any account (Reporting User: first name and surname; personnel: full name).';


--
-- Name: v_second_screening_queue; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.v_second_screening_queue AS
 SELECT f.screening_id,
    r.report_id,
    r.reference_no,
    r.title,
    cat.name AS category,
    ci.name AS city,
    f.officer_id,
    n.display_name AS officer_name,
    f.screened_at
   FROM ((((public.first_screenings f
     JOIN public.reports r ON (((r.report_id = f.report_id) AND ((r.status)::text = 'under_review'::text))))
     JOIN public.incident_categories cat ON ((cat.category_id = r.category_id)))
     JOIN public.cities ci ON ((ci.city_id = r.city_id)))
     JOIN public.v_user_display_names n ON ((n.user_id = f.officer_id)))
  WHERE (NOT (EXISTS ( SELECT 1
           FROM public.second_screenings s
          WHERE (s.screening_id = f.screening_id))));


--
-- Name: VIEW v_second_screening_queue; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON VIEW public.v_second_screening_queue IS 'Admin Second Screening list: reports that passed the officer''s 5 checks, all NCR cities. Order by screened_at (oldest first).';


--
-- Name: v_admin_dashboard_counts; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.v_admin_dashboard_counts AS
 SELECT ( SELECT count(*) AS count
           FROM public.v_second_screening_queue) AS pending_screenings,
    ( SELECT count(*) AS count
           FROM public.users
          WHERE ((users.role)::text = 'authorized_officer'::text)) AS authorized_officers,
    ( SELECT count(*) AS count
           FROM public.users
          WHERE (((users.role)::text = ANY ((ARRAY['reporting_user'::character varying, 'authorized_officer'::character varying])::text[])) AND ((users.account_status)::text = 'active'::text))) AS active_users,
    ( SELECT count(*) AS count
           FROM public.users
          WHERE (((users.role)::text = ANY ((ARRAY['reporting_user'::character varying, 'authorized_officer'::character varying])::text[])) AND ((users.account_status)::text = 'suspended'::text))) AS suspended_users;


--
-- Name: VIEW v_admin_dashboard_counts; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON VIEW public.v_admin_dashboard_counts IS 'Admin Dashboard counts.';


--
-- Name: v_connection_suggestions; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.v_connection_suggestions AS
 SELECT s.report_id AS source_report_id,
    s.reference_no AS source_reference_no,
    g.report_id AS suggested_report_id,
    g.reference_no AS suggested_reference_no,
    g.suspect_contact_number AS matched_contact_number,
    g.status AS suggested_status,
    gc.name AS suggested_city,
    (g.city_id = s.city_id) AS same_city
   FROM ((public.reports s
     JOIN public.reports g ON ((((g.suspect_contact_number)::text = (s.suspect_contact_number)::text) AND (g.report_id <> s.report_id) AND ((g.status)::text = ANY ((ARRAY['verified'::character varying, 'resolved'::character varying])::text[])))))
     JOIN public.cities gc ON ((gc.city_id = g.city_id)))
  WHERE (((s.status)::text <> ALL ((ARRAY['draft'::character varying, 'withdrawn'::character varying, 'rejected'::character varying])::text[])) AND (s.suspect_contact_number IS NOT NULL) AND (NOT (EXISTS ( SELECT 1
           FROM public.suggestion_dismissals d
          WHERE ((d.source_report_id = s.report_id) AND (d.suggested_report_id = g.report_id))))) AND (NOT (EXISTS ( SELECT 1
           FROM (public.case_reports a
             JOIN public.case_reports b ON ((a.case_id = b.case_id)))
          WHERE ((a.report_id = s.report_id) AND (b.report_id = g.report_id))))));


--
-- Name: VIEW v_connection_suggestions; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON VIEW public.v_connection_suggestions IS 'Possible connections by matching contact number. A suggestion never links or changes a report. same_city = FALSE opens the Limited Report View.';


--
-- Name: v_incident_records; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.v_incident_records AS
 SELECT i.incident_no,
    i.created_at AS recorded_at,
    r.report_id,
    r.reference_no,
    cat.name AS category,
    r.title,
    r.status,
    r.submitted_at,
    r.city_id,
    n.display_name AS reporter_name,
    r.priority,
    ( SELECT count(*) AS count
           FROM public.evidence_files e
          WHERE (e.report_id = r.report_id)) AS evidence_count
   FROM (((public.incident_records i
     JOIN public.reports r ON ((r.report_id = i.report_id)))
     JOIN public.incident_categories cat ON ((cat.category_id = r.category_id)))
     JOIN public.v_user_display_names n ON ((n.user_id = r.reporter_id)));


--
-- Name: VIEW v_incident_records; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON VIEW public.v_incident_records IS 'Incident Records page (Verified and Resolved reports with an INC- number). Show reporter_name only for the officer''s own city.';


--
-- Name: v_limited_report_view; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.v_limited_report_view AS
 SELECT r.report_id,
    r.reference_no,
    r.status,
    cat.name AS category,
    r.description,
    ((r.incident_at AT TIME ZONE 'Asia/Manila'::text))::date AS incident_date,
    COALESCE(r.platform_other_text, r.incident_platform) AS place,
    ci.name AS handled_by_city,
    r.suspect_name,
    r.ewallet_provider AS suspect_account,
    r.suspect_link,
    r.suspect_contact_number,
    ( SELECT count(*) AS count
           FROM public.evidence_files e
          WHERE (e.report_id = r.report_id)) AS evidence_count
   FROM ((public.reports r
     JOIN public.incident_categories cat ON ((cat.category_id = r.category_id)))
     JOIN public.cities ci ON ((ci.city_id = r.city_id)))
  WHERE ((r.status)::text = ANY ((ARRAY['verified'::character varying, 'resolved'::character varying])::text[]));


--
-- Name: VIEW v_limited_report_view; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON VIEW public.v_limited_report_view IS 'Limited Report View (5.11) for officers of other cities, per the team decision of Dec 6: reference number, category, description, incident date, place, handling city, suspect details (name, account, link, contact number) and the evidence preview. Verified and Resolved reports only. Never the reporter''s name, email or mobile number.';


--
-- Name: v_my_reports; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.v_my_reports AS
 SELECT r.report_id,
    r.reporter_id,
    r.status,
    r.reference_no,
    r.title,
    c.name AS category,
    r.category_other_text,
    r.submitted_at,
    r.updated_at AS last_saved_at,
    ( SELECT count(*) AS count
           FROM public.evidence_files e
          WHERE (e.report_id = r.report_id)) AS evidence_count,
    ir.due_at AS response_deadline,
        CASE
            WHEN ((r.status)::text = 'draft'::text) THEN 0
            WHEN ((r.status)::text = 'needs_more_information'::text) THEN 1
            ELSE 2
        END AS list_group
   FROM ((public.reports r
     LEFT JOIN public.incident_categories c ON ((c.category_id = r.category_id)))
     LEFT JOIN public.information_requests ir ON (((ir.report_id = r.report_id) AND (ir.responded_at IS NULL))))
  WHERE ((r.status)::text <> 'withdrawn'::text);


--
-- Name: VIEW v_my_reports; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON VIEW public.v_my_reports IS 'Cards for My Reports: order by list_group, then last_saved_at DESC.';


--
-- Name: v_officer_dashboard_counts; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.v_officer_dashboard_counts AS
 SELECT c.city_id,
    c.name AS city,
    count(r.report_id) FILTER (WHERE ((r.status)::text = 'submitted'::text)) AS submitted,
    count(r.report_id) FILTER (WHERE ((r.status)::text = 'under_review'::text)) AS under_review,
    count(r.report_id) FILTER (WHERE ((r.status)::text = 'needs_more_information'::text)) AS needs_more_information,
    count(r.report_id) FILTER (WHERE ((r.status)::text = 'verified'::text)) AS verified,
    count(r.report_id) FILTER (WHERE ((r.status)::text = 'resolved'::text)) AS resolved,
    count(r.report_id) FILTER (WHERE ((r.status)::text = 'rejected'::text)) AS rejected
   FROM (public.cities c
     LEFT JOIN public.reports r ON ((r.city_id = c.city_id)))
  GROUP BY c.city_id, c.name;


--
-- Name: VIEW v_officer_dashboard_counts; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON VIEW public.v_officer_dashboard_counts IS 'Six status tiles on the Personnel Dashboard, per assigned city.';


--
-- Name: v_reporting_user_counts; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.v_reporting_user_counts AS
 SELECT u.user_id,
    count(r.report_id) FILTER (WHERE ((r.status)::text <> ALL ((ARRAY['draft'::character varying, 'withdrawn'::character varying])::text[]))) AS total,
    count(r.report_id) FILTER (WHERE ((r.status)::text = 'needs_more_information'::text)) AS needs_more_information,
    count(r.report_id) FILTER (WHERE ((r.status)::text = 'resolved'::text)) AS resolved
   FROM (public.users u
     LEFT JOIN public.reports r ON ((r.reporter_id = u.user_id)))
  WHERE ((u.role)::text = 'reporting_user'::text)
  GROUP BY u.user_id;


--
-- Name: VIEW v_reporting_user_counts; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON VIEW public.v_reporting_user_counts IS 'Report summary counts on the Reporting User Dashboard.';


--
-- Name: v_status_timeline; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.v_status_timeline AS
 SELECT report_id,
    event_id,
    event_type,
    status_after,
    message,
    created_at
   FROM public.report_events e
  WHERE visible_to_reporter;


--
-- Name: VIEW v_status_timeline; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON VIEW public.v_status_timeline IS 'Reporter''s Status Timeline: visible entries only, no officer names, no second-layer steps.';


--
-- Name: v_user_management; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.v_user_management AS
 SELECT u.user_id,
    u.role,
    n.display_name,
    u.email,
    u.contact_number,
    ci.name AS city,
    u.account_status,
    u.created_at AS joined_at,
    ( SELECT count(*) AS count
           FROM public.reports r
          WHERE ((r.reporter_id = u.user_id) AND ((r.status)::text <> ALL ((ARRAY['draft'::character varying, 'withdrawn'::character varying])::text[])))) AS reports_filed,
    s.reason AS suspension_reason,
    s.changed_at AS suspended_at
   FROM (((public.users u
     JOIN public.v_user_display_names n ON ((n.user_id = u.user_id)))
     LEFT JOIN public.cities ci ON ((ci.city_id = u.city_id)))
     LEFT JOIN LATERAL ( SELECT a.reason,
            a.changed_at
           FROM public.account_status_changes a
          WHERE ((a.user_id = u.user_id) AND ((a.new_status)::text = 'suspended'::text))
          ORDER BY a.changed_at DESC
         LIMIT 1) s ON (((u.account_status)::text = 'suspended'::text)))
  WHERE ((u.role)::text = ANY ((ARRAY['reporting_user'::character varying, 'authorized_officer'::character varying])::text[]));


--
-- Name: VIEW v_user_management; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON VIEW public.v_user_management IS 'User Management (Active and Suspended tabs) and User Details. Admin accounts are not listed.';


--
-- Name: verification_codes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.verification_codes (
    code_id uuid DEFAULT gen_random_uuid() NOT NULL,
    purpose character varying(20) NOT NULL,
    user_id uuid,
    subject_email character varying(254) NOT NULL,
    channel character varying(5) NOT NULL,
    sent_to character varying(254) NOT NULL,
    code_hash character varying(255) NOT NULL,
    is_resend boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    expires_at timestamp with time zone NOT NULL,
    resend_available_at timestamp with time zone NOT NULL,
    consumed_at timestamp with time zone,
    invalidated_at timestamp with time zone,
    CONSTRAINT ck_vc_channel CHECK (((channel)::text = ANY ((ARRAY['email'::character varying, 'sms'::character varying])::text[]))),
    CONSTRAINT ck_vc_email_only CHECK ((((purpose)::text = 'registration'::text) OR ((channel)::text = 'email'::text))),
    CONSTRAINT ck_vc_purpose CHECK (((purpose)::text = ANY ((ARRAY['registration'::character varying, 'password_reset'::character varying, 'officer_setup'::character varying])::text[]))),
    CONSTRAINT ck_vc_registration_validity CHECK ((((purpose)::text <> 'registration'::text) OR (expires_at = (created_at + '00:05:00'::interval)))),
    CONSTRAINT ck_vc_resend_window CHECK (
CASE
    WHEN ((purpose)::text = ANY ((ARRAY['registration'::character varying, 'password_reset'::character varying])::text[])) THEN (resend_available_at = (created_at + '00:01:00'::interval))
    ELSE (resend_available_at > created_at)
END),
    CONSTRAINT ck_vc_reset_validity CHECK ((((purpose)::text <> 'password_reset'::text) OR (expires_at = (created_at + '00:05:00'::interval)))),
    CONSTRAINT ck_vc_subject_email CHECK (((subject_email)::text = lower((subject_email)::text))),
    CONSTRAINT ck_vc_used_once CHECK (((consumed_at IS NULL) OR (invalidated_at IS NULL))),
    CONSTRAINT ck_vc_user CHECK ((((purpose)::text = 'registration'::text) = (user_id IS NULL)))
);


--
-- Name: TABLE verification_codes; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.verification_codes IS 'One-time codes: registration OTP (email by default or SMS), password reset and Change Password code (email), and the officer set-password link. Only the most recent code for an email and purpose is valid.';


--
-- Name: COLUMN verification_codes.code_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.verification_codes.code_id IS 'Unique ID of the code.';


--
-- Name: COLUMN verification_codes.purpose; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.verification_codes.purpose IS 'registration, password_reset (Forgot Password and Change Password) or officer_setup (email to set a password).';


--
-- Name: COLUMN verification_codes.user_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.verification_codes.user_id IS 'Account the code belongs to. Empty for registration, because the account is created only after the OTP is verified.';


--
-- Name: COLUMN verification_codes.subject_email; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.verification_codes.subject_email IS 'Email of the account being registered or recovered (lower case). Used to keep only one valid code.';


--
-- Name: COLUMN verification_codes.channel; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.verification_codes.channel IS 'email or sms. Only registration may use SMS (Use SMS instead).';


--
-- Name: COLUMN verification_codes.sent_to; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.verification_codes.sent_to IS 'Email address or 11-digit mobile number the code was sent to (shown masked).';


--
-- Name: COLUMN verification_codes.code_hash; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.verification_codes.code_hash IS 'Hash of the 6-digit code or set-password token. The code itself is never stored.';


--
-- Name: COLUMN verification_codes.is_resend; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.verification_codes.is_resend IS 'TRUE when the code was sent with Resend (the screen then says a new code was sent and the earlier one no longer works). A resent code is valid for 5 minutes, like every code.';


--
-- Name: COLUMN verification_codes.created_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.verification_codes.created_at IS 'When the code was sent.';


--
-- Name: COLUMN verification_codes.expires_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.verification_codes.expires_at IS 'When the code stops working: 5 minutes after it is sent for registration and password-reset codes.';


--
-- Name: COLUMN verification_codes.resend_available_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.verification_codes.resend_available_at IS 'When Resend (and switching between email and SMS) becomes available: 1 minute after each registration or password-reset code is sent. Drives the countdown.';


--
-- Name: COLUMN verification_codes.consumed_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.verification_codes.consumed_at IS 'When the code was used successfully.';


--
-- Name: COLUMN verification_codes.invalidated_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.verification_codes.invalidated_at IS 'When a newer code replaced this one.';


--
-- Data for Name: account_status_changes; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.account_status_changes (change_id, user_id, new_status, reason, details, changed_by, changed_at) FROM stdin;
1	00000000-0000-0000-0000-0000000000a6	suspended	Confirmed dummy account	Matched an earlier banned account.	00000000-0000-0000-0000-00000000ad01	2026-12-06 01:36:10.081494+08
\.


--
-- Data for Name: audit_logs; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.audit_logs (log_id, actor_id, action, report_id, evidence_id, details, created_at) FROM stdin;
1	00000000-0000-0000-0000-0000000000f1	link_confirmed	00000000-0000-0000-0000-0000000000b2	\N	Linked to CASE-001	2026-12-06 01:36:10.081494+08
2	00000000-0000-0000-0000-0000000000f1	link_confirmed	00000000-0000-0000-0000-0000000000b1	\N	Linked to CASE-001	2026-12-06 01:36:10.081494+08
3	00000000-0000-0000-0000-0000000000f1	suggestion_dismissed	00000000-0000-0000-0000-0000000000b1	\N	Dismissed ITP-2026-0002. Reason: Same number belongs to a legitimate courier used by both users.	2026-12-06 01:36:10.081494+08
4	00000000-0000-0000-0000-0000000000f1	suggestion_restored	00000000-0000-0000-0000-0000000000b1	\N	Restored ITP-2026-0002	2026-12-06 01:36:10.081494+08
5	00000000-0000-0000-0000-00000000ad01	access_changed	00000000-0000-0000-0000-0000000000b2	\N	L. Cruz can open the evidence	2026-12-06 01:36:10.081494+08
6	00000000-0000-0000-0000-0000000000f1	evidence_opened	00000000-0000-0000-0000-0000000000b2	4913e94e-d809-4a82-a22b-9340da2ed329	Opened from Quezon City	2026-12-06 01:36:10.081494+08
7	00000000-0000-0000-0000-0000000000a2	access_blocked	00000000-0000-0000-0000-0000000000b5	\N	Blocked: Reporting User is not the owner	2026-12-06 01:36:10.081494+08
\.


--
-- Data for Name: authorities; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.authorities (authority_id, name, short_name, description, contact_details, sort_order) FROM stdin;
1	PNP Anti-Cybercrime Group	PNP-ACG	Online scams and cybercrime	0998-598-8116 · acg.pnp.gov.ph	1
2	Bangko Sentral ng Pilipinas	BSP	Complaints about banks and e-wallets	(02) 8708-7087 · consumeraffairs@bsp.gov.ph	2
3	NBI Cybercrime Division	NBI	Investigation of online fraud	(02) 8523-8231 · nbi.gov.ph/report-to-nbi	3
4	CICC Hotline 1326	CICC	Scam reports and coordination	Call 1326 · report@cicc.gov.ph	4
\.


--
-- Data for Name: case_assignees; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.case_assignees (case_id, officer_id, assigned_at) FROM stdin;
00000000-0000-0000-0000-0000000000c1	00000000-0000-0000-0000-0000000000f1	2026-12-06 01:36:10.081494+08
00000000-0000-0000-0000-0000000000c1	00000000-0000-0000-0000-0000000000f2	2026-12-06 01:36:10.081494+08
\.


--
-- Data for Name: case_reports; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.case_reports (case_id, report_id, is_original, added_by, added_at) FROM stdin;
00000000-0000-0000-0000-0000000000c1	00000000-0000-0000-0000-0000000000b2	t	00000000-0000-0000-0000-0000000000f1	2026-12-06 01:36:10.081494+08
00000000-0000-0000-0000-0000000000c1	00000000-0000-0000-0000-0000000000b1	f	00000000-0000-0000-0000-0000000000f1	2026-12-06 01:36:10.081494+08
\.


--
-- Data for Name: cases; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.cases (case_id, case_no, title, created_by, created_at) FROM stdin;
00000000-0000-0000-0000-0000000000c1	CASE-001	Fake loan app campaign	00000000-0000-0000-0000-0000000000f1	2026-12-06 01:36:10.081494+08
\.


--
-- Data for Name: category_authorities; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.category_authorities (category_id, authority_id) FROM stdin;
1	4
1	1
2	2
2	1
3	4
3	1
4	3
4	1
5	4
5	1
6	4
6	1
7	3
7	1
8	3
8	1
9	4
9	1
10	3
10	1
11	4
11	1
\.


--
-- Data for Name: cities; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.cities (city_id, name, lgu_type, police_station_name) FROM stdin;
1	Caloocan City	City	Caloocan City Police Station (demo placeholder)
2	Las Piñas City	City	Las Piñas City Police Station (demo placeholder)
3	Makati City	City	Makati City Police Station (demo placeholder)
4	Malabon City	City	Malabon City Police Station (demo placeholder)
5	Mandaluyong City	City	Mandaluyong City Police Station (demo placeholder)
6	Manila	City	Manila Police Station (demo placeholder)
7	Marikina City	City	Marikina City Police Station (demo placeholder)
8	Muntinlupa City	City	Muntinlupa City Police Station (demo placeholder)
9	Navotas City	City	Navotas City Police Station (demo placeholder)
10	Parañaque City	City	Parañaque City Police Station (demo placeholder)
11	Pasay City	City	Pasay City Police Station (demo placeholder)
12	Pasig City	City	Pasig City Police Station (demo placeholder)
13	Pateros	Municipality	Pateros Municipal Police Station (demo placeholder)
14	Quezon City	City	Quezon City Police Station (demo placeholder)
15	San Juan City	City	San Juan City Police Station (demo placeholder)
16	Taguig City	City	Taguig City Police Station (demo placeholder)
17	Valenzuela City	City	Valenzuela City Police Station (demo placeholder)
\.


--
-- Data for Name: evidence_access; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.evidence_access (report_id, officer_id, can_open, updated_by, updated_at) FROM stdin;
00000000-0000-0000-0000-0000000000b2	00000000-0000-0000-0000-0000000000f2	t	00000000-0000-0000-0000-00000000ad01	2026-12-06 01:36:10.081494+08
\.


--
-- Data for Name: evidence_files; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.evidence_files (evidence_id, report_id, request_id, file_name, file_type, file_size_bytes, storage_key, uploaded_by, uploaded_at) FROM stdin;
4913e94e-d809-4a82-a22b-9340da2ed329	00000000-0000-0000-0000-0000000000b2	\N	screenshot-1.png	PNG	1258291	evidence/b2/screenshot-1.png	00000000-0000-0000-0000-0000000000a3	2026-12-06 01:36:10.081494+08
da9d1ca0-d9a3-4bee-9ab9-26a25309ebd8	00000000-0000-0000-0000-0000000000b2	\N	payment-receipt.pdf	PDF	348160	evidence/b2/payment-receipt.pdf	00000000-0000-0000-0000-0000000000a3	2026-12-06 01:36:10.081494+08
3564c3f2-52c7-49c0-b862-821747f64a6f	00000000-0000-0000-0000-0000000000b5	00000000-0000-0000-0000-0000000000e1	gcash-receipt.jpg	JPG	1258291	evidence/b5/gcash-receipt.jpg	00000000-0000-0000-0000-0000000000a1	2026-12-06 01:36:10.081494+08
ebf548a9-26e5-41ca-8a31-2486d9fa16a4	00000000-0000-0000-0000-0000000000b5	00000000-0000-0000-0000-0000000000e1	sender-number.png	PNG	655360	evidence/b5/sender-number.png	00000000-0000-0000-0000-0000000000a1	2026-12-06 01:36:10.081494+08
\.


--
-- Data for Name: first_screenings; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.first_screenings (screening_id, report_id, officer_id, chk_information_reviewed, chk_evidence_examined, chk_details_complete, chk_incident_legitimate, chk_report_relevant, screened_at) FROM stdin;
2448ea48-5121-4a97-b945-0c8a8e82b549	00000000-0000-0000-0000-0000000000b2	00000000-0000-0000-0000-0000000000f1	t	t	t	t	t	2026-12-06 01:36:10.081494+08
6f9299cd-d9f1-446f-87b2-820dfdc62026	00000000-0000-0000-0000-0000000000b7	00000000-0000-0000-0000-0000000000f3	t	t	t	t	t	2026-12-06 01:36:10.081494+08
62b4d4c5-51f1-4568-a10a-2031a5c93b3d	00000000-0000-0000-0000-0000000000b3	00000000-0000-0000-0000-0000000000f1	t	t	t	t	t	2026-12-06 01:36:10.081494+08
70915e50-86dd-4a83-aadc-40948d000573	00000000-0000-0000-0000-0000000000b3	00000000-0000-0000-0000-0000000000f1	t	t	t	t	t	2026-12-06 01:36:10.081494+08
\.


--
-- Data for Name: incident_categories; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.incident_categories (category_id, name, requires_specification, sort_order) FROM stdin;
1	Online shopping scam	f	1
2	E-wallet / payment scam	f	2
3	Phishing / smishing	f	3
4	Investment scam	f	4
5	Job / employment scam	f	5
6	Loan scam	f	6
7	Romance scam	f	7
8	Impersonation scam	f	8
9	Prize / lottery scam	f	9
10	Identity theft	f	10
11	Other (Specify)	t	11
\.


--
-- Data for Name: incident_records; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.incident_records (record_id, incident_no, report_id, created_at) FROM stdin;
10b825e0-fbdc-4e00-9419-a93ed190a3b1	INC-00001	00000000-0000-0000-0000-0000000000b2	2026-12-06 01:36:10.081494+08
4a676deb-3b9b-44f4-88b7-5f19094c65a9	INC-00002	00000000-0000-0000-0000-0000000000b7	2026-12-06 01:36:10.081494+08
4e330c8c-798d-43c7-a1a7-325335718f3d	INC-00003	00000000-0000-0000-0000-0000000000b3	2026-12-06 01:36:10.081494+08
\.


--
-- Data for Name: information_requests; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.information_requests (request_id, report_id, requested_by, reason, info_needed, guidance_message, requested_at, due_at, responded_at, response_text) FROM stdin;
00000000-0000-0000-0000-0000000000e1	00000000-0000-0000-0000-0000000000b5	00000000-0000-0000-0000-0000000000f2	Missing payment proof	Payment receipt and the sender's number.	A screenshot of the e-wallet history is enough.	2026-12-06 01:36:10.081494+08	2026-12-09 01:36:10.081494+08	2026-12-06 01:36:10.081494+08	Payment was sent on Nov 11 at 8:40 PM.
\.


--
-- Data for Name: notifications; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.notifications (notification_id, recipient_id, type, title, body, report_id, alert_id, read_at, created_at) FROM stdin;
ec9d3cbd-2691-4caa-b603-c4e742d00920	00000000-0000-0000-0000-0000000000f2	new_report	New report submitted	ITP-2026-0001 was filed in Quezon City.	00000000-0000-0000-0000-0000000000b2	\N	\N	2026-12-06 01:36:10.081494+08
769c6d29-986d-44fa-8581-149d9f95ef21	00000000-0000-0000-0000-0000000000f1	new_report	New report submitted	ITP-2026-0001 was filed in Quezon City.	00000000-0000-0000-0000-0000000000b2	\N	\N	2026-12-06 01:36:10.081494+08
b1ae4963-09e6-49c6-927c-46782ccc21ae	00000000-0000-0000-0000-0000000000a3	report_submitted	Report submitted	ITP-2026-0001 was received and is waiting for review.	00000000-0000-0000-0000-0000000000b2	\N	\N	2026-12-06 01:36:10.081494+08
f5ad0299-8559-461a-8bbc-c9902d4ceb4a	00000000-0000-0000-0000-0000000000a3	status_under_review	Report under review	ITP-2026-0001 is now Under Review.	00000000-0000-0000-0000-0000000000b2	\N	\N	2026-12-06 01:36:10.081494+08
3f7d8c64-6c31-4b84-955c-87f29f27dd20	00000000-0000-0000-0000-0000000000a3	status_verified	Report verified	ITP-2026-0001 was verified.	00000000-0000-0000-0000-0000000000b2	\N	\N	2026-12-06 01:36:10.081494+08
2fddde81-2480-4a7d-bfba-025753e7d331	00000000-0000-0000-0000-0000000000f1	final_review_complete	Final review complete	ITP-2026-0001 passed second screening and is now Verified.	00000000-0000-0000-0000-0000000000b2	\N	\N	2026-12-06 01:36:10.081494+08
9e4ef941-cbe3-49ac-8c19-dce5c6bae547	00000000-0000-0000-0000-0000000000f3	new_report	New report submitted	ITP-2026-0002 was filed in Makati City.	00000000-0000-0000-0000-0000000000b7	\N	\N	2026-12-06 01:36:10.081494+08
8149e19b-30f9-48b7-b82e-14de271f7063	00000000-0000-0000-0000-0000000000a5	report_submitted	Report submitted	ITP-2026-0002 was received and is waiting for review.	00000000-0000-0000-0000-0000000000b7	\N	\N	2026-12-06 01:36:10.081494+08
7ff655b2-9390-479c-bfe9-11621695a1c9	00000000-0000-0000-0000-0000000000a5	status_under_review	Report under review	ITP-2026-0002 is now Under Review.	00000000-0000-0000-0000-0000000000b7	\N	\N	2026-12-06 01:36:10.081494+08
39303e94-a9e7-4dcc-b96f-d4cc56cfcb07	00000000-0000-0000-0000-0000000000a5	status_verified	Report verified	ITP-2026-0002 was verified.	00000000-0000-0000-0000-0000000000b7	\N	\N	2026-12-06 01:36:10.081494+08
aaa3da3d-4909-4896-be56-f3aee25a28ad	00000000-0000-0000-0000-0000000000f3	final_review_complete	Final review complete	ITP-2026-0002 passed second screening and is now Verified.	00000000-0000-0000-0000-0000000000b7	\N	\N	2026-12-06 01:36:10.081494+08
efefc14b-b9b0-4b9b-be2d-06cf1206e40a	00000000-0000-0000-0000-0000000000f2	new_report	New report submitted	ITP-2026-0003 was filed in Quezon City.	00000000-0000-0000-0000-0000000000b1	\N	\N	2026-12-06 01:36:10.081494+08
aab64dc7-c625-42da-b045-0df6907218b3	00000000-0000-0000-0000-0000000000f1	new_report	New report submitted	ITP-2026-0003 was filed in Quezon City.	00000000-0000-0000-0000-0000000000b1	\N	\N	2026-12-06 01:36:10.081494+08
b5b4a4a9-68b8-4104-b70e-00082596c977	00000000-0000-0000-0000-0000000000a2	report_submitted	Report submitted	ITP-2026-0003 was received and is waiting for review.	00000000-0000-0000-0000-0000000000b1	\N	\N	2026-12-06 01:36:10.081494+08
80474730-ff69-4442-bf4b-725c69acc1dc	00000000-0000-0000-0000-0000000000a2	status_under_review	Report under review	ITP-2026-0003 is now Under Review.	00000000-0000-0000-0000-0000000000b1	\N	\N	2026-12-06 01:36:10.081494+08
98d33893-a21f-4832-bc3a-5b9ee13ac40e	00000000-0000-0000-0000-0000000000f2	case_updated	Case updated	ITP-2026-0001 was linked to CASE-001.	00000000-0000-0000-0000-0000000000b2	\N	\N	2026-12-06 01:36:10.081494+08
ac656cb6-a3da-4879-8fc4-1ab97552a180	00000000-0000-0000-0000-0000000000f2	case_updated	Case updated	ITP-2026-0003 was linked to CASE-001.	00000000-0000-0000-0000-0000000000b1	\N	\N	2026-12-06 01:36:10.081494+08
0532b1b5-8fc7-40df-91ff-b6892c168420	00000000-0000-0000-0000-0000000000f2	new_report	New report submitted	ITP-2026-0004 was filed in Quezon City.	00000000-0000-0000-0000-0000000000b3	\N	\N	2026-12-06 01:36:10.081494+08
4152e90d-eef1-48a6-9a54-d5e9f471b470	00000000-0000-0000-0000-0000000000f1	new_report	New report submitted	ITP-2026-0004 was filed in Quezon City.	00000000-0000-0000-0000-0000000000b3	\N	\N	2026-12-06 01:36:10.081494+08
ee438580-b90e-4558-8868-b712b317bc47	00000000-0000-0000-0000-0000000000a1	report_submitted	Report submitted	ITP-2026-0004 was received and is waiting for review.	00000000-0000-0000-0000-0000000000b3	\N	\N	2026-12-06 01:36:10.081494+08
ea14e1f0-7575-4cd6-b215-eba658eab467	00000000-0000-0000-0000-0000000000a1	status_under_review	Report under review	ITP-2026-0004 is now Under Review.	00000000-0000-0000-0000-0000000000b3	\N	\N	2026-12-06 01:36:10.081494+08
9d19c4f6-ca77-4c33-a8fa-73d15a0ce8b8	00000000-0000-0000-0000-0000000000f1	returned_to_officer	Report returned to you	ITP-2026-0004 was returned after second screening. Reason: Evidence doesn't support the claim	00000000-0000-0000-0000-0000000000b3	\N	\N	2026-12-06 01:36:10.081494+08
5ae1878f-5f17-43c5-be36-72bf55cedbdc	00000000-0000-0000-0000-0000000000a1	status_verified	Report verified	ITP-2026-0004 was verified.	00000000-0000-0000-0000-0000000000b3	\N	\N	2026-12-06 01:36:10.081494+08
bc9878a4-b0de-4f01-8512-9b58350b17a0	00000000-0000-0000-0000-0000000000f1	final_review_complete	Final review complete	ITP-2026-0004 passed second screening and is now Verified.	00000000-0000-0000-0000-0000000000b3	\N	\N	2026-12-06 01:36:10.081494+08
699fdb9e-2f8e-4b1b-b407-1b1286fdbdea	00000000-0000-0000-0000-0000000000a1	status_resolved	Report resolved	ITP-2026-0004 has been resolved.	00000000-0000-0000-0000-0000000000b3	\N	\N	2026-12-06 01:36:10.081494+08
b93dc68c-0839-4a04-bc83-aacab5ca7d28	00000000-0000-0000-0000-0000000000f2	new_report	New report submitted	ITP-2026-0005 was filed in Quezon City.	00000000-0000-0000-0000-0000000000b4	\N	\N	2026-12-06 01:36:10.081494+08
31c6ffe4-15c1-47c2-a4aa-6a94a1b119d6	00000000-0000-0000-0000-0000000000f1	new_report	New report submitted	ITP-2026-0005 was filed in Quezon City.	00000000-0000-0000-0000-0000000000b4	\N	\N	2026-12-06 01:36:10.081494+08
9a8de770-f420-438d-8daf-c886bc4f23c5	00000000-0000-0000-0000-0000000000a4	report_submitted	Report submitted	ITP-2026-0005 was received and is waiting for review.	00000000-0000-0000-0000-0000000000b4	\N	\N	2026-12-06 01:36:10.081494+08
37f6e885-c5c9-40b9-bfb0-258f9d67914f	00000000-0000-0000-0000-0000000000a4	status_under_review	Report under review	ITP-2026-0005 is now Under Review.	00000000-0000-0000-0000-0000000000b4	\N	\N	2026-12-06 01:36:10.081494+08
f7c125e5-6828-464f-b378-cf3cb33938f5	00000000-0000-0000-0000-0000000000a4	status_rejected	Report rejected	ITP-2026-0005 was rejected.	00000000-0000-0000-0000-0000000000b4	\N	\N	2026-12-06 01:36:10.081494+08
b517e27b-2227-48fb-bd76-06f723d40dc2	00000000-0000-0000-0000-0000000000f2	new_report	New report submitted	ITP-2026-0006 was filed in Quezon City.	00000000-0000-0000-0000-0000000000b5	\N	\N	2026-12-06 01:36:10.081494+08
074a6395-9963-46b8-b6a5-55768d49f6e7	00000000-0000-0000-0000-0000000000f1	new_report	New report submitted	ITP-2026-0006 was filed in Quezon City.	00000000-0000-0000-0000-0000000000b5	\N	\N	2026-12-06 01:36:10.081494+08
30444cef-d6eb-4768-aa6c-bb02374c0239	00000000-0000-0000-0000-0000000000a1	report_submitted	Report submitted	ITP-2026-0006 was received and is waiting for review.	00000000-0000-0000-0000-0000000000b5	\N	\N	2026-12-06 01:36:10.081494+08
5f47a1f8-6055-4918-872e-3bc88e5631fc	00000000-0000-0000-0000-0000000000a1	status_under_review	Report under review	ITP-2026-0006 is now Under Review.	00000000-0000-0000-0000-0000000000b5	\N	\N	2026-12-06 01:36:10.081494+08
6605a61c-4f14-4e5f-970f-afee319a4898	00000000-0000-0000-0000-0000000000a1	status_needs_more_information	Needs More Information	ITP-2026-0006 needs more information. Respond by Dec 9.	00000000-0000-0000-0000-0000000000b5	\N	\N	2026-12-06 01:36:10.081494+08
9e3c6708-612e-49bf-a927-b6ad4063fed3	00000000-0000-0000-0000-0000000000a1	status_under_review	Report under review	ITP-2026-0006 is now Under Review.	00000000-0000-0000-0000-0000000000b5	\N	\N	2026-12-06 01:36:10.081494+08
a737b9fb-782f-4ad9-b9d6-8c45fea60811	00000000-0000-0000-0000-0000000000f2	reporter_replied	Additional information received	The reporter replied to your request on ITP-2026-0006.	00000000-0000-0000-0000-0000000000b5	\N	\N	2026-12-06 01:36:10.081494+08
c8c59976-dc62-4933-a276-78290969a419	00000000-0000-0000-0000-0000000000a1	info_received_by_officer	Information sent	Your additional information for ITP-2026-0006 was received.	00000000-0000-0000-0000-0000000000b5	\N	\N	2026-12-06 01:36:10.081494+08
eece4262-28a2-4287-837e-ef63ea4a6c56	00000000-0000-0000-0000-0000000000f2	new_report	New report submitted	ITP-2026-0007 was filed in Quezon City.	00000000-0000-0000-0000-0000000000b8	\N	\N	2026-12-06 01:36:10.081494+08
ff6f2c30-1eb1-4e32-9669-16d5c91bbdcb	00000000-0000-0000-0000-0000000000f1	new_report	New report submitted	ITP-2026-0007 was filed in Quezon City.	00000000-0000-0000-0000-0000000000b8	\N	\N	2026-12-06 01:36:10.081494+08
67296d51-8a8c-420c-8a6d-d5f40d8b8ca2	00000000-0000-0000-0000-0000000000a4	report_submitted	Report submitted	ITP-2026-0007 was received and is waiting for review.	00000000-0000-0000-0000-0000000000b8	\N	\N	2026-12-06 01:36:10.081494+08
\.


--
-- Data for Name: password_history; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.password_history (history_id, user_id, password_hash, set_at) FROM stdin;
1	00000000-0000-0000-0000-00000000ad01	$sample$hash$admin01	2026-12-06 01:36:10.081494+08
2	00000000-0000-0000-0000-0000000000f3	$sample$hash$off03	2026-12-06 01:36:10.081494+08
3	00000000-0000-0000-0000-0000000000f2	$sample$hash$off02	2026-12-06 01:36:10.081494+08
4	00000000-0000-0000-0000-0000000000f1	$sample$hash$off01	2026-12-06 01:36:10.081494+08
5	00000000-0000-0000-0000-0000000000a5	$sample$hash$ru05	2026-12-06 01:36:10.081494+08
6	00000000-0000-0000-0000-0000000000a6	$sample$hash$ru06	2026-12-06 01:36:10.081494+08
7	00000000-0000-0000-0000-0000000000a4	$sample$hash$ru04	2026-12-06 01:36:10.081494+08
8	00000000-0000-0000-0000-0000000000a3	$sample$hash$ru03	2026-12-06 01:36:10.081494+08
9	00000000-0000-0000-0000-0000000000a2	$sample$hash$ru02	2026-12-06 01:36:10.081494+08
10	00000000-0000-0000-0000-0000000000a1	$sample$hash$ru01	2026-12-06 01:36:10.081494+08
\.


--
-- Data for Name: personnel_profiles; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.personnel_profiles (user_id, full_name, created_by, created_at) FROM stdin;
00000000-0000-0000-0000-00000000ad01	M. Santos	\N	2026-12-06 01:36:10.081494+08
00000000-0000-0000-0000-0000000000f1	J. Reyes	00000000-0000-0000-0000-00000000ad01	2026-12-06 01:36:10.081494+08
00000000-0000-0000-0000-0000000000f2	L. Cruz	00000000-0000-0000-0000-00000000ad01	2026-12-06 01:36:10.081494+08
00000000-0000-0000-0000-0000000000f3	R. Garcia	00000000-0000-0000-0000-00000000ad01	2026-12-06 01:36:10.081494+08
00000000-0000-0000-0000-0000000000f4	T. Mendoza	00000000-0000-0000-0000-00000000ad01	2026-12-06 01:36:10.081494+08
\.


--
-- Data for Name: reference_counters; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.reference_counters (year, last_number) FROM stdin;
2026	7
\.


--
-- Data for Name: rejection_reasons; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.rejection_reasons (reason_id, name, description, sort_order) FROM stdin;
1	Insufficient or invalid information	The information provided is incomplete or not valid.	1
2	No supporting evidence	There is not enough supporting evidence.	2
3	Outside platform scope	The reported incident is not covered by iTracePH.	3
4	Duplicate report	An existing report covers the same incident.	4
5	Unable to validate incident details	The incident details cannot be verified or confirmed.	5
6	Other	Another valid reason, which the explanation must state.	6
\.


--
-- Data for Name: report_events; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.report_events (event_id, report_id, event_type, status_after, actor_id, message, visible_to_reporter, created_at) FROM stdin;
1	00000000-0000-0000-0000-0000000000b2	submitted	submitted	00000000-0000-0000-0000-0000000000a3	Your report was received and is waiting for review.	t	2026-12-06 01:36:10.081494+08
2	00000000-0000-0000-0000-0000000000b2	review_started	under_review	00000000-0000-0000-0000-0000000000f1	An Authorized Officer is reviewing your report.	t	2026-12-06 01:36:10.081494+08
3	00000000-0000-0000-0000-0000000000b2	first_screening_passed	\N	00000000-0000-0000-0000-0000000000f1	All 5 checks completed. Waiting for second screening.	f	2026-12-06 01:36:10.081494+08
4	00000000-0000-0000-0000-0000000000b2	verified	verified	00000000-0000-0000-0000-00000000ad01	Your report was verified and is ready for monitoring.	t	2026-12-06 01:36:10.081494+08
5	00000000-0000-0000-0000-0000000000b7	submitted	submitted	00000000-0000-0000-0000-0000000000a5	Your report was received and is waiting for review.	t	2026-12-06 01:36:10.081494+08
6	00000000-0000-0000-0000-0000000000b7	review_started	under_review	00000000-0000-0000-0000-0000000000f3	An Authorized Officer is reviewing your report.	t	2026-12-06 01:36:10.081494+08
7	00000000-0000-0000-0000-0000000000b7	first_screening_passed	\N	00000000-0000-0000-0000-0000000000f3	All 5 checks completed. Waiting for second screening.	f	2026-12-06 01:36:10.081494+08
8	00000000-0000-0000-0000-0000000000b7	verified	verified	00000000-0000-0000-0000-00000000ad01	Your report was verified and is ready for monitoring.	t	2026-12-06 01:36:10.081494+08
9	00000000-0000-0000-0000-0000000000b1	submitted	submitted	00000000-0000-0000-0000-0000000000a2	Your report was received and is waiting for review.	t	2026-12-06 01:36:10.081494+08
10	00000000-0000-0000-0000-0000000000b1	review_started	under_review	00000000-0000-0000-0000-0000000000f1	An Authorized Officer is reviewing your report.	t	2026-12-06 01:36:10.081494+08
11	00000000-0000-0000-0000-0000000000b3	submitted	submitted	00000000-0000-0000-0000-0000000000a1	Your report was received and is waiting for review.	t	2026-12-06 01:36:10.081494+08
12	00000000-0000-0000-0000-0000000000b3	review_started	under_review	00000000-0000-0000-0000-0000000000f1	An Authorized Officer is reviewing your report.	t	2026-12-06 01:36:10.081494+08
13	00000000-0000-0000-0000-0000000000b3	first_screening_passed	\N	00000000-0000-0000-0000-0000000000f1	All 5 checks completed. Waiting for second screening.	f	2026-12-06 01:36:10.081494+08
14	00000000-0000-0000-0000-0000000000b3	returned_to_officer	\N	00000000-0000-0000-0000-00000000ad01	Evidence doesn't support the claim	f	2026-12-06 01:36:10.081494+08
15	00000000-0000-0000-0000-0000000000b3	first_screening_passed	\N	00000000-0000-0000-0000-0000000000f1	All 5 checks completed. Waiting for second screening.	f	2026-12-06 01:36:10.081494+08
16	00000000-0000-0000-0000-0000000000b3	verified	verified	00000000-0000-0000-0000-00000000ad01	Your report was verified and is ready for monitoring.	t	2026-12-06 01:36:10.081494+08
17	00000000-0000-0000-0000-0000000000b3	resolved	resolved	00000000-0000-0000-0000-0000000000f1	Your report was resolved.	t	2026-12-06 01:36:10.081494+08
18	00000000-0000-0000-0000-0000000000b4	submitted	submitted	00000000-0000-0000-0000-0000000000a4	Your report was received and is waiting for review.	t	2026-12-06 01:36:10.081494+08
19	00000000-0000-0000-0000-0000000000b4	review_started	under_review	00000000-0000-0000-0000-0000000000f1	An Authorized Officer is reviewing your report.	t	2026-12-06 01:36:10.081494+08
20	00000000-0000-0000-0000-0000000000b4	rejected	rejected	00000000-0000-0000-0000-0000000000f1	Reason: Duplicate report	t	2026-12-06 01:36:10.081494+08
21	00000000-0000-0000-0000-0000000000b5	submitted	submitted	00000000-0000-0000-0000-0000000000a1	Your report was received and is waiting for review.	t	2026-12-06 01:36:10.081494+08
22	00000000-0000-0000-0000-0000000000b5	review_started	under_review	00000000-0000-0000-0000-0000000000f2	An Authorized Officer is reviewing your report.	t	2026-12-06 01:36:10.081494+08
23	00000000-0000-0000-0000-0000000000b5	info_requested	needs_more_information	00000000-0000-0000-0000-0000000000f2	Missing payment proof	t	2026-12-06 01:36:10.081494+08
24	00000000-0000-0000-0000-0000000000b5	info_provided	under_review	00000000-0000-0000-0000-0000000000a1	You added 2 files	t	2026-12-06 01:36:10.081494+08
25	00000000-0000-0000-0000-0000000000b8	submitted	submitted	00000000-0000-0000-0000-0000000000a4	Your report was received and is waiting for review.	t	2026-12-06 01:36:10.081494+08
26	00000000-0000-0000-0000-0000000000b8	withdrawn	withdrawn	00000000-0000-0000-0000-0000000000a4	The report was withdrawn by the reporter.	t	2026-12-06 01:36:10.081494+08
\.


--
-- Data for Name: report_rejections; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.report_rejections (report_id, reason_id, explanation, rejected_by, rejected_at) FROM stdin;
00000000-0000-0000-0000-0000000000b4	4	It describes the same incident as an earlier report, which is still being handled.	00000000-0000-0000-0000-0000000000f1	2026-12-06 01:36:10.081494+08
\.


--
-- Data for Name: report_resolutions; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.report_resolutions (report_id, outcome_message, resolved_by, resolved_at) FROM stdin;
00000000-0000-0000-0000-0000000000b3	The group's accounts were reported to the e-wallet provider and the case was endorsed for further action.	00000000-0000-0000-0000-0000000000f1	2026-12-06 01:36:10.081494+08
\.


--
-- Data for Name: reporting_user_profiles; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.reporting_user_profiles (user_id, first_name, middle_name, surname, birthdate, sex, privacy_accepted_at) FROM stdin;
00000000-0000-0000-0000-0000000000a1	Paolo	\N	Santos	1994-03-02	Male	2026-12-06 01:36:10.081494+08
00000000-0000-0000-0000-0000000000a2	Mark	Lopez	Dizon	1990-07-21	Male	2026-12-06 01:36:10.081494+08
00000000-0000-0000-0000-0000000000a3	Ana	\N	Reyes	1998-11-09	Female	2026-12-06 01:36:10.081494+08
00000000-0000-0000-0000-0000000000a4	Liza	\N	Tan	1987-05-30	Female	2026-12-06 01:36:10.081494+08
00000000-0000-0000-0000-0000000000a5	Ana	Marie	Cruz	2001-01-15	Prefer not to say	2026-12-06 01:36:10.081494+08
00000000-0000-0000-0000-0000000000a6	Juan	\N	Dela Paz	1995-09-12	Male	2026-12-06 01:36:10.081494+08
\.


--
-- Data for Name: reports; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.reports (report_id, reference_no, reporter_id, status, category_id, category_other_text, title, incident_at, description, city_id, incident_platform, suspect_name, suspect_contact_number, ewallet_provider, evidence_note, priority, created_at, updated_at, submitted_at, withdrawn_at, platform_other_text, suspect_link, amount_lost) FROM stdin;
00000000-0000-0000-0000-0000000000b3	ITP-2026-0004	00000000-0000-0000-0000-0000000000a1	resolved	4	\N	Crypto group 30% weekly return	2026-11-18 14:40:00+08	Invited into a crypto group promising 30% weekly returns; withdrawals were blocked.	14	\N	\N	\N	\N	\N	High	2026-12-06 01:36:10.081494+08	2026-12-06 01:36:10.081494+08	2026-12-06 01:36:10.081494+08	\N	\N	\N	\N
00000000-0000-0000-0000-0000000000b4	ITP-2026-0005	00000000-0000-0000-0000-0000000000a4	rejected	1	\N	Duplicate scam report	2026-11-15 08:00:00+08	Same seller and the same order as my earlier report about an unreceived laptop.	14	\N	\N	\N	\N	\N	\N	2026-12-06 01:36:10.081494+08	2026-12-06 01:36:10.081494+08	2026-12-06 01:36:10.081494+08	\N	\N	\N	\N
00000000-0000-0000-0000-0000000000b5	ITP-2026-0006	00000000-0000-0000-0000-0000000000a1	under_review	3	\N	GCash phishing link	2026-11-12 07:30:00+08	An SMS said my e-wallet was locked and linked to a fake log-in page.	14	SMS	\N	\N	\N	\N	\N	2026-12-06 01:36:10.081494+08	2026-12-06 01:36:10.081494+08	2026-12-06 01:36:10.081494+08	\N	\N	\N	\N
00000000-0000-0000-0000-0000000000b8	ITP-2026-0007	00000000-0000-0000-0000-0000000000a4	withdrawn	2	\N	Wrong-send request	2026-11-20 19:00:00+08	Someone asked me to return money that was never actually sent to me.	14	\N	\N	\N	\N	\N	\N	2026-12-06 01:36:10.081494+08	2026-12-06 01:36:10.081494+08	2026-12-06 01:36:10.081494+08	2026-12-06 01:36:10.081494+08	\N	\N	\N
00000000-0000-0000-0000-0000000000b2	ITP-2026-0001	00000000-0000-0000-0000-0000000000a3	verified	6	\N	Instant loan fee scam	2026-11-10 10:00:00+08	Instant loan was approved in the app, then a fee was required before release.	14	Other	Jun FastLoan PH	09175550198	GCash	\N	\N	2026-12-06 01:36:10.081494+08	2026-12-06 01:36:10.081494+08	2026-12-06 01:36:10.081494+08	\N	Loan app	\N	\N
00000000-0000-0000-0000-0000000000b7	ITP-2026-0002	00000000-0000-0000-0000-0000000000a5	verified	6	\N	Fake loan app: suspect Jun	2026-11-03 14:40:00+08	Loan approved, then a 1,500 peso processing fee was required before release.	3	Other	Jun FastLoan PH	09175550198	GCash	\N	\N	2026-12-06 01:36:10.081494+08	2026-12-06 01:36:10.081494+08	2026-12-06 01:36:10.081494+08	\N	Loan app	\N	\N
00000000-0000-0000-0000-0000000000b1	ITP-2026-0003	00000000-0000-0000-0000-0000000000a2	under_review	6	\N	Fake loan app: upfront fee	2026-11-12 09:30:00+08	Offered an instant loan, then asked for a 1,500 peso fee before release.	14	Other	\N	09175550198	\N	\N	\N	2026-12-06 01:36:10.081494+08	2026-12-06 01:36:10.081494+08	2026-12-06 01:36:10.081494+08	\N	Loan app	\N	\N
00000000-0000-0000-0000-0000000000b6	\N	00000000-0000-0000-0000-0000000000a1	draft	2	\N	Unfinished draft about a wrong-send trick	\N	Unfinished draft about a wrong-send trick	14	\N	\N	\N	\N	\N	\N	2026-12-06 01:36:10.081494+08	2026-12-06 01:36:10.081494+08	\N	\N	\N	\N	\N
\.


--
-- Data for Name: safety_tips; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.safety_tips (tip_id, title, body, sort_order, is_active) FROM stdin;
1	Verify suspicious transactions	Confirm the recipient and amount with your bank or e-wallet first.	1	t
2	Protect your info and OTPs	Never share your OTP, PIN, or password with anyone.	2	t
3	Check links before opening	Watch for lookalike links and spoofed numbers before you tap.	3	t
4	Keep your evidence	Save chats, receipts, reference numbers, and profiles.	4	t
5	Use official channels	Call only the hotline on your card or in the official app.	5	t
\.


--
-- Data for Name: scam_alerts; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.scam_alerts (alert_id, category_id, title, summary, status, reference_report_id, report_count, is_published, created_at, updated_at) FROM stdin;
bb1b0a6a-14fb-40c7-a47f-64918e43b258	6	Fake lending app fee	Apps approve a loan, then ask for a processing fee before release.	verified	00000000-0000-0000-0000-0000000000b2	3	t	2026-12-06 01:36:10.081494+08	2026-12-06 01:36:10.081494+08
8b29ada9-9c64-4571-b989-e010246d6545	4	Crypto group promising weekly returns	Groups promise fixed weekly returns and block withdrawals.	resolved	00000000-0000-0000-0000-0000000000b3	1	t	2026-12-06 01:36:10.081494+08	2026-12-06 01:36:10.081494+08
\.


--
-- Data for Name: second_screenings; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.second_screenings (second_screening_id, screening_id, admin_id, decision, return_reason, return_note, decided_at) FROM stdin;
e7240558-30eb-4791-aeec-486cd129331c	2448ea48-5121-4a97-b945-0c8a8e82b549	00000000-0000-0000-0000-00000000ad01	approved	\N	\N	2026-12-06 01:36:10.081494+08
975b11e2-559a-42d7-a6b1-8f59cbc5d9f4	6f9299cd-d9f1-446f-87b2-820dfdc62026	00000000-0000-0000-0000-00000000ad01	approved	\N	\N	2026-12-06 01:36:10.081494+08
5e006f2a-ad6b-4185-854d-a43c09bead7d	62b4d4c5-51f1-4568-a10a-2031a5c93b3d	00000000-0000-0000-0000-00000000ad01	returned	Evidence doesn't support the claim	Please confirm the withdrawal screenshots with the reporter.	2026-12-06 01:36:10.081494+08
d89310ff-cdf6-4808-bc16-d9c58c96aaf4	70915e50-86dd-4a83-aadc-40948d000573	00000000-0000-0000-0000-00000000ad01	approved	\N	\N	2026-12-06 01:36:10.081494+08
\.


--
-- Data for Name: suggestion_dismissals; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.suggestion_dismissals (dismissal_id, source_report_id, suggested_report_id, reason, dismissed_by, dismissed_at) FROM stdin;
\.


--
-- Data for Name: user_sessions; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.user_sessions (session_id, user_id, token_hash, created_at, expires_at, ended_at) FROM stdin;
549b3538-5557-4c93-9a48-5d22ee2ef322	00000000-0000-0000-0000-0000000000f1	$sample$session$1	2026-12-06 01:36:10.081494+08	2026-12-06 01:51:10.081494+08	\N
\.


--
-- Data for Name: users; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.users (user_id, role, email, contact_number, city_id, password_hash, account_status, email_verified_at, push_notifications_enabled, email_notifications_enabled, failed_login_attempts, locked_until, created_at, updated_at) FROM stdin;
00000000-0000-0000-0000-00000000ad01	admin	admin.santos@example.com	\N	\N	$sample$hash$admin01	active	2026-12-06 01:36:10.081494+08	f	f	0	\N	2026-12-06 01:36:10.081494+08	2026-12-06 01:36:10.081494+08
00000000-0000-0000-0000-0000000000f3	authorized_officer	r.garcia@example.com	09170000003	3	$sample$hash$off03	active	2026-12-06 01:36:10.081494+08	f	f	0	\N	2026-12-06 01:36:10.081494+08	2026-12-06 01:36:10.081494+08
00000000-0000-0000-0000-0000000000f4	authorized_officer	t.mendoza@example.com	09170000004	12	\N	active	2026-12-06 01:36:10.081494+08	f	f	0	\N	2026-12-06 01:36:10.081494+08	2026-12-06 01:36:10.081494+08
00000000-0000-0000-0000-0000000000f2	authorized_officer	l.cruz@example.com	09170000002	14	$sample$hash$off02	active	2026-12-06 01:36:10.081494+08	f	f	0	\N	2026-12-06 01:36:10.081494+08	2026-12-06 01:36:10.081494+08
00000000-0000-0000-0000-0000000000f1	authorized_officer	j.reyes@example.com	09170000001	14	$sample$hash$off01	active	2026-12-06 01:36:10.081494+08	f	f	0	\N	2026-12-06 01:36:10.081494+08	2026-12-06 01:36:10.081494+08
00000000-0000-0000-0000-0000000000a5	reporting_user	ana.cruz@example.com	09171110005	3	$sample$hash$ru05	active	2026-12-06 01:36:10.081494+08	f	f	0	\N	2026-12-06 01:36:10.081494+08	2026-12-06 01:36:10.081494+08
00000000-0000-0000-0000-0000000000a4	reporting_user	liza.tan@example.com	09171110004	14	$sample$hash$ru04	active	2026-12-06 01:36:10.081494+08	f	f	0	\N	2026-12-06 01:36:10.081494+08	2026-12-06 01:36:10.081494+08
00000000-0000-0000-0000-0000000000a3	reporting_user	ana.reyes@example.com	09171110003	14	$sample$hash$ru03	active	2026-12-06 01:36:10.081494+08	f	f	0	\N	2026-12-06 01:36:10.081494+08	2026-12-06 01:36:10.081494+08
00000000-0000-0000-0000-0000000000a2	reporting_user	mark.dizon@example.com	09171110002	14	$sample$hash$ru02	active	2026-12-06 01:36:10.081494+08	f	f	0	\N	2026-12-06 01:36:10.081494+08	2026-12-06 01:36:10.081494+08
00000000-0000-0000-0000-0000000000a1	reporting_user	paolo.santos@example.com	09171110001	14	$sample$hash$ru01	active	2026-12-06 01:36:10.081494+08	f	f	0	\N	2026-12-06 01:36:10.081494+08	2026-12-06 01:36:10.081494+08
00000000-0000-0000-0000-0000000000a6	reporting_user	juan.delapaz@example.com	09171110006	6	$sample$hash$ru06	suspended	2026-12-06 01:36:10.081494+08	f	f	0	\N	2026-12-06 01:36:10.081494+08	2026-12-06 01:36:10.081494+08
\.


--
-- Data for Name: verification_codes; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.verification_codes (code_id, purpose, user_id, subject_email, channel, sent_to, code_hash, is_resend, created_at, expires_at, resend_available_at, consumed_at, invalidated_at) FROM stdin;
88671b96-0b34-4d90-a1a8-023f17586aae	officer_setup	00000000-0000-0000-0000-0000000000f4	t.mendoza@example.com	email	t.mendoza@example.com	$sample$token$setup01	f	2026-12-06 01:36:10.081494+08	2026-12-07 01:36:10.081494+08	2026-12-06 01:41:10.081494+08	\N	\N
42e120bd-762a-4824-b6ec-a844bf03f739	registration	\N	new.user@example.com	email	new.user@example.com	$sample$otp$1	f	2026-12-06 01:36:10.081494+08	2026-12-06 01:41:10.081494+08	2026-12-06 01:37:10.081494+08	\N	2026-12-06 01:37:10.081494+08
bae89e6a-a7d4-4e2b-9f46-38cb440d88bb	registration	\N	new.user@example.com	email	new.user@example.com	$sample$otp$2	t	2026-12-06 01:37:10.081494+08	2026-12-06 01:42:10.081494+08	2026-12-06 01:38:10.081494+08	\N	\N
\.


--
-- Name: account_status_changes_change_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.account_status_changes_change_id_seq', 16, true);


--
-- Name: audit_logs_log_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.audit_logs_log_id_seq', 10, true);


--
-- Name: authorities_authority_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.authorities_authority_id_seq', 4, true);


--
-- Name: case_no_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.case_no_seq', 4, true);


--
-- Name: cities_city_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.cities_city_id_seq', 17, true);


--
-- Name: incident_categories_category_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.incident_categories_category_id_seq', 11, true);


--
-- Name: incident_no_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.incident_no_seq', 6, true);


--
-- Name: password_history_history_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.password_history_history_id_seq', 13, true);


--
-- Name: rejection_reasons_reason_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.rejection_reasons_reason_id_seq', 6, true);


--
-- Name: report_events_event_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.report_events_event_id_seq', 63, true);


--
-- Name: safety_tips_tip_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.safety_tips_tip_id_seq', 5, true);


--
-- Name: account_status_changes pk_account_status_changes; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.account_status_changes
    ADD CONSTRAINT pk_account_status_changes PRIMARY KEY (change_id);


--
-- Name: audit_logs pk_audit_logs; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_logs
    ADD CONSTRAINT pk_audit_logs PRIMARY KEY (log_id);


--
-- Name: authorities pk_authorities; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.authorities
    ADD CONSTRAINT pk_authorities PRIMARY KEY (authority_id);


--
-- Name: case_assignees pk_case_assignees; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.case_assignees
    ADD CONSTRAINT pk_case_assignees PRIMARY KEY (case_id, officer_id);


--
-- Name: case_reports pk_case_reports; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.case_reports
    ADD CONSTRAINT pk_case_reports PRIMARY KEY (case_id, report_id);


--
-- Name: cases pk_cases; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cases
    ADD CONSTRAINT pk_cases PRIMARY KEY (case_id);


--
-- Name: category_authorities pk_category_authorities; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.category_authorities
    ADD CONSTRAINT pk_category_authorities PRIMARY KEY (category_id, authority_id);


--
-- Name: cities pk_cities; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cities
    ADD CONSTRAINT pk_cities PRIMARY KEY (city_id);


--
-- Name: evidence_access pk_evidence_access; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.evidence_access
    ADD CONSTRAINT pk_evidence_access PRIMARY KEY (report_id, officer_id);


--
-- Name: evidence_files pk_evidence_files; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.evidence_files
    ADD CONSTRAINT pk_evidence_files PRIMARY KEY (evidence_id);


--
-- Name: first_screenings pk_first_screenings; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.first_screenings
    ADD CONSTRAINT pk_first_screenings PRIMARY KEY (screening_id);


--
-- Name: incident_categories pk_incident_categories; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.incident_categories
    ADD CONSTRAINT pk_incident_categories PRIMARY KEY (category_id);


--
-- Name: incident_records pk_incident_records; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.incident_records
    ADD CONSTRAINT pk_incident_records PRIMARY KEY (record_id);


--
-- Name: information_requests pk_information_requests; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.information_requests
    ADD CONSTRAINT pk_information_requests PRIMARY KEY (request_id);


--
-- Name: notifications pk_notifications; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notifications
    ADD CONSTRAINT pk_notifications PRIMARY KEY (notification_id);


--
-- Name: password_history pk_password_history; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.password_history
    ADD CONSTRAINT pk_password_history PRIMARY KEY (history_id);


--
-- Name: personnel_profiles pk_personnel_profiles; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.personnel_profiles
    ADD CONSTRAINT pk_personnel_profiles PRIMARY KEY (user_id);


--
-- Name: reference_counters pk_reference_counters; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reference_counters
    ADD CONSTRAINT pk_reference_counters PRIMARY KEY (year);


--
-- Name: rejection_reasons pk_rejection_reasons; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rejection_reasons
    ADD CONSTRAINT pk_rejection_reasons PRIMARY KEY (reason_id);


--
-- Name: report_events pk_report_events; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.report_events
    ADD CONSTRAINT pk_report_events PRIMARY KEY (event_id);


--
-- Name: report_rejections pk_report_rejections; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.report_rejections
    ADD CONSTRAINT pk_report_rejections PRIMARY KEY (report_id);


--
-- Name: report_resolutions pk_report_resolutions; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.report_resolutions
    ADD CONSTRAINT pk_report_resolutions PRIMARY KEY (report_id);


--
-- Name: reporting_user_profiles pk_reporting_user_profiles; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reporting_user_profiles
    ADD CONSTRAINT pk_reporting_user_profiles PRIMARY KEY (user_id);


--
-- Name: reports pk_reports; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reports
    ADD CONSTRAINT pk_reports PRIMARY KEY (report_id);


--
-- Name: safety_tips pk_safety_tips; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.safety_tips
    ADD CONSTRAINT pk_safety_tips PRIMARY KEY (tip_id);


--
-- Name: scam_alerts pk_scam_alerts; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.scam_alerts
    ADD CONSTRAINT pk_scam_alerts PRIMARY KEY (alert_id);


--
-- Name: second_screenings pk_second_screenings; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.second_screenings
    ADD CONSTRAINT pk_second_screenings PRIMARY KEY (second_screening_id);


--
-- Name: suggestion_dismissals pk_suggestion_dismissals; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.suggestion_dismissals
    ADD CONSTRAINT pk_suggestion_dismissals PRIMARY KEY (dismissal_id);


--
-- Name: user_sessions pk_user_sessions; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_sessions
    ADD CONSTRAINT pk_user_sessions PRIMARY KEY (session_id);


--
-- Name: users pk_users; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT pk_users PRIMARY KEY (user_id);


--
-- Name: verification_codes pk_verification_codes; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.verification_codes
    ADD CONSTRAINT pk_verification_codes PRIMARY KEY (code_id);


--
-- Name: authorities uq_authorities_name; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.authorities
    ADD CONSTRAINT uq_authorities_name UNIQUE (name);


--
-- Name: authorities uq_authorities_short_name; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.authorities
    ADD CONSTRAINT uq_authorities_short_name UNIQUE (short_name);


--
-- Name: authorities uq_authorities_sort; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.authorities
    ADD CONSTRAINT uq_authorities_sort UNIQUE (sort_order);


--
-- Name: case_reports uq_case_reports_report; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.case_reports
    ADD CONSTRAINT uq_case_reports_report UNIQUE (report_id);


--
-- Name: cases uq_cases_no; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cases
    ADD CONSTRAINT uq_cases_no UNIQUE (case_no);


--
-- Name: cities uq_cities_name; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cities
    ADD CONSTRAINT uq_cities_name UNIQUE (name);


--
-- Name: evidence_files uq_evidence_files_storage_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.evidence_files
    ADD CONSTRAINT uq_evidence_files_storage_key UNIQUE (storage_key);


--
-- Name: incident_categories uq_incident_categories_name; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.incident_categories
    ADD CONSTRAINT uq_incident_categories_name UNIQUE (name);


--
-- Name: incident_categories uq_incident_categories_sort; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.incident_categories
    ADD CONSTRAINT uq_incident_categories_sort UNIQUE (sort_order);


--
-- Name: incident_records uq_incident_records_no; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.incident_records
    ADD CONSTRAINT uq_incident_records_no UNIQUE (incident_no);


--
-- Name: incident_records uq_incident_records_report; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.incident_records
    ADD CONSTRAINT uq_incident_records_report UNIQUE (report_id);


--
-- Name: rejection_reasons uq_rejection_reasons_name; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rejection_reasons
    ADD CONSTRAINT uq_rejection_reasons_name UNIQUE (name);


--
-- Name: rejection_reasons uq_rejection_reasons_sort; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rejection_reasons
    ADD CONSTRAINT uq_rejection_reasons_sort UNIQUE (sort_order);


--
-- Name: reports uq_reports_reference_no; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reports
    ADD CONSTRAINT uq_reports_reference_no UNIQUE (reference_no);


--
-- Name: safety_tips uq_safety_tips_sort; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.safety_tips
    ADD CONSTRAINT uq_safety_tips_sort UNIQUE (sort_order);


--
-- Name: second_screenings uq_second_screenings_screening; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.second_screenings
    ADD CONSTRAINT uq_second_screenings_screening UNIQUE (screening_id);


--
-- Name: suggestion_dismissals uq_suggestion_dismissals_pair; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.suggestion_dismissals
    ADD CONSTRAINT uq_suggestion_dismissals_pair UNIQUE (source_report_id, suggested_report_id);


--
-- Name: user_sessions uq_user_sessions_token; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_sessions
    ADD CONSTRAINT uq_user_sessions_token UNIQUE (token_hash);


--
-- Name: users uq_users_email; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT uq_users_email UNIQUE (email);


--
-- Name: ix_asc_user_time; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_asc_user_time ON public.account_status_changes USING btree (user_id, changed_at DESC);


--
-- Name: ix_audit_logs_actor; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_audit_logs_actor ON public.audit_logs USING btree (actor_id);


--
-- Name: ix_audit_logs_report_time; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_audit_logs_report_time ON public.audit_logs USING btree (report_id, created_at DESC);


--
-- Name: ix_case_assignees_officer; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_case_assignees_officer ON public.case_assignees USING btree (officer_id);


--
-- Name: ix_evidence_access_officer; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_evidence_access_officer ON public.evidence_access USING btree (officer_id);


--
-- Name: ix_evidence_files_report; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_evidence_files_report ON public.evidence_files USING btree (report_id);


--
-- Name: ix_evidence_files_request; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_evidence_files_request ON public.evidence_files USING btree (request_id) WHERE (request_id IS NOT NULL);


--
-- Name: ix_first_screenings_officer; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_first_screenings_officer ON public.first_screenings USING btree (officer_id);


--
-- Name: ix_first_screenings_report; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_first_screenings_report ON public.first_screenings USING btree (report_id, screened_at DESC);


--
-- Name: ix_information_requests_due; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_information_requests_due ON public.information_requests USING btree (due_at) WHERE (responded_at IS NULL);


--
-- Name: ix_information_requests_rep; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_information_requests_rep ON public.information_requests USING btree (report_id, requested_at DESC);


--
-- Name: ix_notifications_recipient; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_notifications_recipient ON public.notifications USING btree (recipient_id, created_at DESC);


--
-- Name: ix_notifications_unread; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_notifications_unread ON public.notifications USING btree (recipient_id) WHERE (read_at IS NULL);


--
-- Name: ix_password_history_user; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_password_history_user ON public.password_history USING btree (user_id);


--
-- Name: ix_report_events_report; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_report_events_report ON public.report_events USING btree (report_id, created_at);


--
-- Name: ix_report_rejections_reason; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_report_rejections_reason ON public.report_rejections USING btree (reason_id);


--
-- Name: ix_reports_category; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_reports_category ON public.reports USING btree (category_id);


--
-- Name: ix_reports_city_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_reports_city_status ON public.reports USING btree (city_id, status, submitted_at DESC);


--
-- Name: ix_reports_reporter_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_reports_reporter_status ON public.reports USING btree (reporter_id, status);


--
-- Name: ix_reports_suspect_contact; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_reports_suspect_contact ON public.reports USING btree (suspect_contact_number) WHERE (suspect_contact_number IS NOT NULL);


--
-- Name: ix_reports_suspect_name; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_reports_suspect_name ON public.reports USING btree (lower((suspect_name)::text)) WHERE (suspect_name IS NOT NULL);


--
-- Name: ix_scam_alerts_published; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_scam_alerts_published ON public.scam_alerts USING btree (category_id, updated_at DESC) WHERE is_published;


--
-- Name: ix_sd_suggested; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_sd_suggested ON public.suggestion_dismissals USING btree (suggested_report_id);


--
-- Name: ix_second_screenings_admin; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_second_screenings_admin ON public.second_screenings USING btree (admin_id);


--
-- Name: ix_user_sessions_user; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_user_sessions_user ON public.user_sessions USING btree (user_id, expires_at DESC);


--
-- Name: ix_users_city; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_users_city ON public.users USING btree (city_id);


--
-- Name: ix_users_contact_number; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_users_contact_number ON public.users USING btree (contact_number);


--
-- Name: ix_users_role_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_users_role_status ON public.users USING btree (role, account_status);


--
-- Name: ix_verification_codes_user; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_verification_codes_user ON public.verification_codes USING btree (user_id);


--
-- Name: uq_case_reports_one_original; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX uq_case_reports_one_original ON public.case_reports USING btree (case_id) WHERE is_original;


--
-- Name: uq_information_requests_one_open; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX uq_information_requests_one_open ON public.information_requests USING btree (report_id) WHERE (responded_at IS NULL);


--
-- Name: uq_verification_codes_one_active; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX uq_verification_codes_one_active ON public.verification_codes USING btree (subject_email, purpose) WHERE ((consumed_at IS NULL) AND (invalidated_at IS NULL));


--
-- Name: account_status_changes trg_account_status_after; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_account_status_after AFTER INSERT ON public.account_status_changes FOR EACH ROW EXECUTE FUNCTION public.fn_account_status_change();


--
-- Name: account_status_changes trg_account_status_before; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_account_status_before BEFORE INSERT ON public.account_status_changes FOR EACH ROW EXECUTE FUNCTION public.fn_account_status_change();


--
-- Name: account_status_changes trg_account_status_permanent; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_account_status_permanent BEFORE DELETE OR UPDATE ON public.account_status_changes FOR EACH ROW EXECUTE FUNCTION public.fn_block_change();


--
-- Name: audit_logs trg_audit_logs_append_only; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_audit_logs_append_only BEFORE DELETE OR UPDATE ON public.audit_logs FOR EACH ROW EXECUTE FUNCTION public.fn_block_change();


--
-- Name: case_assignees trg_case_assignee_guard; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_case_assignee_guard BEFORE INSERT OR UPDATE ON public.case_assignees FOR EACH ROW EXECUTE FUNCTION public.fn_case_assignee_guard();


--
-- Name: cases trg_case_guard; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_case_guard BEFORE INSERT ON public.cases FOR EACH ROW EXECUTE FUNCTION public.fn_case_guard();


--
-- Name: case_reports trg_case_report_after; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_case_report_after AFTER INSERT ON public.case_reports FOR EACH ROW EXECUTE FUNCTION public.fn_case_report();


--
-- Name: case_reports trg_case_report_before; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_case_report_before BEFORE INSERT ON public.case_reports FOR EACH ROW EXECUTE FUNCTION public.fn_case_report();


--
-- Name: case_reports trg_case_report_permanent; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_case_report_permanent BEFORE DELETE OR UPDATE ON public.case_reports FOR EACH ROW EXECUTE FUNCTION public.fn_block_change();


--
-- Name: suggestion_dismissals trg_dismissal_after; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_dismissal_after AFTER INSERT OR DELETE ON public.suggestion_dismissals FOR EACH ROW EXECUTE FUNCTION public.fn_dismissal();


--
-- Name: suggestion_dismissals trg_dismissal_before; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_dismissal_before BEFORE INSERT ON public.suggestion_dismissals FOR EACH ROW EXECUTE FUNCTION public.fn_dismissal();


--
-- Name: suggestion_dismissals trg_dismissal_no_update; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_dismissal_no_update BEFORE UPDATE ON public.suggestion_dismissals FOR EACH ROW EXECUTE FUNCTION public.fn_dismissal();


--
-- Name: evidence_access trg_evidence_access_after; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_evidence_access_after AFTER INSERT OR UPDATE ON public.evidence_access FOR EACH ROW EXECUTE FUNCTION public.fn_evidence_access();


--
-- Name: evidence_access trg_evidence_access_before; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_evidence_access_before BEFORE INSERT OR UPDATE ON public.evidence_access FOR EACH ROW EXECUTE FUNCTION public.fn_evidence_access();


--
-- Name: evidence_files trg_evidence_guard; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_evidence_guard BEFORE INSERT OR DELETE OR UPDATE ON public.evidence_files FOR EACH ROW EXECUTE FUNCTION public.fn_evidence_guard();


--
-- Name: first_screenings trg_first_screening_after; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_first_screening_after AFTER INSERT ON public.first_screenings FOR EACH ROW EXECUTE FUNCTION public.fn_first_screening();


--
-- Name: first_screenings trg_first_screening_before; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_first_screening_before BEFORE INSERT ON public.first_screenings FOR EACH ROW EXECUTE FUNCTION public.fn_first_screening();


--
-- Name: first_screenings trg_first_screening_permanent; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_first_screening_permanent BEFORE DELETE OR UPDATE ON public.first_screenings FOR EACH ROW EXECUTE FUNCTION public.fn_block_change();


--
-- Name: incident_records trg_incident_records_permanent; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_incident_records_permanent BEFORE DELETE OR UPDATE ON public.incident_records FOR EACH ROW EXECUTE FUNCTION public.fn_block_change();


--
-- Name: information_requests trg_info_request_after; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_info_request_after AFTER INSERT OR UPDATE ON public.information_requests FOR EACH ROW EXECUTE FUNCTION public.fn_info_request_after();


--
-- Name: information_requests trg_info_request_before; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_info_request_before BEFORE INSERT OR UPDATE ON public.information_requests FOR EACH ROW EXECUTE FUNCTION public.fn_info_request_before();


--
-- Name: information_requests trg_info_request_no_delete; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_info_request_no_delete BEFORE DELETE ON public.information_requests FOR EACH ROW EXECUTE FUNCTION public.fn_block_change();


--
-- Name: personnel_profiles trg_personnel_profile_guard; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_personnel_profile_guard BEFORE INSERT OR UPDATE ON public.personnel_profiles FOR EACH ROW EXECUTE FUNCTION public.fn_personnel_profile_guard();


--
-- Name: report_rejections trg_rejection_after; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_rejection_after AFTER INSERT ON public.report_rejections FOR EACH ROW EXECUTE FUNCTION public.fn_rejection();


--
-- Name: report_rejections trg_rejection_before; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_rejection_before BEFORE INSERT ON public.report_rejections FOR EACH ROW EXECUTE FUNCTION public.fn_rejection();


--
-- Name: report_rejections trg_rejection_permanent; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_rejection_permanent BEFORE DELETE OR UPDATE ON public.report_rejections FOR EACH ROW EXECUTE FUNCTION public.fn_block_change();


--
-- Name: report_events trg_report_events_append_only; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_report_events_append_only BEFORE DELETE OR UPDATE ON public.report_events FOR EACH ROW EXECUTE FUNCTION public.fn_block_change();


--
-- Name: reporting_user_profiles trg_reporting_profile_guard; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_reporting_profile_guard BEFORE INSERT OR UPDATE ON public.reporting_user_profiles FOR EACH ROW EXECUTE FUNCTION public.fn_reporting_profile_guard();


--
-- Name: reports trg_reports_after; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_reports_after AFTER INSERT OR UPDATE OF status ON public.reports FOR EACH ROW EXECUTE FUNCTION public.fn_reports_after();


--
-- Name: reports trg_reports_before; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_reports_before BEFORE INSERT OR UPDATE ON public.reports FOR EACH ROW EXECUTE FUNCTION public.fn_reports_before();


--
-- Name: reports trg_reports_delete_guard; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_reports_delete_guard BEFORE DELETE ON public.reports FOR EACH ROW EXECUTE FUNCTION public.fn_reports_delete_guard();


--
-- Name: reports trg_reports_title; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_reports_title BEFORE INSERT OR UPDATE ON public.reports FOR EACH ROW EXECUTE FUNCTION public.fn_reports_title();


--
-- Name: report_resolutions trg_resolution_after; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_resolution_after AFTER INSERT ON public.report_resolutions FOR EACH ROW EXECUTE FUNCTION public.fn_resolution();


--
-- Name: report_resolutions trg_resolution_before; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_resolution_before BEFORE INSERT ON public.report_resolutions FOR EACH ROW EXECUTE FUNCTION public.fn_resolution();


--
-- Name: report_resolutions trg_resolution_permanent; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_resolution_permanent BEFORE DELETE OR UPDATE ON public.report_resolutions FOR EACH ROW EXECUTE FUNCTION public.fn_block_change();


--
-- Name: scam_alerts trg_scam_alerts_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_scam_alerts_updated_at BEFORE UPDATE ON public.scam_alerts FOR EACH ROW EXECUTE FUNCTION public.fn_set_updated_at();


--
-- Name: second_screenings trg_second_screening_after; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_second_screening_after AFTER INSERT ON public.second_screenings FOR EACH ROW EXECUTE FUNCTION public.fn_second_screening();


--
-- Name: second_screenings trg_second_screening_before; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_second_screening_before BEFORE INSERT ON public.second_screenings FOR EACH ROW EXECUTE FUNCTION public.fn_second_screening();


--
-- Name: second_screenings trg_second_screening_permanent; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_second_screening_permanent BEFORE DELETE OR UPDATE ON public.second_screenings FOR EACH ROW EXECUTE FUNCTION public.fn_block_change();


--
-- Name: users trg_users_guard; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_users_guard BEFORE UPDATE ON public.users FOR EACH ROW EXECUTE FUNCTION public.fn_users_guard();


--
-- Name: users trg_users_password_history; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_users_password_history AFTER INSERT OR UPDATE OF password_hash ON public.users FOR EACH ROW EXECUTE FUNCTION public.fn_users_password_history();


--
-- Name: users trg_users_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_users_updated_at BEFORE UPDATE ON public.users FOR EACH ROW EXECUTE FUNCTION public.fn_set_updated_at();


--
-- Name: verification_codes trg_verification_code_replace; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_verification_code_replace BEFORE INSERT ON public.verification_codes FOR EACH ROW EXECUTE FUNCTION public.fn_verification_code_replace();


--
-- Name: account_status_changes fk_asc_changed_by; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.account_status_changes
    ADD CONSTRAINT fk_asc_changed_by FOREIGN KEY (changed_by) REFERENCES public.users(user_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: account_status_changes fk_asc_user; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.account_status_changes
    ADD CONSTRAINT fk_asc_user FOREIGN KEY (user_id) REFERENCES public.users(user_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: audit_logs fk_audit_logs_actor; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_logs
    ADD CONSTRAINT fk_audit_logs_actor FOREIGN KEY (actor_id) REFERENCES public.users(user_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: audit_logs fk_audit_logs_evidence; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_logs
    ADD CONSTRAINT fk_audit_logs_evidence FOREIGN KEY (evidence_id) REFERENCES public.evidence_files(evidence_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: audit_logs fk_audit_logs_report; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_logs
    ADD CONSTRAINT fk_audit_logs_report FOREIGN KEY (report_id) REFERENCES public.reports(report_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: case_assignees fk_case_assignees_case; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.case_assignees
    ADD CONSTRAINT fk_case_assignees_case FOREIGN KEY (case_id) REFERENCES public.cases(case_id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: case_assignees fk_case_assignees_officer; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.case_assignees
    ADD CONSTRAINT fk_case_assignees_officer FOREIGN KEY (officer_id) REFERENCES public.users(user_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: case_reports fk_case_reports_added_by; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.case_reports
    ADD CONSTRAINT fk_case_reports_added_by FOREIGN KEY (added_by) REFERENCES public.users(user_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: case_reports fk_case_reports_case; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.case_reports
    ADD CONSTRAINT fk_case_reports_case FOREIGN KEY (case_id) REFERENCES public.cases(case_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: case_reports fk_case_reports_report; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.case_reports
    ADD CONSTRAINT fk_case_reports_report FOREIGN KEY (report_id) REFERENCES public.reports(report_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: cases fk_cases_created_by; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cases
    ADD CONSTRAINT fk_cases_created_by FOREIGN KEY (created_by) REFERENCES public.users(user_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: category_authorities fk_category_authorities_authority; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.category_authorities
    ADD CONSTRAINT fk_category_authorities_authority FOREIGN KEY (authority_id) REFERENCES public.authorities(authority_id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: category_authorities fk_category_authorities_category; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.category_authorities
    ADD CONSTRAINT fk_category_authorities_category FOREIGN KEY (category_id) REFERENCES public.incident_categories(category_id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: evidence_access fk_evidence_access_officer; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.evidence_access
    ADD CONSTRAINT fk_evidence_access_officer FOREIGN KEY (officer_id) REFERENCES public.users(user_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: evidence_access fk_evidence_access_report; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.evidence_access
    ADD CONSTRAINT fk_evidence_access_report FOREIGN KEY (report_id) REFERENCES public.reports(report_id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: evidence_access fk_evidence_access_updated_by; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.evidence_access
    ADD CONSTRAINT fk_evidence_access_updated_by FOREIGN KEY (updated_by) REFERENCES public.users(user_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: evidence_files fk_evidence_files_report; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.evidence_files
    ADD CONSTRAINT fk_evidence_files_report FOREIGN KEY (report_id) REFERENCES public.reports(report_id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: evidence_files fk_evidence_files_request; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.evidence_files
    ADD CONSTRAINT fk_evidence_files_request FOREIGN KEY (request_id) REFERENCES public.information_requests(request_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: evidence_files fk_evidence_files_uploaded_by; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.evidence_files
    ADD CONSTRAINT fk_evidence_files_uploaded_by FOREIGN KEY (uploaded_by) REFERENCES public.users(user_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: first_screenings fk_first_screenings_officer; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.first_screenings
    ADD CONSTRAINT fk_first_screenings_officer FOREIGN KEY (officer_id) REFERENCES public.users(user_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: first_screenings fk_first_screenings_report; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.first_screenings
    ADD CONSTRAINT fk_first_screenings_report FOREIGN KEY (report_id) REFERENCES public.reports(report_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: incident_records fk_incident_records_report; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.incident_records
    ADD CONSTRAINT fk_incident_records_report FOREIGN KEY (report_id) REFERENCES public.reports(report_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: information_requests fk_ir_report; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.information_requests
    ADD CONSTRAINT fk_ir_report FOREIGN KEY (report_id) REFERENCES public.reports(report_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: information_requests fk_ir_requested_by; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.information_requests
    ADD CONSTRAINT fk_ir_requested_by FOREIGN KEY (requested_by) REFERENCES public.users(user_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: notifications fk_notifications_alert; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notifications
    ADD CONSTRAINT fk_notifications_alert FOREIGN KEY (alert_id) REFERENCES public.scam_alerts(alert_id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: notifications fk_notifications_recipient; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notifications
    ADD CONSTRAINT fk_notifications_recipient FOREIGN KEY (recipient_id) REFERENCES public.users(user_id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: notifications fk_notifications_report; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notifications
    ADD CONSTRAINT fk_notifications_report FOREIGN KEY (report_id) REFERENCES public.reports(report_id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: password_history fk_password_history_user; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.password_history
    ADD CONSTRAINT fk_password_history_user FOREIGN KEY (user_id) REFERENCES public.users(user_id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: personnel_profiles fk_personnel_profiles_created_by; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.personnel_profiles
    ADD CONSTRAINT fk_personnel_profiles_created_by FOREIGN KEY (created_by) REFERENCES public.users(user_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: personnel_profiles fk_personnel_profiles_user; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.personnel_profiles
    ADD CONSTRAINT fk_personnel_profiles_user FOREIGN KEY (user_id) REFERENCES public.users(user_id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: report_events fk_report_events_actor; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.report_events
    ADD CONSTRAINT fk_report_events_actor FOREIGN KEY (actor_id) REFERENCES public.users(user_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: report_events fk_report_events_report; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.report_events
    ADD CONSTRAINT fk_report_events_report FOREIGN KEY (report_id) REFERENCES public.reports(report_id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: report_rejections fk_report_rejections_reason; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.report_rejections
    ADD CONSTRAINT fk_report_rejections_reason FOREIGN KEY (reason_id) REFERENCES public.rejection_reasons(reason_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: report_rejections fk_report_rejections_rejected_by; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.report_rejections
    ADD CONSTRAINT fk_report_rejections_rejected_by FOREIGN KEY (rejected_by) REFERENCES public.users(user_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: report_rejections fk_report_rejections_report; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.report_rejections
    ADD CONSTRAINT fk_report_rejections_report FOREIGN KEY (report_id) REFERENCES public.reports(report_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: report_resolutions fk_report_resolutions_report; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.report_resolutions
    ADD CONSTRAINT fk_report_resolutions_report FOREIGN KEY (report_id) REFERENCES public.reports(report_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: report_resolutions fk_report_resolutions_resolved_by; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.report_resolutions
    ADD CONSTRAINT fk_report_resolutions_resolved_by FOREIGN KEY (resolved_by) REFERENCES public.users(user_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: reporting_user_profiles fk_reporting_user_profiles_user; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reporting_user_profiles
    ADD CONSTRAINT fk_reporting_user_profiles_user FOREIGN KEY (user_id) REFERENCES public.users(user_id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: reports fk_reports_category; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reports
    ADD CONSTRAINT fk_reports_category FOREIGN KEY (category_id) REFERENCES public.incident_categories(category_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: reports fk_reports_city; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reports
    ADD CONSTRAINT fk_reports_city FOREIGN KEY (city_id) REFERENCES public.cities(city_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: reports fk_reports_reporter; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reports
    ADD CONSTRAINT fk_reports_reporter FOREIGN KEY (reporter_id) REFERENCES public.users(user_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: scam_alerts fk_scam_alerts_category; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.scam_alerts
    ADD CONSTRAINT fk_scam_alerts_category FOREIGN KEY (category_id) REFERENCES public.incident_categories(category_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: scam_alerts fk_scam_alerts_report; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.scam_alerts
    ADD CONSTRAINT fk_scam_alerts_report FOREIGN KEY (reference_report_id) REFERENCES public.reports(report_id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: suggestion_dismissals fk_sd_dismissed_by; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.suggestion_dismissals
    ADD CONSTRAINT fk_sd_dismissed_by FOREIGN KEY (dismissed_by) REFERENCES public.users(user_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: suggestion_dismissals fk_sd_source; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.suggestion_dismissals
    ADD CONSTRAINT fk_sd_source FOREIGN KEY (source_report_id) REFERENCES public.reports(report_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: suggestion_dismissals fk_sd_suggested; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.suggestion_dismissals
    ADD CONSTRAINT fk_sd_suggested FOREIGN KEY (suggested_report_id) REFERENCES public.reports(report_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: second_screenings fk_second_screenings_admin; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.second_screenings
    ADD CONSTRAINT fk_second_screenings_admin FOREIGN KEY (admin_id) REFERENCES public.users(user_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: second_screenings fk_second_screenings_screening; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.second_screenings
    ADD CONSTRAINT fk_second_screenings_screening FOREIGN KEY (screening_id) REFERENCES public.first_screenings(screening_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: user_sessions fk_user_sessions_user; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_sessions
    ADD CONSTRAINT fk_user_sessions_user FOREIGN KEY (user_id) REFERENCES public.users(user_id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: users fk_users_city; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT fk_users_city FOREIGN KEY (city_id) REFERENCES public.cities(city_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: verification_codes fk_verification_codes_user; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.verification_codes
    ADD CONSTRAINT fk_verification_codes_user FOREIGN KEY (user_id) REFERENCES public.users(user_id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- PostgreSQL database dump complete
--

\unrestrict KfCup5NEgK88gp2mAiBM3JiTJgqj683g28g2OUaSoWjkqIm0igYbDh4UaACFfAv

