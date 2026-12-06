-- iTracePH database - 03 Sequences, functions and triggers (business rules)
-- The backend should run, inside each transaction:  SET LOCAL app.user_id = '<uuid of the signed-in account>';
-- so automatic history rows know who acted. Triggers below also set it themselves when they know the actor.

SET client_min_messages = warning;

-- ---------------------------------------------------------------------
-- Number generators
-- ---------------------------------------------------------------------
CREATE SEQUENCE incident_no_seq START 1 MAXVALUE 99999;
CREATE SEQUENCE case_no_seq START 1 MAXVALUE 99999;

ALTER TABLE incident_records ALTER COLUMN incident_no
    SET DEFAULT 'INC-' || lpad(nextval('incident_no_seq')::text, 5, '0');
ALTER TABLE cases ALTER COLUMN case_no
    SET DEFAULT 'CASE-' || lpad(nextval('case_no_seq')::text, 3, '0');

-- ITP-YYYY-NNNN: the year of submission (Philippine time) and a 4-digit number that restarts each year.
CREATE FUNCTION fn_next_reference_no(p_at TIMESTAMPTZ) RETURNS VARCHAR
LANGUAGE plpgsql AS $$
DECLARE
    v_year SMALLINT := EXTRACT(YEAR FROM (p_at AT TIME ZONE 'Asia/Manila'))::SMALLINT;
    v_no   INTEGER;
BEGIN
    INSERT INTO reference_counters (year, last_number) VALUES (v_year, 1)
    ON CONFLICT (year) DO UPDATE SET last_number = reference_counters.last_number + 1
    RETURNING last_number INTO v_no;
    RETURN 'ITP-' || v_year || '-' || lpad(v_no::text, 4, '0');
END $$;

-- ---------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------
CREATE FUNCTION fn_current_actor() RETURNS UUID
LANGUAGE sql STABLE AS $$
    SELECT NULLIF(current_setting('app.user_id', TRUE), '')::uuid
$$;

CREATE FUNCTION fn_assert_role(p_user UUID, p_roles TEXT[], p_what TEXT) RETURNS VOID
LANGUAGE plpgsql AS $$
DECLARE v_role TEXT;
BEGIN
    SELECT role INTO v_role FROM users WHERE user_id = p_user;
    IF v_role IS NULL OR NOT (v_role = ANY (p_roles)) THEN
        RAISE EXCEPTION '% must have the % role', p_what, array_to_string(p_roles, ' or ')
            USING ERRCODE = 'check_violation';
    END IF;
END $$;

-- The officer must be assigned to the city that handles the report.
CREATE FUNCTION fn_assert_officer_city(p_officer UUID, p_report UUID, p_what TEXT) RETURNS VOID
LANGUAGE plpgsql AS $$
BEGIN
    PERFORM fn_assert_role(p_officer, ARRAY['authorized_officer'], p_what);
    IF NOT EXISTS (SELECT 1 FROM users u JOIN reports r ON r.city_id = u.city_id
                   WHERE u.user_id = p_officer AND r.report_id = p_report) THEN
        RAISE EXCEPTION '% must be assigned to the city that handles this report', p_what
            USING ERRCODE = 'check_violation';
    END IF;
END $$;

CREATE FUNCTION fn_block_change() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    RAISE EXCEPTION '% rows are a permanent record and cannot be changed or deleted', TG_TABLE_NAME
        USING ERRCODE = 'integrity_constraint_violation';
END $$;

CREATE FUNCTION fn_set_updated_at() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    NEW.updated_at := now();
    RETURN NEW;
END $$;

CREATE FUNCTION fn_notify(p_recipient UUID, p_type TEXT, p_title TEXT, p_body TEXT, p_report UUID) RETURNS VOID
LANGUAGE sql AS $$
    INSERT INTO notifications (recipient_id, type, title, body, report_id)
    VALUES (p_recipient, p_type, p_title, p_body, p_report);
$$;

-- ---------------------------------------------------------------------
-- Accounts
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_users_updated_at BEFORE UPDATE ON users
    FOR EACH ROW EXECUTE FUNCTION fn_set_updated_at();

