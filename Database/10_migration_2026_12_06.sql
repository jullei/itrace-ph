-- iTracePH database - 10 Migration of Dec 6, 2026
-- Brings an existing iTracePH database (built from the scripts of Dec 5-6, 2026) in line with the team decisions of
-- Dec 6, 2026 and the updated Final Paper:
--   1. Slot 2 report form (approved by the Slot 2 owner): no title field, the title is generated from the description;
--      platform dropdown (Facebook, Facebook Marketplace, GCash, Telegram, SMS, Other + Please specify);
--      optional suspect link and amount lost; the e-wallet is shown as the scammer's account.
--   2. Limited Report View (5.11): reference number, category, description, incident date, place, handling city,
--      suspect details (name, account, link, contact number) and the evidence preview; no reporter data.
--   3. Evidence access (5.13): switches only for officers of the report's city; saved by the Admin or an officer of
--      that city; every save is written to the Access Log (audit_logs).
--
-- Existing data is kept. Back up first:  pg_dump -U postgres -d itraceph -Fc -f itraceph_before_dec6.dump
-- Then run once:                          psql -U postgres -d itraceph -v ON_ERROR_STOP=1 -f 10_migration_2026_12_06.sql
-- It runs in one transaction and refuses to run twice. A database built from today's 01-07 scripts already has
-- these changes and does not need it.

\set ON_ERROR_STOP on
BEGIN;

DO $guard$ BEGIN
    IF EXISTS (SELECT 1 FROM information_schema.columns
                WHERE table_schema = 'public' AND table_name = 'reports' AND column_name = 'amount_lost') THEN
        RAISE EXCEPTION 'The migration of Dec 6, 2026 has already been applied to this database';
    END IF;
END $guard$;

-- 1. New optional form fields (added at the end of the reports table).
ALTER TABLE reports
    ADD COLUMN platform_other_text VARCHAR(100),
    ADD COLUMN suspect_link        VARCHAR(300),
    ADD COLUMN amount_lost         NUMERIC(12,2);

-- 2. Content of submitted reports stays read-only, now including the new fields.
CREATE OR REPLACE FUNCTION fn_reports_before() RETURNS TRIGGER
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

-- 3. Generated title. Drafts get their title from the description now; submitted reports keep the title they were
--    submitted with, because a submitted report cannot be edited.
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

-- 4. One-time data conversion. The read-only rule and the status trigger are paused for these two statements only,
--    so submitted reports keep their content and every report keeps its Last saved date.
--    a) Platform values outside the new dropdown list become Other, keeping the old text in platform_other_text.
--    b) Drafts get their generated title.
ALTER TABLE reports DISABLE TRIGGER trg_reports_before;
ALTER TABLE reports DISABLE TRIGGER trg_reports_after;
UPDATE reports
   SET platform_other_text = btrim(incident_platform), incident_platform = 'Other'
 WHERE incident_platform IS NOT NULL
   AND incident_platform NOT IN ('Facebook', 'Facebook Marketplace', 'GCash', 'Telegram', 'SMS', 'Other');
UPDATE reports SET title = fn_report_title(description) WHERE status = 'draft';
ALTER TABLE reports ENABLE TRIGGER trg_reports_before;
ALTER TABLE reports ENABLE TRIGGER trg_reports_after;

-- 5. Allowed values for the new fields.
ALTER TABLE reports
    ADD CONSTRAINT ck_reports_platform CHECK (incident_platform IS NULL
        OR incident_platform IN ('Facebook', 'Facebook Marketplace', 'GCash', 'Telegram', 'SMS', 'Other')),
    ADD CONSTRAINT ck_reports_platform_other CHECK (platform_other_text IS NULL
        OR (incident_platform = 'Other' AND btrim(platform_other_text) <> '')),
    ADD CONSTRAINT ck_reports_suspect_link CHECK (suspect_link IS NULL OR btrim(suspect_link) <> ''),
    ADD CONSTRAINT ck_reports_amount_lost CHECK (amount_lost IS NULL OR amount_lost >= 0);



-- 6. Evidence switches only for officers of the report's city.
DO $check$ BEGIN
    IF EXISTS (SELECT 1 FROM evidence_access a JOIN users u ON u.user_id = a.officer_id JOIN reports r ON r.report_id = a.report_id
                WHERE u.city_id IS DISTINCT FROM r.city_id) THEN
        RAISE EXCEPTION 'An existing evidence switch belongs to an officer of another city; review it before migrating';
    END IF;
END $check$;
CREATE OR REPLACE FUNCTION fn_evidence_access() RETURNS TRIGGER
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

-- 7. Limited Report View.
DROP VIEW v_limited_report_view;
CREATE VIEW v_limited_report_view AS
SELECT r.report_id, r.reference_no, r.status, cat.name AS category, r.description,
       (r.incident_at AT TIME ZONE 'Asia/Manila')::date AS incident_date,
       COALESCE(r.platform_other_text, r.incident_platform) AS place,
       ci.name AS handled_by_city,
       r.suspect_name, r.ewallet_provider AS suspect_account, r.suspect_link, r.suspect_contact_number,
       (SELECT count(*) FROM evidence_files e WHERE e.report_id = r.report_id) AS evidence_count
  FROM reports r
  JOIN incident_categories cat ON cat.category_id = r.category_id
  JOIN cities ci ON ci.city_id = r.city_id
 WHERE r.status IN ('verified', 'resolved');
COMMENT ON VIEW v_limited_report_view IS 'Limited Report View (5.11) for officers of other cities, per the team decision of Dec 6: reference number, category, description, incident date, place, handling city, suspect details (name, account, link, contact number) and the evidence preview. Verified and Resolved reports only. Never the reporter''s name, email or mobile number.';

-- 8. Descriptions.
COMMENT ON COLUMN reports.title IS 'Report title shown on cards and searched. Not typed: generated from the first 50 characters of the description, cut at the last whole word, with … when shortened (trigger trg_reports_title, while the report is a draft). Read-only after submission.';
COMMENT ON COLUMN reports.incident_platform IS 'Platform where it happened, chosen on the form (optional): Facebook, Facebook Marketplace, GCash, Telegram, SMS or Other. Shown as Place/Where.';
COMMENT ON COLUMN reports.suspect_name IS 'Scammer''s name, typed on the form (optional). Shown in suspect details and used by the cross-city search.';
COMMENT ON COLUMN reports.ewallet_provider IS 'E-wallet used (optional), e.g. GCash. Shown as the scammer''s account in suspect details.';
COMMENT ON COLUMN reports.platform_other_text IS 'What the platform is when Other is chosen (the form''s Please specify box, optional).';
COMMENT ON COLUMN reports.suspect_link IS 'Link to the scammer''s profile or page (optional). Shown in suspect details.';
COMMENT ON COLUMN reports.amount_lost IS 'Amount lost in pesos (optional, not negative). Seen by the reporter and the officers of the report''s city; not in the Limited Report View.';
COMMENT ON COLUMN evidence_access.officer_id IS 'Officer of the report''s city the switch applies to. Officers of other cities see evidence only through the Limited Report View.';
COMMENT ON COLUMN evidence_access.updated_by IS 'Who saved the switch with Save Access: the Admin or an officer of the report''s city (team decision, Dec 6). Each save is also written to audit_logs (Access Log).';

COMMIT;
