-- iTracePH database - 02 Tables, keys and constraints
-- Run inside the itraceph database:  psql -U postgres -d itraceph -f 02_schema.sql
-- Times are stored as TIMESTAMPTZ (UTC) and shown in Philippine time by the app.

SET client_min_messages = warning;

-- =====================================================================
-- A. REFERENCE (LOOKUP) TABLES
-- =====================================================================

CREATE TABLE cities (
    city_id             SMALLINT GENERATED ALWAYS AS IDENTITY,
    name                VARCHAR(60)  NOT NULL,
    lgu_type            VARCHAR(12)  NOT NULL,
    police_station_name VARCHAR(120) NOT NULL,
    CONSTRAINT pk_cities PRIMARY KEY (city_id),
    CONSTRAINT uq_cities_name UNIQUE (name),
    CONSTRAINT ck_cities_lgu_type CHECK (lgu_type IN ('City', 'Municipality'))
);
COMMENT ON TABLE cities IS 'NCR / Metro Manila cities and the municipality of Pateros used in the demo. Each one has a designated police-station placeholder. Officers are assigned to one; reports are handled by one.';
COMMENT ON COLUMN cities.city_id IS 'Unique ID of the city or municipality.';
COMMENT ON COLUMN cities.name IS 'Display name, e.g. Quezon City, Manila, Pateros.';
COMMENT ON COLUMN cities.lgu_type IS 'City or Municipality (Pateros is the only municipality).';
COMMENT ON COLUMN cities.police_station_name IS 'Designated police-station placeholder for the demo, e.g. Makati City Police Station (demo placeholder).';

CREATE TABLE incident_categories (
    category_id            SMALLINT GENERATED ALWAYS AS IDENTITY,
    name                   VARCHAR(40) NOT NULL,
    requires_specification BOOLEAN     NOT NULL DEFAULT FALSE,
    sort_order             SMALLINT    NOT NULL,
    CONSTRAINT pk_incident_categories PRIMARY KEY (category_id),
    CONSTRAINT uq_incident_categories_name UNIQUE (name),
    CONSTRAINT uq_incident_categories_sort UNIQUE (sort_order)
);
COMMENT ON TABLE incident_categories IS 'The 11 agreed incident (crime) categories, shared by the report form, the Reporting Guide, the officer screens and scam alerts.';
COMMENT ON COLUMN incident_categories.category_id IS 'Unique ID of the category.';
COMMENT ON COLUMN incident_categories.name IS 'Category label, e.g. Online shopping scam, Other (Specify).';
COMMENT ON COLUMN incident_categories.requires_specification IS 'TRUE only for Other (Specify): the reporter must type what the incident is.';
COMMENT ON COLUMN incident_categories.sort_order IS 'Display order in lists and chips.';

CREATE TABLE rejection_reasons (
    reason_id   SMALLINT GENERATED ALWAYS AS IDENTITY,
    name        VARCHAR(60)  NOT NULL,
    description VARCHAR(200) NOT NULL,
    sort_order  SMALLINT     NOT NULL,
    CONSTRAINT pk_rejection_reasons PRIMARY KEY (reason_id),
    CONSTRAINT uq_rejection_reasons_name UNIQUE (name),
    CONSTRAINT uq_rejection_reasons_sort UNIQUE (sort_order)
);
COMMENT ON TABLE rejection_reasons IS 'The 6 agreed reasons an Authorized Officer can select when rejecting a report.';
COMMENT ON COLUMN rejection_reasons.reason_id IS 'Unique ID of the reason.';
COMMENT ON COLUMN rejection_reasons.name IS 'Reason label shown in the Reject Report sheet, e.g. Duplicate report.';
COMMENT ON COLUMN rejection_reasons.description IS 'What the reason means.';
COMMENT ON COLUMN rejection_reasons.sort_order IS 'Display order in the reason list.';

CREATE TABLE authorities (
    authority_id    SMALLINT GENERATED ALWAYS AS IDENTITY,
    name            VARCHAR(80)  NOT NULL,
    short_name      VARCHAR(20)  NOT NULL,
    description     VARCHAR(120) NOT NULL,
    contact_details VARCHAR(255),
    sort_order      SMALLINT     NOT NULL,
    CONSTRAINT pk_authorities PRIMARY KEY (authority_id),
    CONSTRAINT uq_authorities_name UNIQUE (name),
    CONSTRAINT uq_authorities_short_name UNIQUE (short_name),
    CONSTRAINT uq_authorities_sort UNIQUE (sort_order)
);
COMMENT ON TABLE authorities IS 'Reporting authorities listed in Reporting Guide Step 3 (official contact details only).';
COMMENT ON COLUMN authorities.authority_id IS 'Unique ID of the authority.';
COMMENT ON COLUMN authorities.name IS 'Full name, e.g. PNP Anti-Cybercrime Group.';
COMMENT ON COLUMN authorities.short_name IS 'Short label used in the guide summary, e.g. PNP-ACG, BSP.';
COMMENT ON COLUMN authorities.description IS 'One-line description, e.g. Online scams and cybercrime.';
COMMENT ON COLUMN authorities.contact_details IS 'Official contact details shown in the app (phone, email or website), taken from each agency''s official website.';
COMMENT ON COLUMN authorities.sort_order IS 'Default display order (recommended ones are listed first by the app).';