CREATE FUNCTION fn_users_guard() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    IF NEW.role <> OLD.role THEN
        RAISE EXCEPTION 'An account role cannot be changed' USING ERRCODE = 'check_violation';
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER trg_users_guard BEFORE UPDATE ON users
    FOR EACH ROW EXECUTE FUNCTION fn_users_guard();

-- Keep every password hash so Change Password can refuse earlier passwords.
CREATE FUNCTION fn_users_password_history() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    IF NEW.password_hash IS NOT NULL AND (TG_OP = 'INSERT' OR NEW.password_hash IS DISTINCT FROM OLD.password_hash) THEN
        INSERT INTO password_history (user_id, password_hash) VALUES (NEW.user_id, NEW.password_hash);
    END IF;
    RETURN NULL;
END $$;
CREATE TRIGGER trg_users_password_history AFTER INSERT OR UPDATE OF password_hash ON users
    FOR EACH ROW EXECUTE FUNCTION fn_users_password_history();

CREATE FUNCTION fn_reporting_profile_guard() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    PERFORM fn_assert_role(NEW.user_id, ARRAY['reporting_user'], 'A reporting user profile');
    RETURN NEW;
END $$;
CREATE TRIGGER trg_reporting_profile_guard BEFORE INSERT OR UPDATE ON reporting_user_profiles
    FOR EACH ROW EXECUTE FUNCTION fn_reporting_profile_guard();

CREATE FUNCTION fn_personnel_profile_guard() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    PERFORM fn_assert_role(NEW.user_id, ARRAY['authorized_officer', 'admin'], 'A personnel profile');
    IF NEW.created_by IS NOT NULL THEN
        PERFORM fn_assert_role(NEW.created_by, ARRAY['admin'], 'The creator of an officer account');
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER trg_personnel_profile_guard BEFORE INSERT OR UPDATE ON personnel_profiles
    FOR EACH ROW EXECUTE FUNCTION fn_personnel_profile_guard();

CREATE FUNCTION fn_account_status_change() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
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
CREATE TRIGGER trg_account_status_before BEFORE INSERT ON account_status_changes
    FOR EACH ROW EXECUTE FUNCTION fn_account_status_change();
CREATE TRIGGER trg_account_status_after AFTER INSERT ON account_status_changes
    FOR EACH ROW EXECUTE FUNCTION fn_account_status_change();
CREATE TRIGGER trg_account_status_permanent BEFORE UPDATE OR DELETE ON account_status_changes
    FOR EACH ROW EXECUTE FUNCTION fn_block_change();

-- A new code replaces the previous valid code for the same email and purpose.
CREATE FUNCTION fn_verification_code_replace() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    UPDATE verification_codes
       SET invalidated_at = NEW.created_at
     WHERE subject_email = NEW.subject_email AND purpose = NEW.purpose
       AND consumed_at IS NULL AND invalidated_at IS NULL;
    RETURN NEW;
END $$;
CREATE TRIGGER trg_verification_code_replace BEFORE INSERT ON verification_codes
    FOR EACH ROW EXECUTE FUNCTION fn_verification_code_replace();

-- ---------------------------------------------------------------------
-- Reports: required fields, editing, status flow, history, notifications
-- ---------------------------------------------------------------------
CREATE FUNCTION fn_reports_before() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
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
CREATE TRIGGER trg_reports_before BEFORE INSERT OR UPDATE ON reports
    FOR EACH ROW EXECUTE FUNCTION fn_reports_before();

-- Report title (team decision, Dec 6): the form has no title field. The title is the first 50 characters of the
-- description, cut at the last whole word, with … when shortened. Kept up to date while the report is a draft.
CREATE FUNCTION fn_report_title(p_description TEXT) RETURNS VARCHAR
LANGUAGE plpgsql IMMUTABLE AS $$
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
END $$;

CREATE FUNCTION fn_reports_title() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    IF TG_OP = 'INSERT' OR OLD.status = 'draft' THEN
        NEW.title := fn_report_title(NEW.description);
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER trg_reports_title BEFORE INSERT OR UPDATE ON reports
    FOR EACH ROW EXECUTE FUNCTION fn_reports_title();