CREATE TABLE category_authorities (
    category_id  SMALLINT NOT NULL,
    authority_id SMALLINT NOT NULL,
    CONSTRAINT pk_category_authorities PRIMARY KEY (category_id, authority_id),
    CONSTRAINT fk_category_authorities_category FOREIGN KEY (category_id)
        REFERENCES incident_categories (category_id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_category_authorities_authority FOREIGN KEY (authority_id)
        REFERENCES authorities (authority_id) ON UPDATE CASCADE ON DELETE CASCADE
);
COMMENT ON TABLE category_authorities IS 'Junction: the two authorities marked Recommended for each incident category (Reporting Guide Step 3).';
COMMENT ON COLUMN category_authorities.category_id IS 'Incident category.';
COMMENT ON COLUMN category_authorities.authority_id IS 'Authority recommended for that category.';

CREATE TABLE safety_tips (
    tip_id     SMALLINT GENERATED ALWAYS AS IDENTITY,
    title      VARCHAR(100) NOT NULL,
    body       VARCHAR(300) NOT NULL,
    sort_order SMALLINT     NOT NULL,
    is_active  BOOLEAN      NOT NULL DEFAULT TRUE,
    CONSTRAINT pk_safety_tips PRIMARY KEY (tip_id),
    CONSTRAINT uq_safety_tips_sort UNIQUE (sort_order)
);
COMMENT ON TABLE safety_tips IS 'Safety Tips shown on the Explore page of the Public Dashboard.';
COMMENT ON COLUMN safety_tips.tip_id IS 'Unique ID of the tip.';
COMMENT ON COLUMN safety_tips.title IS 'Tip headline, e.g. Protect your info and OTPs.';
COMMENT ON COLUMN safety_tips.body IS 'Tip text.';
COMMENT ON COLUMN safety_tips.sort_order IS 'Display order.';
COMMENT ON COLUMN safety_tips.is_active IS 'FALSE hides the tip without deleting it.';

-- =====================================================================
-- B. ACCOUNTS
-- =====================================================================

CREATE TABLE users (
    user_id                     UUID         NOT NULL DEFAULT gen_random_uuid(),
    role                        VARCHAR(20)  NOT NULL,
    email                       VARCHAR(254) NOT NULL,
    contact_number              CHAR(11),
    city_id                     SMALLINT,
    password_hash               VARCHAR(255),
    account_status              VARCHAR(10)  NOT NULL DEFAULT 'active',
    email_verified_at           TIMESTAMPTZ,
    push_notifications_enabled  BOOLEAN      NOT NULL DEFAULT FALSE,
    email_notifications_enabled BOOLEAN      NOT NULL DEFAULT FALSE,
    failed_login_attempts       SMALLINT     NOT NULL DEFAULT 0,
    locked_until                TIMESTAMPTZ,
    created_at                  TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at                  TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_users PRIMARY KEY (user_id),
    CONSTRAINT uq_users_email UNIQUE (email),
    CONSTRAINT fk_users_city FOREIGN KEY (city_id)
        REFERENCES cities (city_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_users_role CHECK (role IN ('reporting_user', 'authorized_officer', 'admin')),
    CONSTRAINT ck_users_email_format CHECK (email = lower(email) AND email ~ '^[^@\s]+@[^@\s]+\.[^@\s]+$'),
    CONSTRAINT ck_users_contact_number CHECK (contact_number IS NULL OR contact_number ~ '^[0-9]{11}$'),
    CONSTRAINT ck_users_status CHECK (account_status IN ('active', 'suspended')),
    CONSTRAINT ck_users_failed_attempts CHECK (failed_login_attempts BETWEEN 0 AND 3),
    CONSTRAINT ck_users_city_and_mobile CHECK (role = 'admin' OR (city_id IS NOT NULL AND contact_number IS NOT NULL)),
    CONSTRAINT ck_users_password CHECK (role = 'authorized_officer' OR password_hash IS NOT NULL),
    CONSTRAINT ck_users_reporter_verified CHECK (role <> 'reporting_user' OR email_verified_at IS NOT NULL)
);
COMMENT ON TABLE users IS 'Every account: Reporting Users (self-registered after OTP verification), Authorized Officers (created by the Admin) and the Admin. One Log In page for all roles; the role decides the dashboard.';
COMMENT ON COLUMN users.user_id IS 'Unique ID of the account.';
COMMENT ON COLUMN users.role IS 'reporting_user, authorized_officer or admin. Set by the system, never chosen at log in.';
COMMENT ON COLUMN users.email IS 'Log-in email, stored in lower case. Personal email for Reporting Users, official email for officers. Cannot be changed in the app.';
COMMENT ON COLUMN users.contact_number IS 'Mobile number, exactly 11 digits (e.g. 09171234567). Used for SMS codes. Cannot be changed in the app.';
COMMENT ON COLUMN users.city_id IS 'Reporting User: city or municipality of residence. Authorized Officer: assigned city (decides which reports they handle). Empty for the Admin.';
COMMENT ON COLUMN users.password_hash IS 'Hash of the password (at least 8 characters, one number, one special character; checked by the app before hashing). Empty only for a new officer who has not set a password yet.';
COMMENT ON COLUMN users.account_status IS 'active or suspended. Suspended accounts are denied at log in. Changes are recorded in account_status_changes.';
COMMENT ON COLUMN users.email_verified_at IS 'When the email was verified (Verified badge). Reporting Users are created only after OTP verification.';
COMMENT ON COLUMN users.push_notifications_enabled IS 'Push notifications preference. Off by default.';
COMMENT ON COLUMN users.email_notifications_enabled IS 'Email notifications preference. Off by default.';
COMMENT ON COLUMN users.failed_login_attempts IS 'Consecutive failed log-in attempts (0 to 3). Resets after a successful log in.';
COMMENT ON COLUMN users.locked_until IS 'Set to 15 minutes after the 3rd failed attempt; log in is refused until then.';
COMMENT ON COLUMN users.created_at IS 'When the account was created (shown as Joined).';
COMMENT ON COLUMN users.updated_at IS 'When the account row last changed.';

CREATE TABLE reporting_user_profiles (
    user_id             UUID        NOT NULL,
    first_name          VARCHAR(50) NOT NULL,
    middle_name         VARCHAR(50),
    surname             VARCHAR(50) NOT NULL,
    birthdate           DATE        NOT NULL,
    sex                 VARCHAR(17) NOT NULL,
    privacy_accepted_at TIMESTAMPTZ NOT NULL,
    CONSTRAINT pk_reporting_user_profiles PRIMARY KEY (user_id),
    CONSTRAINT fk_reporting_user_profiles_user FOREIGN KEY (user_id)
        REFERENCES users (user_id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT ck_rup_first_name CHECK (first_name ~ '^[[:alpha:]][[:alpha:] .''-]*$'),
    CONSTRAINT ck_rup_middle_name CHECK (middle_name IS NULL OR middle_name ~ '^[[:alpha:]][[:alpha:] .''-]*$'),
    CONSTRAINT ck_rup_surname CHECK (surname ~ '^[[:alpha:]][[:alpha:] .''-]*$'),
    CONSTRAINT ck_rup_sex CHECK (sex IN ('Female', 'Male', 'Prefer not to say'))
);
COMMENT ON TABLE reporting_user_profiles IS 'Registration and Personal Information fields that only Reporting Users have (1:1 with users).';
COMMENT ON COLUMN reporting_user_profiles.user_id IS 'The Reporting User account.';
COMMENT ON COLUMN reporting_user_profiles.first_name IS 'First name (letters only; spaces, periods, hyphens and apostrophes allowed for compound names).';
COMMENT ON COLUMN reporting_user_profiles.middle_name IS 'Middle name (optional).';
COMMENT ON COLUMN reporting_user_profiles.surname IS 'Surname.';
COMMENT ON COLUMN reporting_user_profiles.birthdate IS 'Birthdate.';
COMMENT ON COLUMN reporting_user_profiles.sex IS 'Female, Male, or Prefer not to say.';
COMMENT ON COLUMN reporting_user_profiles.privacy_accepted_at IS 'When the user agreed to the Privacy Terms and acknowledged the Privacy Notice at registration.';

CREATE TABLE personnel_profiles (
    user_id    UUID         NOT NULL,
    full_name  VARCHAR(100) NOT NULL,
    created_by UUID,
    created_at TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_personnel_profiles PRIMARY KEY (user_id),
    CONSTRAINT fk_personnel_profiles_user FOREIGN KEY (user_id)
        REFERENCES users (user_id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_personnel_profiles_created_by FOREIGN KEY (created_by)
        REFERENCES users (user_id) ON UPDATE CASCADE ON DELETE RESTRICT
);
COMMENT ON TABLE personnel_profiles IS 'Name of an Authorized Officer or the Admin (1:1 with users). Officers are created by the Admin with full name, official email, mobile number and assigned city.';
COMMENT ON COLUMN personnel_profiles.user_id IS 'The officer or Admin account.';
COMMENT ON COLUMN personnel_profiles.full_name IS 'Full name as entered in Add Officer, e.g. Carla Navarro.';
COMMENT ON COLUMN personnel_profiles.created_by IS 'Admin who created the officer account. Empty for the initial Admin.';
COMMENT ON COLUMN personnel_profiles.created_at IS 'When the profile was created.';

CREATE TABLE account_status_changes (
    change_id  BIGINT GENERATED ALWAYS AS IDENTITY,
    user_id    UUID         NOT NULL,
    new_status VARCHAR(10)  NOT NULL,
    reason     VARCHAR(100),
    details    VARCHAR(500),
    changed_by UUID         NOT NULL,
    changed_at TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_account_status_changes PRIMARY KEY (change_id),
    CONSTRAINT fk_asc_user FOREIGN KEY (user_id)
        REFERENCES users (user_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_asc_changed_by FOREIGN KEY (changed_by)
        REFERENCES users (user_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_asc_status CHECK (new_status IN ('active', 'suspended')),
    CONSTRAINT ck_asc_reason CHECK (new_status <> 'suspended' OR (reason IS NOT NULL AND btrim(reason) <> ''))
);
COMMENT ON TABLE account_status_changes IS 'History of Suspend Account and Reactivate actions by the Admin. The Suspended tab shows the latest suspension reason and date.';
COMMENT ON COLUMN account_status_changes.change_id IS 'Unique ID of the change.';
COMMENT ON COLUMN account_status_changes.user_id IS 'Account that was suspended or reactivated (Reporting User or officer, never an Admin).';
COMMENT ON COLUMN account_status_changes.new_status IS 'suspended or active.';
COMMENT ON COLUMN account_status_changes.reason IS 'Required for a suspension, e.g. Confirmed dummy account.';
COMMENT ON COLUMN account_status_changes.details IS 'Optional details for the record.';
COMMENT ON COLUMN account_status_changes.changed_by IS 'Admin who made the change.';
COMMENT ON COLUMN account_status_changes.changed_at IS 'When the change was made.';

CREATE TABLE verification_codes (
    code_id             UUID         NOT NULL DEFAULT gen_random_uuid(),
    purpose             VARCHAR(20)  NOT NULL,
    user_id             UUID,
    subject_email       VARCHAR(254) NOT NULL,
    channel             VARCHAR(5)   NOT NULL,
    sent_to             VARCHAR(254) NOT NULL,
    code_hash           VARCHAR(255) NOT NULL,
    is_resend           BOOLEAN      NOT NULL DEFAULT FALSE,
    created_at          TIMESTAMPTZ  NOT NULL DEFAULT now(),
    expires_at          TIMESTAMPTZ  NOT NULL,
    resend_available_at TIMESTAMPTZ  NOT NULL,
    consumed_at         TIMESTAMPTZ,
    invalidated_at      TIMESTAMPTZ,
    CONSTRAINT pk_verification_codes PRIMARY KEY (code_id),
    CONSTRAINT fk_verification_codes_user FOREIGN KEY (user_id)
        REFERENCES users (user_id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT ck_vc_purpose CHECK (purpose IN ('registration', 'password_reset', 'officer_setup')),
    CONSTRAINT ck_vc_channel CHECK (channel IN ('email', 'sms')),
    CONSTRAINT ck_vc_user CHECK ((purpose = 'registration') = (user_id IS NULL)),
    CONSTRAINT ck_vc_email_only CHECK (purpose = 'registration' OR channel = 'email'),
    CONSTRAINT ck_vc_subject_email CHECK (subject_email = lower(subject_email)),
    -- Every registration and password-reset code lasts 5 minutes, and Resend unlocks 1 minute after each code.
    CONSTRAINT ck_vc_registration_validity CHECK (purpose <> 'registration' OR expires_at = created_at + INTERVAL '5 minutes'),
    CONSTRAINT ck_vc_reset_validity CHECK (purpose <> 'password_reset' OR expires_at = created_at + INTERVAL '5 minutes'),
    CONSTRAINT ck_vc_resend_window CHECK (
        CASE WHEN purpose IN ('registration', 'password_reset')
             THEN resend_available_at = created_at + INTERVAL '1 minute'
             ELSE resend_available_at > created_at END),
    CONSTRAINT ck_vc_used_once CHECK (consumed_at IS NULL OR invalidated_at IS NULL)
);
COMMENT ON TABLE verification_codes IS 'One-time codes: registration OTP (email by default or SMS), password reset and Change Password code (email), and the officer set-password link. Only the most recent code for an email and purpose is valid.';
COMMENT ON COLUMN verification_codes.code_id IS 'Unique ID of the code.';
COMMENT ON COLUMN verification_codes.purpose IS 'registration, password_reset (Forgot Password and Change Password) or officer_setup (email to set a password).';
COMMENT ON COLUMN verification_codes.user_id IS 'Account the code belongs to. Empty for registration, because the account is created only after the OTP is verified.';
COMMENT ON COLUMN verification_codes.subject_email IS 'Email of the account being registered or recovered (lower case). Used to keep only one valid code.';
COMMENT ON COLUMN verification_codes.channel IS 'email or sms. Only registration may use SMS (Use SMS instead).';
COMMENT ON COLUMN verification_codes.sent_to IS 'Email address or 11-digit mobile number the code was sent to (shown masked).';
COMMENT ON COLUMN verification_codes.code_hash IS 'Hash of the 6-digit code or set-password token. The code itself is never stored.';
COMMENT ON COLUMN verification_codes.is_resend IS 'TRUE when the code was sent with Resend (the screen then says a new code was sent and the earlier one no longer works). A resent code is valid for 5 minutes, like every code.';
COMMENT ON COLUMN verification_codes.created_at IS 'When the code was sent.';
COMMENT ON COLUMN verification_codes.expires_at IS 'When the code stops working: 5 minutes after it is sent for registration and password-reset codes.';
COMMENT ON COLUMN verification_codes.resend_available_at IS 'When Resend (and switching between email and SMS) becomes available: 1 minute after each registration or password-reset code is sent. Drives the countdown.';
COMMENT ON COLUMN verification_codes.consumed_at IS 'When the code was used successfully.';
COMMENT ON COLUMN verification_codes.invalidated_at IS 'When a newer code replaced this one.';

CREATE TABLE password_history (
    history_id    BIGINT GENERATED ALWAYS AS IDENTITY,
    user_id       UUID         NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    set_at        TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_password_history PRIMARY KEY (history_id),
    CONSTRAINT fk_password_history_user FOREIGN KEY (user_id)
        REFERENCES users (user_id) ON UPDATE CASCADE ON DELETE CASCADE
);
COMMENT ON TABLE password_history IS 'Earlier password hashes, so Change Password can refuse a password the user has used for iTracePH before.';
COMMENT ON COLUMN password_history.history_id IS 'Unique ID of the entry.';
COMMENT ON COLUMN password_history.user_id IS 'Account.';
COMMENT ON COLUMN password_history.password_hash IS 'Hash of a password the account used.';
COMMENT ON COLUMN password_history.set_at IS 'When that password was set.';

CREATE TABLE user_sessions (
    session_id UUID         NOT NULL DEFAULT gen_random_uuid(),
    user_id    UUID         NOT NULL,
    token_hash VARCHAR(255) NOT NULL,
    created_at TIMESTAMPTZ  NOT NULL DEFAULT now(),
    expires_at TIMESTAMPTZ  NOT NULL,
    ended_at   TIMESTAMPTZ,
    CONSTRAINT pk_user_sessions PRIMARY KEY (session_id),
    CONSTRAINT uq_user_sessions_token UNIQUE (token_hash),
    CONSTRAINT fk_user_sessions_user FOREIGN KEY (user_id)
        REFERENCES users (user_id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT ck_user_sessions_timeout CHECK (expires_at = created_at + INTERVAL '15 minutes'),
    CONSTRAINT ck_user_sessions_end CHECK (ended_at IS NULL OR ended_at >= created_at)
);
COMMENT ON TABLE user_sessions IS 'Signed-in sessions. A session expires 15 minutes after log in; Log out ends it so protected pages cannot be reopened.';
COMMENT ON COLUMN user_sessions.session_id IS 'Unique ID of the session.';
COMMENT ON COLUMN user_sessions.user_id IS 'Signed-in account.';
COMMENT ON COLUMN user_sessions.token_hash IS 'Hash of the session token held by the app.';
COMMENT ON COLUMN user_sessions.created_at IS 'Log-in time.';
COMMENT ON COLUMN user_sessions.expires_at IS 'Log-in time plus 15 minutes.';
COMMENT ON COLUMN user_sessions.ended_at IS 'When the user logged out. Empty while active or after it simply expired.';

-- =====================================================================
-- C. REPORTS AND REVIEW
-- =====================================================================

CREATE TABLE reference_counters (
    year        SMALLINT NOT NULL,
    last_number INTEGER  NOT NULL DEFAULT 0,
    CONSTRAINT pk_reference_counters PRIMARY KEY (year),
    CONSTRAINT ck_reference_counters_number CHECK (last_number BETWEEN 0 AND 9999)
);
COMMENT ON TABLE reference_counters IS 'Last report number used per year, for reference numbers in the format ITP-YYYY-NNNN.';
COMMENT ON COLUMN reference_counters.year IS 'Year of submission.';
COMMENT ON COLUMN reference_counters.last_number IS 'Last NNNN issued that year.';

CREATE TABLE reports (
    report_id              UUID          NOT NULL DEFAULT gen_random_uuid(),
    reference_no           VARCHAR(13),
    reporter_id            UUID          NOT NULL,
    status                 VARCHAR(25)   NOT NULL DEFAULT 'draft',
    category_id            SMALLINT,
    category_other_text    VARCHAR(100),
    title                  VARCHAR(100),
    incident_at            TIMESTAMPTZ,
    description            VARCHAR(1000),
    city_id                SMALLINT,
    incident_platform      VARCHAR(100),
    suspect_name           VARCHAR(100),
    suspect_contact_number VARCHAR(15),
    ewallet_provider       VARCHAR(50),
    evidence_note          VARCHAR(500),
    priority               VARCHAR(6),
    created_at             TIMESTAMPTZ   NOT NULL DEFAULT now(),
    updated_at             TIMESTAMPTZ   NOT NULL DEFAULT now(),
    submitted_at           TIMESTAMPTZ,
    withdrawn_at           TIMESTAMPTZ,
    -- Added Dec 6, 2026 (Slot 2 form approved by the team): text for platform Other, suspect link, amount lost.
    platform_other_text    VARCHAR(100),
    suspect_link           VARCHAR(300),
    amount_lost            NUMERIC(12,2),
    CONSTRAINT pk_reports PRIMARY KEY (report_id),
    CONSTRAINT uq_reports_reference_no UNIQUE (reference_no),
    CONSTRAINT fk_reports_reporter FOREIGN KEY (reporter_id)
        REFERENCES users (user_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_reports_category FOREIGN KEY (category_id)
        REFERENCES incident_categories (category_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_reports_city FOREIGN KEY (city_id)
        REFERENCES cities (city_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_reports_status CHECK (status IN ('draft', 'submitted', 'under_review', 'needs_more_information',
                                                   'verified', 'resolved', 'rejected', 'withdrawn')),
    CONSTRAINT ck_reports_reference_format CHECK (reference_no IS NULL OR reference_no ~ '^ITP-[0-9]{4}-[0-9]{4}$'),
    CONSTRAINT ck_reports_reference_when_filed CHECK ((status = 'draft') = (reference_no IS NULL)),
    CONSTRAINT ck_reports_required_on_submit CHECK (
        status = 'draft'
        OR (submitted_at IS NOT NULL AND category_id IS NOT NULL AND incident_at IS NOT NULL
            AND city_id IS NOT NULL AND description IS NOT NULL
            AND COALESCE(btrim(title), '') <> '')),
    CONSTRAINT ck_reports_description_length CHECK (
        status = 'draft' OR char_length(btrim(description)) BETWEEN 20 AND 1000),
    CONSTRAINT ck_reports_suspect_contact CHECK (suspect_contact_number IS NULL OR suspect_contact_number ~ '^[0-9]{7,15}$'),
    CONSTRAINT ck_reports_priority CHECK (priority IS NULL OR priority IN ('Normal', 'High', 'Urgent')),
    CONSTRAINT ck_reports_withdrawn CHECK ((status = 'withdrawn') = (withdrawn_at IS NOT NULL)),
    CONSTRAINT ck_reports_platform CHECK (incident_platform IS NULL
        OR incident_platform IN ('Facebook', 'Facebook Marketplace', 'GCash', 'Telegram', 'SMS', 'Other')),
    CONSTRAINT ck_reports_platform_other CHECK (platform_other_text IS NULL
        OR (incident_platform = 'Other' AND btrim(platform_other_text) <> '')),
    CONSTRAINT ck_reports_suspect_link CHECK (suspect_link IS NULL OR btrim(suspect_link) <> ''),
    CONSTRAINT ck_reports_amount_lost CHECK (amount_lost IS NULL OR amount_lost >= 0)
);
COMMENT ON TABLE reports IS 'One incident report by one Reporting User, from draft to its final status. Officers never hard-delete reports; only drafts can be deleted.';
COMMENT ON COLUMN reports.report_id IS 'Unique ID of the report.';
COMMENT ON COLUMN reports.reference_no IS 'Report reference number, format ITP-YYYY-NNNN (e.g. ITP-2026-0124). Assigned on submit; empty for drafts.';
COMMENT ON COLUMN reports.reporter_id IS 'Reporting User who owns the report.';
COMMENT ON COLUMN reports.status IS 'draft, submitted, under_review, needs_more_information, verified, resolved, rejected or withdrawn. Drafts have no status for the user and are not counted.';
COMMENT ON COLUMN reports.category_id IS 'Incident type selected on the form (required on submit).';
COMMENT ON COLUMN reports.category_other_text IS 'What the incident is, required when the category is Other (Specify).';
COMMENT ON COLUMN reports.title IS 'Report title shown on cards and searched. Not typed: generated from the first 50 characters of the description, cut at the last whole word, with … when shortened (trigger trg_reports_title, while the report is a draft). Read-only after submission.';
COMMENT ON COLUMN reports.incident_at IS 'Date and time the incident happened (required on submit).';
COMMENT ON COLUMN reports.description IS 'What happened, 20 to 1,000 characters on submit. Must not contain passwords or OTPs.';
COMMENT ON COLUMN reports.city_id IS 'City within NCR selected on the form; the report is handled by this city''s officers.';
COMMENT ON COLUMN reports.incident_platform IS 'Platform where it happened, chosen on the form (optional): Facebook, Facebook Marketplace, GCash, Telegram, SMS or Other. Shown as Place/Where.';
COMMENT ON COLUMN reports.suspect_name IS 'Scammer''s name, typed on the form (optional). Shown in suspect details and used by the cross-city search.';
COMMENT ON COLUMN reports.suspect_contact_number IS 'Scammer contact number (optional), digits only. Basis for connection detection (same contact number).';
COMMENT ON COLUMN reports.ewallet_provider IS 'E-wallet used (optional), e.g. GCash. Shown as the scammer''s account in suspect details.';
COMMENT ON COLUMN reports.evidence_note IS 'Optional note added on the evidence step.';
COMMENT ON COLUMN reports.priority IS 'Optional priority set by personnel (Normal, High, Urgent). NEEDS CONFIRMATION: values and who sets it.';
COMMENT ON COLUMN reports.created_at IS 'When the draft was first saved.';
COMMENT ON COLUMN reports.updated_at IS 'Last saved (shown on drafts as Last saved on).';
COMMENT ON COLUMN reports.submitted_at IS 'Date submitted. Empty for drafts.';
COMMENT ON COLUMN reports.withdrawn_at IS 'When the reporter withdrew or deleted it (allowed only while Submitted). The row is kept but removed from the user''s reports.';
COMMENT ON COLUMN reports.platform_other_text IS 'What the platform is when Other is chosen (the form''s Please specify box, optional).';
COMMENT ON COLUMN reports.suspect_link IS 'Link to the scammer''s profile or page (optional). Shown in suspect details.';
COMMENT ON COLUMN reports.amount_lost IS 'Amount lost in pesos (optional, not negative). Seen by the reporter and the officers of the report''s city; not in the Limited Report View.';

CREATE TABLE information_requests (
    request_id       UUID          NOT NULL DEFAULT gen_random_uuid(),
    report_id        UUID          NOT NULL,
    requested_by     UUID          NOT NULL,
    reason           VARCHAR(100)  NOT NULL,
    info_needed      VARCHAR(500)  NOT NULL,
    guidance_message VARCHAR(500),
    requested_at     TIMESTAMPTZ   NOT NULL DEFAULT now(),
    due_at           TIMESTAMPTZ   NOT NULL,
    responded_at     TIMESTAMPTZ,
    response_text    VARCHAR(1000),
    CONSTRAINT pk_information_requests PRIMARY KEY (request_id),
    CONSTRAINT fk_ir_report FOREIGN KEY (report_id)
        REFERENCES reports (report_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_ir_requested_by FOREIGN KEY (requested_by)
        REFERENCES users (user_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_ir_text CHECK (btrim(reason) <> '' AND btrim(info_needed) <> ''),
    CONSTRAINT ck_ir_deadline CHECK (due_at = requested_at + INTERVAL '3 days'),
    CONSTRAINT ck_ir_response_in_time CHECK (responded_at IS NULL OR responded_at <= due_at),
    CONSTRAINT ck_ir_response_only_when_responded CHECK (response_text IS NULL OR responded_at IS NOT NULL)
);
COMMENT ON TABLE information_requests IS 'Request Additional Information by an officer and the reporter''s answer through Add More Evidence. Each request is a separate timeline entry.';
COMMENT ON COLUMN information_requests.request_id IS 'Unique ID of the request.';
COMMENT ON COLUMN information_requests.report_id IS 'Report the request is about.';
COMMENT ON COLUMN information_requests.requested_by IS 'Authorized Officer who sent the request (notified when the reporter answers).';
COMMENT ON COLUMN information_requests.reason IS 'Selected reason, e.g. Missing payment proof.';
COMMENT ON COLUMN information_requests.info_needed IS 'The specific information needed.';
COMMENT ON COLUMN information_requests.guidance_message IS 'Optional guidance for the reporter.';
COMMENT ON COLUMN information_requests.requested_at IS 'When the request was sent.';
COMMENT ON COLUMN information_requests.due_at IS 'Response deadline: 3 days after the request.';
COMMENT ON COLUMN information_requests.responded_at IS 'When the reporter submitted Add More Evidence (must be before the deadline).';
COMMENT ON COLUMN information_requests.response_text IS 'Optional written response to the officer (same 1,000-character limit as the description).';

CREATE TABLE evidence_files (
    evidence_id     UUID          NOT NULL DEFAULT gen_random_uuid(),
    report_id       UUID          NOT NULL,
    request_id      UUID,
    file_name       VARCHAR(255)  NOT NULL,
    file_type       VARCHAR(4)    NOT NULL,
    file_size_bytes INTEGER       NOT NULL,
    storage_key     VARCHAR(500)  NOT NULL,
    uploaded_by     UUID          NOT NULL,
    uploaded_at     TIMESTAMPTZ   NOT NULL DEFAULT now(),
    CONSTRAINT pk_evidence_files PRIMARY KEY (evidence_id),
    CONSTRAINT uq_evidence_files_storage_key UNIQUE (storage_key),
    CONSTRAINT fk_evidence_files_report FOREIGN KEY (report_id)
        REFERENCES reports (report_id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_evidence_files_request FOREIGN KEY (request_id)
        REFERENCES information_requests (request_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_evidence_files_uploaded_by FOREIGN KEY (uploaded_by)
        REFERENCES users (user_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_evidence_files_type CHECK (file_type IN ('PNG', 'JPG', 'PDF')),
    CONSTRAINT ck_evidence_files_size CHECK (file_size_bytes BETWEEN 1 AND 10485760)
);
COMMENT ON TABLE evidence_files IS 'Evidence attached to a report on the form or later through Add More Evidence. Files cannot be changed or removed after the report is submitted.';
COMMENT ON COLUMN evidence_files.evidence_id IS 'Unique ID of the file.';
COMMENT ON COLUMN evidence_files.report_id IS 'Report the file belongs to.';
COMMENT ON COLUMN evidence_files.request_id IS 'Set when the file answered a Request Additional Information (shown as Added after request).';
COMMENT ON COLUMN evidence_files.file_name IS 'Original file name, e.g. gcash-receipt.jpg.';
COMMENT ON COLUMN evidence_files.file_type IS 'PNG, JPG (JPG/JPEG) or PDF.';
COMMENT ON COLUMN evidence_files.file_size_bytes IS 'Size in bytes, at most 10 MB (10,485,760 bytes).';
COMMENT ON COLUMN evidence_files.storage_key IS 'Location of the file in file storage. The file itself is not stored in the database.';
COMMENT ON COLUMN evidence_files.uploaded_by IS 'Reporting User who uploaded it.';
COMMENT ON COLUMN evidence_files.uploaded_at IS 'Upload date shown in the evidence list.';

CREATE TABLE first_screenings (
    screening_id             UUID         NOT NULL DEFAULT gen_random_uuid(),
    report_id                UUID         NOT NULL,
    officer_id               UUID         NOT NULL,
    chk_information_reviewed BOOLEAN      NOT NULL,
    chk_evidence_examined    BOOLEAN      NOT NULL,
    chk_details_complete     BOOLEAN      NOT NULL,
    chk_incident_legitimate  BOOLEAN      NOT NULL,
    chk_report_relevant      BOOLEAN      NOT NULL,
    screened_at              TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_first_screenings PRIMARY KEY (screening_id),
    CONSTRAINT fk_first_screenings_report FOREIGN KEY (report_id)
        REFERENCES reports (report_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_first_screenings_officer FOREIGN KEY (officer_id)
        REFERENCES users (user_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_first_screenings_all_checks CHECK (chk_information_reviewed AND chk_evidence_examined
        AND chk_details_complete AND chk_incident_legitimate AND chk_report_relevant)
);
COMMENT ON TABLE first_screenings IS 'Officer''s first screening (Verify Report with all 5 checks). The report stays Under Review and goes to the Admin''s Second Screening.';
COMMENT ON COLUMN first_screenings.screening_id IS 'Unique ID of the screening.';
COMMENT ON COLUMN first_screenings.report_id IS 'Report that was screened.';
COMMENT ON COLUMN first_screenings.officer_id IS 'Authorized Officer who confirmed the checks.';
COMMENT ON COLUMN first_screenings.chk_information_reviewed IS 'Check 1: submitted information reviewed.';
COMMENT ON COLUMN first_screenings.chk_evidence_examined IS 'Check 2: evidence examined.';
COMMENT ON COLUMN first_screenings.chk_details_complete IS 'Check 3: details are complete.';
COMMENT ON COLUMN first_screenings.chk_incident_legitimate IS 'Check 4: incident is legitimate.';
COMMENT ON COLUMN first_screenings.chk_report_relevant IS 'Check 5: report is relevant and valid.';
COMMENT ON COLUMN first_screenings.screened_at IS 'When the officer confirmed verification.';

CREATE TABLE second_screenings (
    second_screening_id UUID         NOT NULL DEFAULT gen_random_uuid(),
    screening_id        UUID         NOT NULL,
    admin_id            UUID         NOT NULL,
    decision            VARCHAR(8)   NOT NULL,
    return_reason       VARCHAR(100),
    return_note         VARCHAR(500),
    decided_at          TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_second_screenings PRIMARY KEY (second_screening_id),
    CONSTRAINT uq_second_screenings_screening UNIQUE (screening_id),
    CONSTRAINT fk_second_screenings_screening FOREIGN KEY (screening_id)
        REFERENCES first_screenings (screening_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_second_screenings_admin FOREIGN KEY (admin_id)
        REFERENCES users (user_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_second_screenings_decision CHECK (decision IN ('approved', 'returned')),
    CONSTRAINT ck_second_screenings_return CHECK (
        (decision = 'approved' AND return_reason IS NULL AND return_note IS NULL)
        OR (decision = 'returned' AND COALESCE(btrim(return_reason), '') <> '' AND COALESCE(btrim(return_note), '') <> ''))
);
COMMENT ON TABLE second_screenings IS 'Admin''s second screening (QA / HR layer) of a first screening: Approve as Verified, or Return to Officer with a reason and a note.';
COMMENT ON COLUMN second_screenings.second_screening_id IS 'Unique ID of the decision.';
COMMENT ON COLUMN second_screenings.screening_id IS 'First screening being decided (one decision each).';
COMMENT ON COLUMN second_screenings.admin_id IS 'Admin who decided.';
COMMENT ON COLUMN second_screenings.decision IS 'approved (report becomes Verified) or returned (report stays Under Review).';
COMMENT ON COLUMN second_screenings.return_reason IS 'Required when returned, e.g. Evidence doesn''t support the claim.';
COMMENT ON COLUMN second_screenings.return_note IS 'Required note to the officer when returned.';
COMMENT ON COLUMN second_screenings.decided_at IS 'When the Admin decided.';

CREATE TABLE report_rejections (
    report_id   UUID          NOT NULL,
    reason_id   SMALLINT      NOT NULL,
    explanation VARCHAR(1000) NOT NULL,
    rejected_by UUID          NOT NULL,
    rejected_at TIMESTAMPTZ   NOT NULL DEFAULT now(),
    CONSTRAINT pk_report_rejections PRIMARY KEY (report_id),
    CONSTRAINT fk_report_rejections_report FOREIGN KEY (report_id)
        REFERENCES reports (report_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_report_rejections_reason FOREIGN KEY (reason_id)
        REFERENCES rejection_reasons (reason_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_report_rejections_rejected_by FOREIGN KEY (rejected_by)
        REFERENCES users (user_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_report_rejections_explanation CHECK (btrim(explanation) <> '')
);
COMMENT ON TABLE report_rejections IS 'Reject Report decision (final). The report stays in the database with status Rejected.';
COMMENT ON COLUMN report_rejections.report_id IS 'Rejected report (one rejection per report).';
COMMENT ON COLUMN report_rejections.reason_id IS 'Selected rejection reason.';
COMMENT ON COLUMN report_rejections.explanation IS 'Officer''s explanation, always required (and must explain Other).';
COMMENT ON COLUMN report_rejections.rejected_by IS 'Authorized Officer who rejected it.';
COMMENT ON COLUMN report_rejections.rejected_at IS 'When it was rejected.';

CREATE TABLE report_resolutions (
    report_id       UUID          NOT NULL,
    outcome_message VARCHAR(1000),
    resolved_by     UUID          NOT NULL,
    resolved_at     TIMESTAMPTZ   NOT NULL DEFAULT now(),
    CONSTRAINT pk_report_resolutions PRIMARY KEY (report_id),
    CONSTRAINT fk_report_resolutions_report FOREIGN KEY (report_id)
        REFERENCES reports (report_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_report_resolutions_resolved_by FOREIGN KEY (resolved_by)
        REFERENCES users (user_id) ON UPDATE CASCADE ON DELETE RESTRICT
);
COMMENT ON TABLE report_resolutions IS 'Resolve Report on a Verified report (final). Feeds the reporter''s Outcome screen.';
COMMENT ON COLUMN report_resolutions.report_id IS 'Resolved report (one resolution per report).';
COMMENT ON COLUMN report_resolutions.outcome_message IS 'Optional outcome message by the officer. When empty the app shows: Your report was reviewed and handled by iTracePH.';
COMMENT ON COLUMN report_resolutions.resolved_by IS 'Authorized Officer who resolved it.';
COMMENT ON COLUMN report_resolutions.resolved_at IS 'Date resolved.';

CREATE TABLE incident_records (
    record_id   UUID        NOT NULL DEFAULT gen_random_uuid(),
    incident_no VARCHAR(9)  NOT NULL,
    report_id   UUID        NOT NULL,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_incident_records PRIMARY KEY (record_id),
    CONSTRAINT uq_incident_records_no UNIQUE (incident_no),
    CONSTRAINT uq_incident_records_report UNIQUE (report_id),
    CONSTRAINT fk_incident_records_report FOREIGN KEY (report_id)
        REFERENCES reports (report_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_incident_records_no CHECK (incident_no ~ '^INC-[0-9]{5}$')
);
COMMENT ON TABLE incident_records IS 'Incident record created automatically when a report becomes Verified (Incident Records page).';
COMMENT ON COLUMN incident_records.record_id IS 'Unique ID of the record.';
COMMENT ON COLUMN incident_records.incident_no IS 'Incident record number, format INC-NNNNN (e.g. INC-00122).';
COMMENT ON COLUMN incident_records.report_id IS 'Verified report (one record per report).';
COMMENT ON COLUMN incident_records.created_at IS 'When the record was created (date verified).';

CREATE TABLE report_events (
    event_id            BIGINT GENERATED ALWAYS AS IDENTITY,
    report_id           UUID         NOT NULL,
    event_type          VARCHAR(30)  NOT NULL,
    status_after        VARCHAR(25),
    actor_id            UUID,
    message             VARCHAR(300),
    visible_to_reporter BOOLEAN      NOT NULL,
    created_at          TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_report_events PRIMARY KEY (event_id),
    CONSTRAINT fk_report_events_report FOREIGN KEY (report_id)
        REFERENCES reports (report_id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_report_events_actor FOREIGN KEY (actor_id)
        REFERENCES users (user_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_report_events_type CHECK (event_type IN ('submitted', 'review_started', 'info_requested', 'info_provided',
        'first_screening_passed', 'returned_to_officer', 'verified', 'rejected', 'resolved', 'withdrawn')),
    CONSTRAINT ck_report_events_status CHECK (status_after IS NULL OR status_after IN ('submitted', 'under_review',
        'needs_more_information', 'verified', 'resolved', 'rejected', 'withdrawn'))
);
COMMENT ON TABLE report_events IS 'Append-only history of a report: the reporter''s Status Timeline (visible entries only) and the officers'' Incident History. Entries are added, never replaced.';
COMMENT ON COLUMN report_events.event_id IS 'Unique ID of the entry.';
COMMENT ON COLUMN report_events.report_id IS 'Report the entry belongs to.';
COMMENT ON COLUMN report_events.event_type IS 'submitted, review_started, info_requested, info_provided, first_screening_passed, returned_to_officer, verified, rejected, resolved or withdrawn.';
COMMENT ON COLUMN report_events.status_after IS 'Report status after the event (empty when the status did not change).';
COMMENT ON COLUMN report_events.actor_id IS 'Who did it. Never shown to the reporter, who only sees an Authorized Officer.';
COMMENT ON COLUMN report_events.message IS 'Short message, e.g. Receipt needed, You added 2 files.';
COMMENT ON COLUMN report_events.visible_to_reporter IS 'FALSE for steps the reporter must not see (first screening and Admin return).';
COMMENT ON COLUMN report_events.created_at IS 'Date and time of the event (Philippine time in the app).';

-- =====================================================================
-- D. CONNECTION DETECTION AND CASES
-- =====================================================================

CREATE TABLE cases (
    case_id    UUID         NOT NULL DEFAULT gen_random_uuid(),
    case_no    VARCHAR(10)  NOT NULL,
    title      VARCHAR(150),
    created_by UUID         NOT NULL,
    created_at TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_cases PRIMARY KEY (case_id),
    CONSTRAINT uq_cases_no UNIQUE (case_no),
    CONSTRAINT fk_cases_created_by FOREIGN KEY (created_by)
        REFERENCES users (user_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_cases_no CHECK (case_no ~ '^CASE-[0-9]{3,5}$')
);
COMMENT ON TABLE cases IS 'A group of reports that personnel confirmed to be related (created by the first Confirm Link). It never merges or changes the reports.';
COMMENT ON COLUMN cases.case_id IS 'Unique ID of the case.';
COMMENT ON COLUMN cases.case_no IS 'Case number, format CASE-NNN (e.g. CASE-021).';
COMMENT ON COLUMN cases.title IS 'Case title, e.g. Fake loan app campaign. NEEDS CONFIRMATION: no screen says who enters it.';
COMMENT ON COLUMN cases.created_by IS 'Officer whose confirmed link created the case.';
COMMENT ON COLUMN cases.created_at IS 'When the case was created.';

CREATE TABLE case_reports (
    case_id     UUID        NOT NULL,
    report_id   UUID        NOT NULL,
    is_original BOOLEAN     NOT NULL DEFAULT FALSE,
    added_by    UUID        NOT NULL,
    added_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_case_reports PRIMARY KEY (case_id, report_id),
    CONSTRAINT uq_case_reports_report UNIQUE (report_id),
    CONSTRAINT fk_case_reports_case FOREIGN KEY (case_id)
        REFERENCES cases (case_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_case_reports_report FOREIGN KEY (report_id)
        REFERENCES reports (report_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_case_reports_added_by FOREIGN KEY (added_by)
        REFERENCES users (user_id) ON UPDATE CASCADE ON DELETE RESTRICT
);
COMMENT ON TABLE case_reports IS 'Junction: reports grouped in a case. A report belongs to at most one case, and a confirmed link cannot be removed.';
COMMENT ON COLUMN case_reports.case_id IS 'Case.';
COMMENT ON COLUMN case_reports.report_id IS 'Report in the case (unique: one case per report).';
COMMENT ON COLUMN case_reports.is_original IS 'TRUE for the first report of the case (Original indicator). One per case.';
COMMENT ON COLUMN case_reports.added_by IS 'Officer who confirmed the link.';
COMMENT ON COLUMN case_reports.added_at IS 'When the report was linked (case activity).';

CREATE TABLE case_assignees (
    case_id     UUID        NOT NULL,
    officer_id  UUID        NOT NULL,
    assigned_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_case_assignees PRIMARY KEY (case_id, officer_id),
    CONSTRAINT fk_case_assignees_case FOREIGN KEY (case_id)
        REFERENCES cases (case_id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_case_assignees_officer FOREIGN KEY (officer_id)
        REFERENCES users (user_id) ON UPDATE CASCADE ON DELETE RESTRICT
);
COMMENT ON TABLE case_assignees IS 'Junction: personnel assigned to a case (notified when a report is linked; shown as Assigned case on Personnel Access).';
COMMENT ON COLUMN case_assignees.case_id IS 'Case.';
COMMENT ON COLUMN case_assignees.officer_id IS 'Assigned Authorized Officer.';
COMMENT ON COLUMN case_assignees.assigned_at IS 'When the officer was assigned.';

CREATE TABLE suggestion_dismissals (
    dismissal_id        UUID         NOT NULL DEFAULT gen_random_uuid(),
    source_report_id    UUID         NOT NULL,
    suggested_report_id UUID         NOT NULL,
    reason              VARCHAR(500) NOT NULL,
    dismissed_by        UUID         NOT NULL,
    dismissed_at        TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_suggestion_dismissals PRIMARY KEY (dismissal_id),
    CONSTRAINT uq_suggestion_dismissals_pair UNIQUE (source_report_id, suggested_report_id),
    CONSTRAINT fk_sd_source FOREIGN KEY (source_report_id)
        REFERENCES reports (report_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_sd_suggested FOREIGN KEY (suggested_report_id)
        REFERENCES reports (report_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_sd_dismissed_by FOREIGN KEY (dismissed_by)
        REFERENCES users (user_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_sd_different CHECK (source_report_id <> suggested_report_id),
    CONSTRAINT ck_sd_reason CHECK (btrim(reason) <> '')
);
COMMENT ON TABLE suggestion_dismissals IS 'Dismissed Related Incident suggestions with the required reason. Suggestions themselves are computed (same contact number), not stored. Undo deletes the row; the audit log keeps the history.';
COMMENT ON COLUMN suggestion_dismissals.dismissal_id IS 'Unique ID of the dismissal.';
COMMENT ON COLUMN suggestion_dismissals.source_report_id IS 'Report being examined.';
COMMENT ON COLUMN suggestion_dismissals.suggested_report_id IS 'Suggested report that was dismissed.';
COMMENT ON COLUMN suggestion_dismissals.reason IS 'Required reason; spaces alone are not accepted.';
COMMENT ON COLUMN suggestion_dismissals.dismissed_by IS 'Officer who dismissed it.';
COMMENT ON COLUMN suggestion_dismissals.dismissed_at IS 'When it was dismissed.';

-- =====================================================================
-- E. ACCESS CONTROL, AUDIT, NOTIFICATIONS, PUBLIC CONTENT
-- =====================================================================

CREATE TABLE evidence_access (
    report_id  UUID        NOT NULL,
    officer_id UUID        NOT NULL,
    can_open   BOOLEAN     NOT NULL,
    updated_by UUID        NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_evidence_access PRIMARY KEY (report_id, officer_id),
    CONSTRAINT fk_evidence_access_report FOREIGN KEY (report_id)
        REFERENCES reports (report_id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_evidence_access_officer FOREIGN KEY (officer_id)
        REFERENCES users (user_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_evidence_access_updated_by FOREIGN KEY (updated_by)
        REFERENCES users (user_id) ON UPDATE CASCADE ON DELETE RESTRICT
);
COMMENT ON TABLE evidence_access IS 'Changeable switches in Who can open this evidence (Manage Evidence & Access), one per officer and report. Fixed switches are not stored: the owner always sees their own report, the Admin all reports. No row means the officer of the report''s city can open it.';
COMMENT ON COLUMN evidence_access.report_id IS 'Report whose evidence is controlled.';
COMMENT ON COLUMN evidence_access.officer_id IS 'Officer of the report''s city the switch applies to. Officers of other cities see evidence only through the Limited Report View.';
COMMENT ON COLUMN evidence_access.can_open IS 'Switch state: TRUE can open, FALSE blocked.';
COMMENT ON COLUMN evidence_access.updated_by IS 'Who saved the switch with Save Access: the Admin or an officer of the report''s city (team decision, Dec 6). Each save is also written to audit_logs (Access Log).';
COMMENT ON COLUMN evidence_access.updated_at IS 'When the switch was saved.';

CREATE TABLE audit_logs (
    log_id      BIGINT GENERATED ALWAYS AS IDENTITY,
    actor_id    UUID,
    action      VARCHAR(25)  NOT NULL,
    report_id   UUID,
    evidence_id UUID,
    details     VARCHAR(500),
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_audit_logs PRIMARY KEY (log_id),
    CONSTRAINT fk_audit_logs_actor FOREIGN KEY (actor_id)
        REFERENCES users (user_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_audit_logs_report FOREIGN KEY (report_id)
        REFERENCES reports (report_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_audit_logs_evidence FOREIGN KEY (evidence_id)
        REFERENCES evidence_files (evidence_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_audit_logs_action CHECK (action IN ('evidence_opened', 'access_blocked', 'access_changed',
        'link_confirmed', 'suggestion_dismissed', 'suggestion_restored'))
);
COMMENT ON TABLE audit_logs IS 'Append-only audit trail: evidence opened, blocked access attempts, access switch changes, and link and dismissal decisions (Access Log).';
COMMENT ON COLUMN audit_logs.log_id IS 'Unique ID of the entry.';
COMMENT ON COLUMN audit_logs.actor_id IS 'Account that acted or was blocked.';
COMMENT ON COLUMN audit_logs.action IS 'evidence_opened, access_blocked, access_changed, link_confirmed, suggestion_dismissed or suggestion_restored.';
COMMENT ON COLUMN audit_logs.report_id IS 'Report concerned.';
COMMENT ON COLUMN audit_logs.evidence_id IS 'Evidence file concerned, if any.';
COMMENT ON COLUMN audit_logs.details IS 'Extra detail, e.g. dismissal reason, blocked: officer from Makati City.';
COMMENT ON COLUMN audit_logs.created_at IS 'When it happened.';

CREATE TABLE scam_alerts (
    alert_id            UUID         NOT NULL DEFAULT gen_random_uuid(),
    category_id         SMALLINT     NOT NULL,
    title               VARCHAR(120) NOT NULL,
    summary             VARCHAR(300) NOT NULL,
    status              VARCHAR(10)  NOT NULL,
    reference_report_id UUID,
    report_count        INTEGER      NOT NULL DEFAULT 0,
    is_published        BOOLEAN      NOT NULL DEFAULT TRUE,
    created_at          TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at          TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_scam_alerts PRIMARY KEY (alert_id),
    CONSTRAINT fk_scam_alerts_category FOREIGN KEY (category_id)
        REFERENCES incident_categories (category_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_scam_alerts_report FOREIGN KEY (reference_report_id)
        REFERENCES reports (report_id) ON UPDATE CASCADE ON DELETE SET NULL,
    CONSTRAINT ck_scam_alerts_status CHECK (status IN ('verified', 'resolved')),
    CONSTRAINT ck_scam_alerts_count CHECK (report_count >= 0)
);
COMMENT ON TABLE scam_alerts IS 'Scam Alerts and Updates on the Public Dashboard (Guest Home and Explore). Contains no reporter information. NEEDS CONFIRMATION: who publishes alerts.';
COMMENT ON COLUMN scam_alerts.alert_id IS 'Unique ID of the alert.';
COMMENT ON COLUMN scam_alerts.category_id IS 'Category chip and filter.';
COMMENT ON COLUMN scam_alerts.title IS 'Alert title, e.g. Phishing link via SMS.';
COMMENT ON COLUMN scam_alerts.summary IS 'Short description.';
COMMENT ON COLUMN scam_alerts.status IS 'verified or resolved (status chip).';
COMMENT ON COLUMN scam_alerts.reference_report_id IS 'Representative verified report whose reference number is shown.';
COMMENT ON COLUMN scam_alerts.report_count IS 'Number of related reports shown, e.g. 128 reports.';
COMMENT ON COLUMN scam_alerts.is_published IS 'FALSE hides the alert.';
COMMENT ON COLUMN scam_alerts.created_at IS 'When the alert was created.';
COMMENT ON COLUMN scam_alerts.updated_at IS 'Shown as Updated ...';

CREATE TABLE notifications (
    notification_id UUID         NOT NULL DEFAULT gen_random_uuid(),
    recipient_id    UUID         NOT NULL,
    type            VARCHAR(30)  NOT NULL,
    title           VARCHAR(100) NOT NULL,
    body            VARCHAR(300) NOT NULL,
    report_id       UUID,
    alert_id        UUID,
    read_at         TIMESTAMPTZ,
    created_at      TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_notifications PRIMARY KEY (notification_id),
    CONSTRAINT fk_notifications_recipient FOREIGN KEY (recipient_id)
        REFERENCES users (user_id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_notifications_report FOREIGN KEY (report_id)
        REFERENCES reports (report_id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_notifications_alert FOREIGN KEY (alert_id)
        REFERENCES scam_alerts (alert_id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT ck_notifications_type CHECK (type IN (
        'report_submitted', 'status_under_review', 'status_needs_more_information', 'status_verified',
        'status_rejected', 'status_resolved', 'info_received_by_officer',
        'scam_alert', 'safety_advisory', 'system_announcement',
        'new_report', 'reporter_replied', 'possible_connection', 'final_review_complete',
        'response_period_ended', 'case_updated', 'returned_to_officer')),
    CONSTRAINT ck_notifications_target CHECK (NOT (report_id IS NOT NULL AND alert_id IS NOT NULL))
);
COMMENT ON TABLE notifications IS 'In-app notifications for Reporting Users and personnel. Every event creates one, whether or not push or email is on. Mark all read sets read_at.';
COMMENT ON COLUMN notifications.notification_id IS 'Unique ID of the notification.';
COMMENT ON COLUMN notifications.recipient_id IS 'Account that receives it.';
COMMENT ON COLUMN notifications.type IS 'Reporter types (report_submitted, status_*, info_received_by_officer, scam_alert, safety_advisory, system_announcement) or personnel types (new_report, reporter_replied, possible_connection, final_review_complete, response_period_ended, case_updated, returned_to_officer).';
COMMENT ON COLUMN notifications.title IS 'Title, e.g. Report verified.';
COMMENT ON COLUMN notifications.body IS 'Short description with the reference number. Never the description, evidence, officer message or personal data.';
COMMENT ON COLUMN notifications.report_id IS 'Report it opens (Status Timeline or Report Details).';
COMMENT ON COLUMN notifications.alert_id IS 'Scam alert it opens, for alert notifications.';
COMMENT ON COLUMN notifications.read_at IS 'When it was read. Empty means unread (red dot).';
COMMENT ON COLUMN notifications.created_at IS 'When it was created (shown as time ago).';