CREATE FUNCTION fn_reports_after() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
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
CREATE TRIGGER trg_reports_after AFTER INSERT OR UPDATE OF status ON reports
    FOR EACH ROW EXECUTE FUNCTION fn_reports_after();

CREATE FUNCTION fn_reports_delete_guard() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    IF OLD.status <> 'draft' THEN
        RAISE EXCEPTION 'Only drafts can be deleted. Submitted reports are withdrawn; officers resolve or reject.'
            USING ERRCODE = 'integrity_constraint_violation';
    END IF;
    RETURN OLD;
END $$;
CREATE TRIGGER trg_reports_delete_guard BEFORE DELETE ON reports
    FOR EACH ROW EXECUTE FUNCTION fn_reports_delete_guard();

-- ---------------------------------------------------------------------
-- Evidence
-- ---------------------------------------------------------------------
CREATE FUNCTION fn_evidence_guard() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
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
CREATE TRIGGER trg_evidence_guard BEFORE INSERT OR UPDATE OR DELETE ON evidence_files
    FOR EACH ROW EXECUTE FUNCTION fn_evidence_guard();

-- ---------------------------------------------------------------------
-- Request Additional Information and Add More Evidence
-- ---------------------------------------------------------------------
CREATE FUNCTION fn_info_request_before() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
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
CREATE TRIGGER trg_info_request_before BEFORE INSERT OR UPDATE ON information_requests
    FOR EACH ROW EXECUTE FUNCTION fn_info_request_before();
CREATE TRIGGER trg_info_request_no_delete BEFORE DELETE ON information_requests
    FOR EACH ROW EXECUTE FUNCTION fn_block_change();

CREATE FUNCTION fn_info_request_after() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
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
CREATE TRIGGER trg_info_request_after AFTER INSERT OR UPDATE ON information_requests
    FOR EACH ROW EXECUTE FUNCTION fn_info_request_after();

-- ---------------------------------------------------------------------
-- First screening (officer) and second screening (Admin)
-- ---------------------------------------------------------------------
CREATE FUNCTION fn_first_screening() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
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
CREATE TRIGGER trg_first_screening_before BEFORE INSERT ON first_screenings
    FOR EACH ROW EXECUTE FUNCTION fn_first_screening();
CREATE TRIGGER trg_first_screening_after AFTER INSERT ON first_screenings
    FOR EACH ROW EXECUTE FUNCTION fn_first_screening();
CREATE TRIGGER trg_first_screening_permanent BEFORE UPDATE OR DELETE ON first_screenings
    FOR EACH ROW EXECUTE FUNCTION fn_block_change();

CREATE FUNCTION fn_second_screening() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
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
CREATE TRIGGER trg_second_screening_before BEFORE INSERT ON second_screenings
    FOR EACH ROW EXECUTE FUNCTION fn_second_screening();
CREATE TRIGGER trg_second_screening_after AFTER INSERT ON second_screenings
    FOR EACH ROW EXECUTE FUNCTION fn_second_screening();
CREATE TRIGGER trg_second_screening_permanent BEFORE UPDATE OR DELETE ON second_screenings
    FOR EACH ROW EXECUTE FUNCTION fn_block_change();

-- ---------------------------------------------------------------------
-- Reject and Resolve
-- ---------------------------------------------------------------------
CREATE FUNCTION fn_rejection() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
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
CREATE TRIGGER trg_rejection_before BEFORE INSERT ON report_rejections
    FOR EACH ROW EXECUTE FUNCTION fn_rejection();
CREATE TRIGGER trg_rejection_after AFTER INSERT ON report_rejections
    FOR EACH ROW EXECUTE FUNCTION fn_rejection();
CREATE TRIGGER trg_rejection_permanent BEFORE UPDATE OR DELETE ON report_rejections
    FOR EACH ROW EXECUTE FUNCTION fn_block_change();

CREATE FUNCTION fn_resolution() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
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
CREATE TRIGGER trg_resolution_before BEFORE INSERT ON report_resolutions
    FOR EACH ROW EXECUTE FUNCTION fn_resolution();
CREATE TRIGGER trg_resolution_after AFTER INSERT ON report_resolutions
    FOR EACH ROW EXECUTE FUNCTION fn_resolution();
CREATE TRIGGER trg_resolution_permanent BEFORE UPDATE OR DELETE ON report_resolutions
    FOR EACH ROW EXECUTE FUNCTION fn_block_change();

-- ---------------------------------------------------------------------
-- Cases, links and dismissals
-- ---------------------------------------------------------------------
CREATE FUNCTION fn_case_guard() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    PERFORM fn_assert_role(NEW.created_by, ARRAY['authorized_officer'], 'The case creator');
    RETURN NEW;
END $$;
CREATE TRIGGER trg_case_guard BEFORE INSERT ON cases
    FOR EACH ROW EXECUTE FUNCTION fn_case_guard();

CREATE FUNCTION fn_case_report() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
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
CREATE TRIGGER trg_case_report_before BEFORE INSERT ON case_reports
    FOR EACH ROW EXECUTE FUNCTION fn_case_report();
CREATE TRIGGER trg_case_report_after AFTER INSERT ON case_reports
    FOR EACH ROW EXECUTE FUNCTION fn_case_report();
CREATE TRIGGER trg_case_report_permanent BEFORE UPDATE OR DELETE ON case_reports
    FOR EACH ROW EXECUTE FUNCTION fn_block_change();

CREATE FUNCTION fn_case_assignee_guard() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    PERFORM fn_assert_role(NEW.officer_id, ARRAY['authorized_officer'], 'A case assignee');
    RETURN NEW;
END $$;
CREATE TRIGGER trg_case_assignee_guard BEFORE INSERT OR UPDATE ON case_assignees
    FOR EACH ROW EXECUTE FUNCTION fn_case_assignee_guard();

CREATE FUNCTION fn_dismissal() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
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
CREATE TRIGGER trg_dismissal_before BEFORE INSERT ON suggestion_dismissals
    FOR EACH ROW EXECUTE FUNCTION fn_dismissal();
CREATE TRIGGER trg_dismissal_after AFTER INSERT OR DELETE ON suggestion_dismissals
    FOR EACH ROW EXECUTE FUNCTION fn_dismissal();
CREATE TRIGGER trg_dismissal_no_update BEFORE UPDATE ON suggestion_dismissals
    FOR EACH ROW EXECUTE FUNCTION fn_dismissal();

-- ---------------------------------------------------------------------
-- Evidence access switches and audit
-- ---------------------------------------------------------------------
CREATE FUNCTION fn_evidence_access() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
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
CREATE TRIGGER trg_evidence_access_before BEFORE INSERT OR UPDATE ON evidence_access
    FOR EACH ROW EXECUTE FUNCTION fn_evidence_access();
CREATE TRIGGER trg_evidence_access_after AFTER INSERT OR UPDATE ON evidence_access
    FOR EACH ROW EXECUTE FUNCTION fn_evidence_access();

CREATE TRIGGER trg_audit_logs_append_only BEFORE UPDATE OR DELETE ON audit_logs
    FOR EACH ROW EXECUTE FUNCTION fn_block_change();
CREATE TRIGGER trg_report_events_append_only BEFORE UPDATE OR DELETE ON report_events
    FOR EACH ROW EXECUTE FUNCTION fn_block_change();
CREATE TRIGGER trg_incident_records_permanent BEFORE UPDATE OR DELETE ON incident_records
    FOR EACH ROW EXECUTE FUNCTION fn_block_change();

CREATE TRIGGER trg_scam_alerts_updated_at BEFORE UPDATE ON scam_alerts
    FOR EACH ROW EXECUTE FUNCTION fn_set_updated_at();

-- Who may open a report's evidence (used by the app before showing a file; a FALSE answer is an Access Blocked case).
CREATE FUNCTION fn_can_open_evidence(p_user UUID, p_report UUID) RETURNS BOOLEAN
LANGUAGE sql STABLE AS $$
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
