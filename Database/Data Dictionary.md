# iTracePH Data Dictionary

Generated from the database itself (PostgreSQL 16.15) on Dec 6, 2026, after the Dec 6 update, so it matches the implemented
database exactly: 31 tables, 211 columns, 51 foreign keys, 60 CHECK rules, 43 triggers, 82 indexes and 11 views.
Changed on Dec 6: reports.title (now generated from the description), reports.incident_platform (dropdown values),
new reports.platform_other_text, reports.suspect_link and reports.amount_lost, evidence_access rules and the Limited Report View.
Changed on Dec 7: new table unregistered_login_attempts (4 columns, 2 CHECK rules, its primary key index), so a wrong email locks
after 3 failed log-ins like a wrong password (Final Paper 3.3.1). Added by the Supabase migration, not by scripts 01–10.

### A. Reference data

#### cities

NCR / Metro Manila cities and the municipality of Pateros used in the demo. Each one has a designated police-station placeholder. Officers are assigned to one; reports are handled by one.

| Table Name | Column Name | Data Type | Length | Primary Key | Foreign Key | References | Nullable | Default Value | Description |
|---|---|---|---|---|---|---|---|---|---|
| cities | city_id | SMALLINT | - | Yes | No | - | No | Auto-number (identity) | Unique ID of the city or municipality. |
| cities | name | VARCHAR | 60 | No | No | - | No | - | Display name, e.g. Quezon City, Manila, Pateros. |
| cities | lgu_type | VARCHAR | 12 | No | No | - | No | - | City or Municipality (Pateros is the only municipality). |
| cities | police_station_name | VARCHAR | 120 | No | No | - | No | - | Designated police-station placeholder for the demo, e.g. Makati City Police Station (demo placeholder). |

- **Primary key:** city_id
- **Unique:** uq_cities_name (name)
- **Checks:** ck_cities_lgu_type: `(((lgu_type) IN ('City', 'Municipality')))`

#### incident_categories

The 11 agreed incident (crime) categories, shared by the report form, the Reporting Guide, the officer screens and scam alerts.

| Table Name | Column Name | Data Type | Length | Primary Key | Foreign Key | References | Nullable | Default Value | Description |
|---|---|---|---|---|---|---|---|---|---|
| incident_categories | category_id | SMALLINT | - | Yes | No | - | No | Auto-number (identity) | Unique ID of the category. |
| incident_categories | name | VARCHAR | 40 | No | No | - | No | - | Category label, e.g. Online shopping scam, Other (Specify). |
| incident_categories | requires_specification | BOOLEAN | - | No | No | - | No | FALSE | TRUE only for Other (Specify): the reporter must type what the incident is. |
| incident_categories | sort_order | SMALLINT | - | No | No | - | No | - | Display order in lists and chips. |

- **Primary key:** category_id
- **Unique:** uq_incident_categories_name (name); uq_incident_categories_sort (sort_order)

#### rejection_reasons

The 6 agreed reasons an Authorized Officer can select when rejecting a report.

| Table Name | Column Name | Data Type | Length | Primary Key | Foreign Key | References | Nullable | Default Value | Description |
|---|---|---|---|---|---|---|---|---|---|
| rejection_reasons | reason_id | SMALLINT | - | Yes | No | - | No | Auto-number (identity) | Unique ID of the reason. |
| rejection_reasons | name | VARCHAR | 60 | No | No | - | No | - | Reason label shown in the Reject Report sheet, e.g. Duplicate report. |
| rejection_reasons | description | VARCHAR | 200 | No | No | - | No | - | What the reason means. |
| rejection_reasons | sort_order | SMALLINT | - | No | No | - | No | - | Display order in the reason list. |

- **Primary key:** reason_id
- **Unique:** uq_rejection_reasons_name (name); uq_rejection_reasons_sort (sort_order)

#### authorities

Reporting authorities listed in Reporting Guide Step 3 (official contact details only).

| Table Name | Column Name | Data Type | Length | Primary Key | Foreign Key | References | Nullable | Default Value | Description |
|---|---|---|---|---|---|---|---|---|---|
| authorities | authority_id | SMALLINT | - | Yes | No | - | No | Auto-number (identity) | Unique ID of the authority. |
| authorities | name | VARCHAR | 80 | No | No | - | No | - | Full name, e.g. PNP Anti-Cybercrime Group. |
| authorities | short_name | VARCHAR | 20 | No | No | - | No | - | Short label used in the guide summary, e.g. PNP-ACG, BSP. |
| authorities | description | VARCHAR | 120 | No | No | - | No | - | One-line description, e.g. Online scams and cybercrime. |
| authorities | contact_details | VARCHAR | 255 | No | No | - | Yes | - | Official contact details shown in the app (phone, email or website), taken from each agency's official website, e.g. 0998-598-8116 · acg.pnp.gov.ph. |
| authorities | sort_order | SMALLINT | - | No | No | - | No | - | Default display order (recommended ones are listed first by the app). |

- **Primary key:** authority_id
- **Unique:** uq_authorities_name (name); uq_authorities_short_name (short_name); uq_authorities_sort (sort_order)

#### category_authorities

Junction: the two authorities marked Recommended for each incident category (Reporting Guide Step 3).

| Table Name | Column Name | Data Type | Length | Primary Key | Foreign Key | References | Nullable | Default Value | Description |
|---|---|---|---|---|---|---|---|---|---|
| category_authorities | category_id | SMALLINT | - | Yes | Yes | incident_categories.category_id | No | - | Incident category. |
| category_authorities | authority_id | SMALLINT | - | Yes | Yes | authorities.authority_id | No | - | Authority recommended for that category. |

- **Primary key:** category_id, authority_id
- **Foreign keys:** category_id → incident_categories.category_id (ON DELETE CASCADE, ON UPDATE CASCADE); authority_id → authorities.authority_id (ON DELETE CASCADE, ON UPDATE CASCADE)

#### safety_tips

Safety Tips shown on the Explore page of the Public Dashboard.

| Table Name | Column Name | Data Type | Length | Primary Key | Foreign Key | References | Nullable | Default Value | Description |
|---|---|---|---|---|---|---|---|---|---|
| safety_tips | tip_id | SMALLINT | - | Yes | No | - | No | Auto-number (identity) | Unique ID of the tip. |
| safety_tips | title | VARCHAR | 100 | No | No | - | No | - | Tip headline, e.g. Protect your info and OTPs. |
| safety_tips | body | VARCHAR | 300 | No | No | - | No | - | Tip text. |
| safety_tips | sort_order | SMALLINT | - | No | No | - | No | - | Display order. |
| safety_tips | is_active | BOOLEAN | - | No | No | - | No | TRUE | FALSE hides the tip without deleting it. |

- **Primary key:** tip_id
- **Unique:** uq_safety_tips_sort (sort_order)

### B. Accounts and security

#### users

Every account: Reporting Users (self-registered after OTP verification), Authorized Officers (created by the Admin) and the Admin. One Log In page for all roles; the role decides the dashboard.

| Table Name | Column Name | Data Type | Length | Primary Key | Foreign Key | References | Nullable | Default Value | Description |
|---|---|---|---|---|---|---|---|---|---|
| users | user_id | UUID | - | Yes | No | - | No | gen_random_uuid() | Unique ID of the account. |
| users | role | VARCHAR | 20 | No | No | - | No | - | reporting_user, authorized_officer or admin. Set by the system, never chosen at log in. |
| users | email | VARCHAR | 254 | No | No | - | No | - | Log-in email, stored in lower case. Personal email for Reporting Users, official email for officers. Cannot be changed in the app. |
| users | contact_number | CHAR | 11 | No | No | - | Yes | - | Mobile number, exactly 11 digits (e.g. 09171234567). Used for SMS codes. Cannot be changed in the app. |
| users | city_id | SMALLINT | - | No | Yes | cities.city_id | Yes | - | Reporting User: city or municipality of residence. Authorized Officer: assigned city (decides which reports they handle). Empty for the Admin. |
| users | password_hash | VARCHAR | 255 | No | No | - | Yes | - | Hash of the password (at least 8 characters, one number, one special character; checked by the app before hashing). Empty only for a new officer who has not set a password yet. |
| users | account_status | VARCHAR | 10 | No | No | - | No | 'active' | active or suspended. Suspended accounts are denied at log in. Changes are recorded in account_status_changes. |
| users | email_verified_at | TIMESTAMPTZ | - | No | No | - | Yes | - | When the email was verified (Verified badge). Reporting Users are created only after OTP verification. |
| users | push_notifications_enabled | BOOLEAN | - | No | No | - | No | FALSE | Push notifications preference. Off by default. |
| users | email_notifications_enabled | BOOLEAN | - | No | No | - | No | FALSE | Email notifications preference. Off by default. |
| users | failed_login_attempts | SMALLINT | - | No | No | - | No | 0 | Consecutive failed log-in attempts (0 to 3). Resets after a successful log in. |
| users | locked_until | TIMESTAMPTZ | - | No | No | - | Yes | - | Set to 15 minutes after the 3rd failed attempt; log in is refused until then. |
| users | created_at | TIMESTAMPTZ | - | No | No | - | No | now() | When the account was created (shown as Joined). |
| users | updated_at | TIMESTAMPTZ | - | No | No | - | No | now() | When the account row last changed. |

- **Primary key:** user_id
- **Foreign keys:** city_id → cities.city_id (ON DELETE RESTRICT, ON UPDATE CASCADE)
- **Unique:** uq_users_email (email)
- **Checks:** ck_users_city_and_mobile: `((((role) = 'admin') OR ((city_id IS NOT NULL) AND (contact_number IS NOT NULL))))`; ck_users_contact_number: `(((contact_number IS NULL) OR (contact_number ~ '^[0-9]{11}$')))`; ck_users_email_format: `((((email) = lower((email))) AND ((email) ~ '^[^@\s]+@[^@\s]+\.[^@\s]+$')))`; ck_users_failed_attempts: `(((failed_login_attempts >= 0) AND (failed_login_attempts <= 3)))`; ck_users_password: `((((role) = 'authorized_officer') OR (password_hash IS NOT NULL)))`; ck_users_reporter_verified: `((((role) <> 'reporting_user') OR (email_verified_at IS NOT NULL)))`; ck_users_role: `(((role) IN ('reporting_user', 'authorized_officer', 'admin')))`; ck_users_status: `(((account_status) IN ('active', 'suspended')))`
- **Other indexes:** ix_users_city; ix_users_contact_number; ix_users_role_status

#### reporting_user_profiles

Registration and Personal Information fields that only Reporting Users have (1:1 with users).

| Table Name | Column Name | Data Type | Length | Primary Key | Foreign Key | References | Nullable | Default Value | Description |
|---|---|---|---|---|---|---|---|---|---|
| reporting_user_profiles | user_id | UUID | - | Yes | Yes | users.user_id | No | - | The Reporting User account. |
| reporting_user_profiles | first_name | VARCHAR | 50 | No | No | - | No | - | First name (letters only; spaces, periods, hyphens and apostrophes allowed for compound names). |
| reporting_user_profiles | middle_name | VARCHAR | 50 | No | No | - | Yes | - | Middle name (optional). |
| reporting_user_profiles | surname | VARCHAR | 50 | No | No | - | No | - | Surname. |
| reporting_user_profiles | birthdate | DATE | - | No | No | - | No | - | Birthdate. |
| reporting_user_profiles | sex | VARCHAR | 17 | No | No | - | No | - | Female, Male, or Prefer not to say. |
| reporting_user_profiles | privacy_accepted_at | TIMESTAMPTZ | - | No | No | - | No | - | When the user agreed to the Privacy Terms and acknowledged the Privacy Notice at registration. |

- **Primary key:** user_id
- **Foreign keys:** user_id → users.user_id (ON DELETE CASCADE, ON UPDATE CASCADE)
- **Checks:** ck_rup_first_name: `(((first_name) ~ '^[[:alpha:]][[:alpha:] .''-]*$'))`; ck_rup_middle_name: `(((middle_name IS NULL) OR ((middle_name) ~ '^[[:alpha:]][[:alpha:] .''-]*$')))`; ck_rup_sex: `(((sex) IN ('Female', 'Male', 'Prefer not to say')))`; ck_rup_surname: `(((surname) ~ '^[[:alpha:]][[:alpha:] .''-]*$'))`

#### personnel_profiles

Name of an Authorized Officer or the Admin (1:1 with users). Officers are created by the Admin with full name, official email, mobile number and assigned city.

| Table Name | Column Name | Data Type | Length | Primary Key | Foreign Key | References | Nullable | Default Value | Description |
|---|---|---|---|---|---|---|---|---|---|
| personnel_profiles | user_id | UUID | - | Yes | Yes | users.user_id | No | - | The officer or Admin account. |
| personnel_profiles | full_name | VARCHAR | 100 | No | No | - | No | - | Full name as entered in Add Officer, e.g. Carla Navarro. |
| personnel_profiles | created_by | UUID | - | No | Yes | users.user_id | Yes | - | Admin who created the officer account. Empty for the initial Admin. |
| personnel_profiles | created_at | TIMESTAMPTZ | - | No | No | - | No | now() | When the profile was created. |

- **Primary key:** user_id
- **Foreign keys:** user_id → users.user_id (ON DELETE CASCADE, ON UPDATE CASCADE); created_by → users.user_id (ON DELETE RESTRICT, ON UPDATE CASCADE)

#### account_status_changes

History of Suspend Account and Reactivate actions by the Admin. The Suspended tab shows the latest suspension reason and date.

| Table Name | Column Name | Data Type | Length | Primary Key | Foreign Key | References | Nullable | Default Value | Description |
|---|---|---|---|---|---|---|---|---|---|
| account_status_changes | change_id | BIGINT | - | Yes | No | - | No | Auto-number (identity) | Unique ID of the change. |
| account_status_changes | user_id | UUID | - | No | Yes | users.user_id | No | - | Account that was suspended or reactivated (Reporting User or officer, never an Admin). |
| account_status_changes | new_status | VARCHAR | 10 | No | No | - | No | - | suspended or active. |
| account_status_changes | reason | VARCHAR | 100 | No | No | - | Yes | - | Required for a suspension, e.g. Confirmed dummy account. |
| account_status_changes | details | VARCHAR | 500 | No | No | - | Yes | - | Optional details for the record. |
| account_status_changes | changed_by | UUID | - | No | Yes | users.user_id | No | - | Admin who made the change. |
| account_status_changes | changed_at | TIMESTAMPTZ | - | No | No | - | No | now() | When the change was made. |

- **Primary key:** change_id
- **Foreign keys:** user_id → users.user_id (ON DELETE RESTRICT, ON UPDATE CASCADE); changed_by → users.user_id (ON DELETE RESTRICT, ON UPDATE CASCADE)
- **Checks:** ck_asc_reason: `((((new_status) <> 'suspended') OR ((reason IS NOT NULL) AND (btrim((reason)) <> ''))))`; ck_asc_status: `(((new_status) IN ('active', 'suspended')))`
- **Other indexes:** ix_asc_user_time

#### verification_codes

One-time codes: registration OTP (email by default or SMS), password reset and Change Password code (email), and the officer set-password link. Only the most recent code for an email and purpose is valid.

| Table Name | Column Name | Data Type | Length | Primary Key | Foreign Key | References | Nullable | Default Value | Description |
|---|---|---|---|---|---|---|---|---|---|
| verification_codes | code_id | UUID | - | Yes | No | - | No | gen_random_uuid() | Unique ID of the code. |
| verification_codes | purpose | VARCHAR | 20 | No | No | - | No | - | registration, password_reset (Forgot Password and Change Password) or officer_setup (email to set a password). |
| verification_codes | user_id | UUID | - | No | Yes | users.user_id | Yes | - | Account the code belongs to. Empty for registration, because the account is created only after the OTP is verified. |
| verification_codes | subject_email | VARCHAR | 254 | No | No | - | No | - | Email of the account being registered or recovered (lower case). Used to keep only one valid code. |
| verification_codes | channel | VARCHAR | 5 | No | No | - | No | - | email or sms. Only registration may use SMS (Use SMS instead). |
| verification_codes | sent_to | VARCHAR | 254 | No | No | - | No | - | Email address or 11-digit mobile number the code was sent to (shown masked). |
| verification_codes | code_hash | VARCHAR | 255 | No | No | - | No | - | Hash of the 6-digit code or set-password token. The code itself is never stored. |
| verification_codes | is_resend | BOOLEAN | - | No | No | - | No | FALSE | TRUE when the code was sent with Resend (the screen then says a new code was sent and the earlier one no longer works). A resent code is valid for 5 minutes, like every code. |
| verification_codes | created_at | TIMESTAMPTZ | - | No | No | - | No | now() | When the code was sent. |
| verification_codes | expires_at | TIMESTAMPTZ | - | No | No | - | No | - | When the code stops working: 5 minutes after it is sent for registration and password-reset codes. |
| verification_codes | resend_available_at | TIMESTAMPTZ | - | No | No | - | No | - | When Resend (and switching between email and SMS) becomes available: 1 minute after each registration or password-reset code is sent. Drives the countdown. |
| verification_codes | consumed_at | TIMESTAMPTZ | - | No | No | - | Yes | - | When the code was used successfully. |
| verification_codes | invalidated_at | TIMESTAMPTZ | - | No | No | - | Yes | - | When a newer code replaced this one. |

- **Primary key:** code_id
- **Foreign keys:** user_id → users.user_id (ON DELETE CASCADE, ON UPDATE CASCADE)
- **Checks:** ck_vc_channel: `(((channel) IN ('email', 'sms')))`; ck_vc_email_only: `((((purpose) = 'registration') OR ((channel) = 'email')))`; ck_vc_purpose: `(((purpose) IN ('registration', 'password_reset', 'officer_setup')))`; ck_vc_registration_validity: `((((purpose) <> 'registration') OR (expires_at = (created_at + '00:05:00'))))`; ck_vc_resend_window: `( CASE WHEN ((purpose) IN ('registration', 'password_reset')) THEN (resend_available_at = (created_at + '00:01:00')) ELSE (resend_available_at > created_at) END)`; ck_vc_reset_validity: `((((purpose) <> 'password_reset') OR (expires_at = (created_at + '00:05:00'))))`; ck_vc_subject_email: `(((subject_email) = lower((subject_email))))`; ck_vc_used_once: `(((consumed_at IS NULL) OR (invalidated_at IS NULL)))`; ck_vc_user: `((((purpose) = 'registration') = (user_id IS NULL)))`
- **Other indexes:** ix_verification_codes_user; uq_verification_codes_one_active

#### password_history

Earlier password hashes, so Change Password can refuse a password the user has used for iTracePH before.

| Table Name | Column Name | Data Type | Length | Primary Key | Foreign Key | References | Nullable | Default Value | Description |
|---|---|---|---|---|---|---|---|---|---|
| password_history | history_id | BIGINT | - | Yes | No | - | No | Auto-number (identity) | Unique ID of the entry. |
| password_history | user_id | UUID | - | No | Yes | users.user_id | No | - | Account. |
| password_history | password_hash | VARCHAR | 255 | No | No | - | No | - | Hash of a password the account used. |
| password_history | set_at | TIMESTAMPTZ | - | No | No | - | No | now() | When that password was set. |

- **Primary key:** history_id
- **Foreign keys:** user_id → users.user_id (ON DELETE CASCADE, ON UPDATE CASCADE)
- **Other indexes:** ix_password_history_user

#### user_sessions

Signed-in sessions. A session expires 15 minutes after log in; Log out ends it so protected pages cannot be reopened.

| Table Name | Column Name | Data Type | Length | Primary Key | Foreign Key | References | Nullable | Default Value | Description |
|---|---|---|---|---|---|---|---|---|---|
| user_sessions | session_id | UUID | - | Yes | No | - | No | gen_random_uuid() | Unique ID of the session. |
| user_sessions | user_id | UUID | - | No | Yes | users.user_id | No | - | Signed-in account. |
| user_sessions | token_hash | VARCHAR | 255 | No | No | - | No | - | Hash of the session token held by the app. |
| user_sessions | created_at | TIMESTAMPTZ | - | No | No | - | No | now() | Log-in time. |
| user_sessions | expires_at | TIMESTAMPTZ | - | No | No | - | No | - | Log-in time plus 15 minutes. |
| user_sessions | ended_at | TIMESTAMPTZ | - | No | No | - | Yes | - | When the user logged out. Empty while active or after it simply expired. |

- **Primary key:** session_id
- **Foreign keys:** user_id → users.user_id (ON DELETE CASCADE, ON UPDATE CASCADE)
- **Unique:** uq_user_sessions_token (token_hash)
- **Checks:** ck_user_sessions_end: `(((ended_at IS NULL) OR (ended_at >= created_at)))`; ck_user_sessions_timeout: `((expires_at = (created_at + '00:15:00')))`
- **Other indexes:** ix_user_sessions_user

#### unregistered_login_attempts

Failed log-in attempts made with an email that has no account, so a wrong email counts like a wrong password: the 3rd failed attempt locks log in with that email for 15 minutes (Final Paper 3.3.1). Only the log-in functions use it; the app cannot read it.

| Table Name | Column Name | Data Type | Length | Primary Key | Foreign Key | References | Nullable | Default Value | Description |
|---|---|---|---|---|---|---|---|---|---|
| unregistered_login_attempts | email | VARCHAR | 254 | Yes | No | - | No | - | Email typed at Log In, stored in lower case. No account uses it. |
| unregistered_login_attempts | failed_attempts | SMALLINT | - | No | No | - | No | 0 | Consecutive failed attempts with this email (0 to 3). Starts again after a lock ends. |
| unregistered_login_attempts | locked_until | TIMESTAMPTZ | - | No | No | - | Yes | - | Set to 15 minutes after the 3rd failed attempt; log in with this email is refused until then. |
| unregistered_login_attempts | last_attempt_at | TIMESTAMPTZ | - | No | No | - | No | now() | When the last failed attempt with this email was made. |

- **Primary key:** email
- **Checks:** ck_ula_email: `((((email)::text = lower(btrim((email)::text))) AND ((email)::text <> ''::text)))`; ck_ula_failed_attempts: `(((failed_attempts >= 0) AND (failed_attempts <= 3)))`

### C. Reports and review

#### reference_counters

Last report number used per year, for reference numbers in the format ITP-YYYY-NNNN.

| Table Name | Column Name | Data Type | Length | Primary Key | Foreign Key | References | Nullable | Default Value | Description |
|---|---|---|---|---|---|---|---|---|---|
| reference_counters | year | SMALLINT | - | Yes | No | - | No | - | Year of submission. |
| reference_counters | last_number | INTEGER | - | No | No | - | No | 0 | Last NNNN issued that year. |

- **Primary key:** year
- **Checks:** ck_reference_counters_number: `(((last_number >= 0) AND (last_number <= 9999)))`

#### reports

One incident report by one Reporting User, from draft to its final status. Officers never hard-delete reports; only drafts can be deleted.

| Table Name | Column Name | Data Type | Length | Primary Key | Foreign Key | References | Nullable | Default Value | Description |
|---|---|---|---|---|---|---|---|---|---|
| reports | report_id | UUID | - | Yes | No | - | No | gen_random_uuid() | Unique ID of the report. |
| reports | reference_no | VARCHAR | 13 | No | No | - | Yes | - | Report reference number, format ITP-YYYY-NNNN (e.g. ITP-2026-0124). Assigned on submit; empty for drafts. |
| reports | reporter_id | UUID | - | No | Yes | users.user_id | No | - | Reporting User who owns the report. |
| reports | status | VARCHAR | 25 | No | No | - | No | 'draft' | draft, submitted, under_review, needs_more_information, verified, resolved, rejected or withdrawn. Drafts have no status for the user and are not counted. |
| reports | category_id | SMALLINT | - | No | Yes | incident_categories.category_id | Yes | - | Incident type selected on the form (required on submit). |
| reports | category_other_text | VARCHAR | 100 | No | No | - | Yes | - | What the incident is, required when the category is Other (Specify). |
| reports | title | VARCHAR | 100 | No | No | - | Yes | - | Report title shown on cards and searched. Not typed: generated from the first 50 characters of the description, cut at the last whole word, with … when shortened (trigger trg_reports_title, while the report is a draft). Read-only after submission. |
| reports | incident_at | TIMESTAMPTZ | - | No | No | - | Yes | - | Date and time the incident happened (required on submit). |
| reports | description | VARCHAR | 1000 | No | No | - | Yes | - | What happened, 20 to 1,000 characters on submit. Must not contain passwords or OTPs. |
| reports | city_id | SMALLINT | - | No | Yes | cities.city_id | Yes | - | City within NCR selected on the form; the report is handled by this city's officers. |
| reports | incident_platform | VARCHAR | 100 | No | No | - | Yes | - | Platform where it happened, chosen on the form (optional): Facebook, Facebook Marketplace, GCash, Telegram, SMS or Other. Shown as Place/Where. |
| reports | suspect_name | VARCHAR | 100 | No | No | - | Yes | - | Scammer's name, typed on the form (optional). Shown in suspect details and used by the cross-city search. |
| reports | suspect_contact_number | VARCHAR | 15 | No | No | - | Yes | - | Scammer contact number (optional), digits only. Basis for connection detection (same contact number). |
| reports | ewallet_provider | VARCHAR | 50 | No | No | - | Yes | - | E-wallet used (optional), e.g. GCash. Shown as the scammer's account in suspect details. |
| reports | evidence_note | VARCHAR | 500 | No | No | - | Yes | - | Optional note added on the evidence step. |
| reports | priority | VARCHAR | 6 | No | No | - | Yes | - | Optional priority set by personnel (Normal, High, Urgent). NEEDS CONFIRMATION: values and who sets it. |
| reports | created_at | TIMESTAMPTZ | - | No | No | - | No | now() | When the draft was first saved. |
| reports | updated_at | TIMESTAMPTZ | - | No | No | - | No | now() | Last saved (shown on drafts as Last saved on). |
| reports | submitted_at | TIMESTAMPTZ | - | No | No | - | Yes | - | Date submitted. Empty for drafts. |
| reports | withdrawn_at | TIMESTAMPTZ | - | No | No | - | Yes | - | When the reporter withdrew or deleted it (allowed only while Submitted). The row is kept but removed from the user's reports. |
| reports | platform_other_text | VARCHAR | 100 | No | No | - | Yes | - | What the platform is when Other is chosen (the form's Please specify box, optional). |
| reports | suspect_link | VARCHAR | 300 | No | No | - | Yes | - | Link to the scammer's profile or page (optional). Shown in suspect details. |
| reports | amount_lost | NUMERIC | 12,2 | No | No | - | Yes | - | Amount lost in pesos (optional, not negative). Seen by the reporter and the officers of the report's city; not in the Limited Report View. |

- **Primary key:** report_id
- **Foreign keys:** reporter_id → users.user_id (ON DELETE RESTRICT, ON UPDATE CASCADE); category_id → incident_categories.category_id (ON DELETE RESTRICT, ON UPDATE CASCADE); city_id → cities.city_id (ON DELETE RESTRICT, ON UPDATE CASCADE)
- **Unique:** uq_reports_reference_no (reference_no)
- **Checks:** ck_reports_amount_lost: `(((amount_lost IS NULL) OR (amount_lost >= (0)::numeric)))`; ck_reports_description_length: `((((status) = 'draft') OR ((char_length(btrim((description))) >= 20) AND (char_length(btrim((description))) <= 1000))))`; ck_reports_platform: `(((incident_platform IS NULL) OR ((incident_platform) IN ('Facebook', 'Facebook Marketplace', 'GCash', 'Telegram', 'SMS', 'Other'))))`; ck_reports_platform_other: `(((platform_other_text IS NULL) OR (((incident_platform) = 'Other') AND (btrim((platform_other_text)) <> ''))))`; ck_reports_priority: `(((priority IS NULL) OR ((priority) IN ('Normal', 'High', 'Urgent'))))`; ck_reports_reference_format: `(((reference_no IS NULL) OR ((reference_no) ~ '^ITP-[0-9]{4}-[0-9]{4}$')))`; ck_reports_reference_when_filed: `((((status) = 'draft') = (reference_no IS NULL)))`; ck_reports_required_on_submit: `((((status) = 'draft') OR ((submitted_at IS NOT NULL) AND (category_id IS NOT NULL) AND (incident_at IS NOT NULL) AND (city_id IS NOT NULL) AND (description IS NOT NULL) AND (COALESCE(btrim((title)), '') <> ''))))`; ck_reports_status: `(((status) IN ('draft', 'submitted', 'under_review', 'needs_more_information', 'verified', 'resolved', 'rejected', 'withdrawn')))`; ck_reports_suspect_contact: `(((suspect_contact_number IS NULL) OR ((suspect_contact_number) ~ '^[0-9]{7,15}$')))`; ck_reports_suspect_link: `(((suspect_link IS NULL) OR (btrim((suspect_link)) <> '')))`; ck_reports_withdrawn: `((((status) = 'withdrawn') = (withdrawn_at IS NOT NULL)))`
- **Other indexes:** ix_reports_category; ix_reports_city_status; ix_reports_reporter_status; ix_reports_suspect_contact; ix_reports_suspect_name

#### evidence_files

Evidence attached to a report on the form or later through Add More Evidence. Files cannot be changed or removed after the report is submitted.

| Table Name | Column Name | Data Type | Length | Primary Key | Foreign Key | References | Nullable | Default Value | Description |
|---|---|---|---|---|---|---|---|---|---|
| evidence_files | evidence_id | UUID | - | Yes | No | - | No | gen_random_uuid() | Unique ID of the file. |
| evidence_files | report_id | UUID | - | No | Yes | reports.report_id | No | - | Report the file belongs to. |
| evidence_files | request_id | UUID | - | No | Yes | information_requests.request_id | Yes | - | Set when the file answered a Request Additional Information (shown as Added after request). |
| evidence_files | file_name | VARCHAR | 255 | No | No | - | No | - | Original file name, e.g. gcash-receipt.jpg. |
| evidence_files | file_type | VARCHAR | 4 | No | No | - | No | - | PNG, JPG (JPG/JPEG) or PDF. |
| evidence_files | file_size_bytes | INTEGER | - | No | No | - | No | - | Size in bytes, at most 10 MB (10,485,760 bytes). |
| evidence_files | storage_key | VARCHAR | 500 | No | No | - | No | - | Location of the file in file storage. The file itself is not stored in the database. |
| evidence_files | uploaded_by | UUID | - | No | Yes | users.user_id | No | - | Reporting User who uploaded it. |
| evidence_files | uploaded_at | TIMESTAMPTZ | - | No | No | - | No | now() | Upload date shown in the evidence list. |

- **Primary key:** evidence_id
- **Foreign keys:** report_id → reports.report_id (ON DELETE CASCADE, ON UPDATE CASCADE); request_id → information_requests.request_id (ON DELETE RESTRICT, ON UPDATE CASCADE); uploaded_by → users.user_id (ON DELETE RESTRICT, ON UPDATE CASCADE)
- **Unique:** uq_evidence_files_storage_key (storage_key)
- **Checks:** ck_evidence_files_size: `(((file_size_bytes >= 1) AND (file_size_bytes <= 10485760)))`; ck_evidence_files_type: `(((file_type) IN ('PNG', 'JPG', 'PDF')))`
- **Other indexes:** ix_evidence_files_report; ix_evidence_files_request

#### information_requests

Request Additional Information by an officer and the reporter's answer through Add More Evidence. Each request is a separate timeline entry.

| Table Name | Column Name | Data Type | Length | Primary Key | Foreign Key | References | Nullable | Default Value | Description |
|---|---|---|---|---|---|---|---|---|---|
| information_requests | request_id | UUID | - | Yes | No | - | No | gen_random_uuid() | Unique ID of the request. |
| information_requests | report_id | UUID | - | No | Yes | reports.report_id | No | - | Report the request is about. |
| information_requests | requested_by | UUID | - | No | Yes | users.user_id | No | - | Authorized Officer who sent the request (notified when the reporter answers). |
| information_requests | reason | VARCHAR | 100 | No | No | - | No | - | Selected reason, e.g. Missing payment proof. |
| information_requests | info_needed | VARCHAR | 500 | No | No | - | No | - | The specific information needed. |
| information_requests | guidance_message | VARCHAR | 500 | No | No | - | Yes | - | Optional guidance for the reporter. |
| information_requests | requested_at | TIMESTAMPTZ | - | No | No | - | No | now() | When the request was sent. |
| information_requests | due_at | TIMESTAMPTZ | - | No | No | - | No | - | Response deadline: 3 days after the request. |
| information_requests | responded_at | TIMESTAMPTZ | - | No | No | - | Yes | - | When the reporter submitted Add More Evidence (must be before the deadline). |
| information_requests | response_text | VARCHAR | 1000 | No | No | - | Yes | - | Optional written response to the officer (same 1,000-character limit as the description). |

- **Primary key:** request_id
- **Foreign keys:** report_id → reports.report_id (ON DELETE RESTRICT, ON UPDATE CASCADE); requested_by → users.user_id (ON DELETE RESTRICT, ON UPDATE CASCADE)
- **Checks:** ck_ir_deadline: `((due_at = (requested_at + '3 days')))`; ck_ir_response_in_time: `(((responded_at IS NULL) OR (responded_at <= due_at)))`; ck_ir_response_only_when_responded: `(((response_text IS NULL) OR (responded_at IS NOT NULL)))`; ck_ir_text: `(((btrim((reason)) <> '') AND (btrim((info_needed)) <> '')))`
- **Other indexes:** ix_information_requests_due; ix_information_requests_rep; uq_information_requests_one_open

#### first_screenings

Officer's first screening (Verify Report with all 5 checks). The report stays Under Review and goes to the Admin's Second Screening.

| Table Name | Column Name | Data Type | Length | Primary Key | Foreign Key | References | Nullable | Default Value | Description |
|---|---|---|---|---|---|---|---|---|---|
| first_screenings | screening_id | UUID | - | Yes | No | - | No | gen_random_uuid() | Unique ID of the screening. |
| first_screenings | report_id | UUID | - | No | Yes | reports.report_id | No | - | Report that was screened. |
| first_screenings | officer_id | UUID | - | No | Yes | users.user_id | No | - | Authorized Officer who confirmed the checks. |
| first_screenings | chk_information_reviewed | BOOLEAN | - | No | No | - | No | - | Check 1: submitted information reviewed. |
| first_screenings | chk_evidence_examined | BOOLEAN | - | No | No | - | No | - | Check 2: evidence examined. |
| first_screenings | chk_details_complete | BOOLEAN | - | No | No | - | No | - | Check 3: details are complete. |
| first_screenings | chk_incident_legitimate | BOOLEAN | - | No | No | - | No | - | Check 4: incident is legitimate. |
| first_screenings | chk_report_relevant | BOOLEAN | - | No | No | - | No | - | Check 5: report is relevant and valid. |
| first_screenings | screened_at | TIMESTAMPTZ | - | No | No | - | No | now() | When the officer confirmed verification. |

- **Primary key:** screening_id
- **Foreign keys:** report_id → reports.report_id (ON DELETE RESTRICT, ON UPDATE CASCADE); officer_id → users.user_id (ON DELETE RESTRICT, ON UPDATE CASCADE)
- **Checks:** ck_first_screenings_all_checks: `((chk_information_reviewed AND chk_evidence_examined AND chk_details_complete AND chk_incident_legitimate AND chk_report_relevant))`
- **Other indexes:** ix_first_screenings_officer; ix_first_screenings_report

#### second_screenings

Admin's second screening (QA / HR layer) of a first screening: Approve as Verified, or Return to Officer with a reason and a note.

| Table Name | Column Name | Data Type | Length | Primary Key | Foreign Key | References | Nullable | Default Value | Description |
|---|---|---|---|---|---|---|---|---|---|
| second_screenings | second_screening_id | UUID | - | Yes | No | - | No | gen_random_uuid() | Unique ID of the decision. |
| second_screenings | screening_id | UUID | - | No | Yes | first_screenings.screening_id | No | - | First screening being decided (one decision each). |
| second_screenings | admin_id | UUID | - | No | Yes | users.user_id | No | - | Admin who decided. |
| second_screenings | decision | VARCHAR | 8 | No | No | - | No | - | approved (report becomes Verified) or returned (report stays Under Review). |
| second_screenings | return_reason | VARCHAR | 100 | No | No | - | Yes | - | Required when returned, e.g. Evidence doesn't support the claim. |
| second_screenings | return_note | VARCHAR | 500 | No | No | - | Yes | - | Required note to the officer when returned. |
| second_screenings | decided_at | TIMESTAMPTZ | - | No | No | - | No | now() | When the Admin decided. |

- **Primary key:** second_screening_id
- **Foreign keys:** screening_id → first_screenings.screening_id (ON DELETE RESTRICT, ON UPDATE CASCADE); admin_id → users.user_id (ON DELETE RESTRICT, ON UPDATE CASCADE)
- **Unique:** uq_second_screenings_screening (screening_id)
- **Checks:** ck_second_screenings_decision: `(((decision) IN ('approved', 'returned')))`; ck_second_screenings_return: `(((((decision) = 'approved') AND (return_reason IS NULL) AND (return_note IS NULL)) OR (((decision) = 'returned') AND (COALESCE(btrim((return_reason)), '') <> '') AND (COALESCE(btrim((return_note)), '') <> ''))))`
- **Other indexes:** ix_second_screenings_admin

#### report_rejections

Reject Report decision (final). The report stays in the database with status Rejected.

| Table Name | Column Name | Data Type | Length | Primary Key | Foreign Key | References | Nullable | Default Value | Description |
|---|---|---|---|---|---|---|---|---|---|
| report_rejections | report_id | UUID | - | Yes | Yes | reports.report_id | No | - | Rejected report (one rejection per report). |
| report_rejections | reason_id | SMALLINT | - | No | Yes | rejection_reasons.reason_id | No | - | Selected rejection reason. |
| report_rejections | explanation | VARCHAR | 1000 | No | No | - | No | - | Officer's explanation, always required (and must explain Other). |
| report_rejections | rejected_by | UUID | - | No | Yes | users.user_id | No | - | Authorized Officer who rejected it. |
| report_rejections | rejected_at | TIMESTAMPTZ | - | No | No | - | No | now() | When it was rejected. |

- **Primary key:** report_id
- **Foreign keys:** report_id → reports.report_id (ON DELETE RESTRICT, ON UPDATE CASCADE); reason_id → rejection_reasons.reason_id (ON DELETE RESTRICT, ON UPDATE CASCADE); rejected_by → users.user_id (ON DELETE RESTRICT, ON UPDATE CASCADE)
- **Checks:** ck_report_rejections_explanation: `((btrim((explanation)) <> ''))`
- **Other indexes:** ix_report_rejections_reason

#### report_resolutions

Resolve Report on a Verified report (final). Feeds the reporter's Outcome screen.

| Table Name | Column Name | Data Type | Length | Primary Key | Foreign Key | References | Nullable | Default Value | Description |
|---|---|---|---|---|---|---|---|---|---|
| report_resolutions | report_id | UUID | - | Yes | Yes | reports.report_id | No | - | Resolved report (one resolution per report). |
| report_resolutions | outcome_message | VARCHAR | 1000 | No | No | - | Yes | - | Optional outcome message by the officer. When empty the app shows: Your report was reviewed and handled by iTracePH. |
| report_resolutions | resolved_by | UUID | - | No | Yes | users.user_id | No | - | Authorized Officer who resolved it. |
| report_resolutions | resolved_at | TIMESTAMPTZ | - | No | No | - | No | now() | Date resolved. |

- **Primary key:** report_id
- **Foreign keys:** report_id → reports.report_id (ON DELETE RESTRICT, ON UPDATE CASCADE); resolved_by → users.user_id (ON DELETE RESTRICT, ON UPDATE CASCADE)

#### incident_records

Incident record created automatically when a report becomes Verified (Incident Records page).

| Table Name | Column Name | Data Type | Length | Primary Key | Foreign Key | References | Nullable | Default Value | Description |
|---|---|---|---|---|---|---|---|---|---|
| incident_records | record_id | UUID | - | Yes | No | - | No | gen_random_uuid() | Unique ID of the record. |
| incident_records | incident_no | VARCHAR | 9 | No | No | - | No | Next INC-NNNNN number | Incident record number, format INC-NNNNN (e.g. INC-00122). |
| incident_records | report_id | UUID | - | No | Yes | reports.report_id | No | - | Verified report (one record per report). |
| incident_records | created_at | TIMESTAMPTZ | - | No | No | - | No | now() | When the record was created (date verified). |

- **Primary key:** record_id
- **Foreign keys:** report_id → reports.report_id (ON DELETE RESTRICT, ON UPDATE CASCADE)
- **Unique:** uq_incident_records_no (incident_no); uq_incident_records_report (report_id)
- **Checks:** ck_incident_records_no: `(((incident_no) ~ '^INC-[0-9]{5}$'))`

#### report_events

Append-only history of a report: the reporter's Status Timeline (visible entries only) and the officers' Incident History. Entries are added, never replaced.

| Table Name | Column Name | Data Type | Length | Primary Key | Foreign Key | References | Nullable | Default Value | Description |
|---|---|---|---|---|---|---|---|---|---|
| report_events | event_id | BIGINT | - | Yes | No | - | No | Auto-number (identity) | Unique ID of the entry. |
| report_events | report_id | UUID | - | No | Yes | reports.report_id | No | - | Report the entry belongs to. |
| report_events | event_type | VARCHAR | 30 | No | No | - | No | - | submitted, review_started, info_requested, info_provided, first_screening_passed, returned_to_officer, verified, rejected, resolved or withdrawn. |
| report_events | status_after | VARCHAR | 25 | No | No | - | Yes | - | Report status after the event (empty when the status did not change). |
| report_events | actor_id | UUID | - | No | Yes | users.user_id | Yes | - | Who did it. Never shown to the reporter, who only sees an Authorized Officer. |
| report_events | message | VARCHAR | 300 | No | No | - | Yes | - | Short message, e.g. Receipt needed, You added 2 files. |
| report_events | visible_to_reporter | BOOLEAN | - | No | No | - | No | - | FALSE for steps the reporter must not see (first screening and Admin return). |
| report_events | created_at | TIMESTAMPTZ | - | No | No | - | No | now() | Date and time of the event (Philippine time in the app). |

- **Primary key:** event_id
- **Foreign keys:** report_id → reports.report_id (ON DELETE CASCADE, ON UPDATE CASCADE); actor_id → users.user_id (ON DELETE RESTRICT, ON UPDATE CASCADE)
- **Checks:** ck_report_events_status: `(((status_after IS NULL) OR ((status_after) IN ('submitted', 'under_review', 'needs_more_information', 'verified', 'resolved', 'rejected', 'withdrawn'))))`; ck_report_events_type: `(((event_type) IN ('submitted', 'review_started', 'info_requested', 'info_provided', 'first_screening_passed', 'returned_to_officer', 'verified', 'rejected', 'resolved', 'withdrawn')))`
- **Other indexes:** ix_report_events_report

### D. Connection detection and cases

#### cases

A group of reports that personnel confirmed to be related (created by the first Confirm Link). It never merges or changes the reports.

| Table Name | Column Name | Data Type | Length | Primary Key | Foreign Key | References | Nullable | Default Value | Description |
|---|---|---|---|---|---|---|---|---|---|
| cases | case_id | UUID | - | Yes | No | - | No | gen_random_uuid() | Unique ID of the case. |
| cases | case_no | VARCHAR | 10 | No | No | - | No | Next CASE-NNN number | Case number, format CASE-NNN (e.g. CASE-021). |
| cases | title | VARCHAR | 150 | No | No | - | Yes | - | Case title, e.g. Fake loan app campaign. NEEDS CONFIRMATION: no screen says who enters it. |
| cases | created_by | UUID | - | No | Yes | users.user_id | No | - | Officer whose confirmed link created the case. |
| cases | created_at | TIMESTAMPTZ | - | No | No | - | No | now() | When the case was created. |

- **Primary key:** case_id
- **Foreign keys:** created_by → users.user_id (ON DELETE RESTRICT, ON UPDATE CASCADE)
- **Unique:** uq_cases_no (case_no)
- **Checks:** ck_cases_no: `(((case_no) ~ '^CASE-[0-9]{3,5}$'))`

#### case_reports

Junction: reports grouped in a case. A report belongs to at most one case, and a confirmed link cannot be removed.

| Table Name | Column Name | Data Type | Length | Primary Key | Foreign Key | References | Nullable | Default Value | Description |
|---|---|---|---|---|---|---|---|---|---|
| case_reports | case_id | UUID | - | Yes | Yes | cases.case_id | No | - | Case. |
| case_reports | report_id | UUID | - | Yes | Yes | reports.report_id | No | - | Report in the case (unique: one case per report). |
| case_reports | is_original | BOOLEAN | - | No | No | - | No | FALSE | TRUE for the first report of the case (Original indicator). One per case. |
| case_reports | added_by | UUID | - | No | Yes | users.user_id | No | - | Officer who confirmed the link. |
| case_reports | added_at | TIMESTAMPTZ | - | No | No | - | No | now() | When the report was linked (case activity). |

- **Primary key:** case_id, report_id
- **Foreign keys:** report_id → reports.report_id (ON DELETE RESTRICT, ON UPDATE CASCADE); added_by → users.user_id (ON DELETE RESTRICT, ON UPDATE CASCADE); case_id → cases.case_id (ON DELETE RESTRICT, ON UPDATE CASCADE)
- **Unique:** uq_case_reports_report (report_id)
- **Other indexes:** uq_case_reports_one_original

#### case_assignees

Junction: personnel assigned to a case (notified when a report is linked; shown as Assigned case on Personnel Access).

| Table Name | Column Name | Data Type | Length | Primary Key | Foreign Key | References | Nullable | Default Value | Description |
|---|---|---|---|---|---|---|---|---|---|
| case_assignees | case_id | UUID | - | Yes | Yes | cases.case_id | No | - | Case. |
| case_assignees | officer_id | UUID | - | Yes | Yes | users.user_id | No | - | Assigned Authorized Officer. |
| case_assignees | assigned_at | TIMESTAMPTZ | - | No | No | - | No | now() | When the officer was assigned. |

- **Primary key:** case_id, officer_id
- **Foreign keys:** case_id → cases.case_id (ON DELETE CASCADE, ON UPDATE CASCADE); officer_id → users.user_id (ON DELETE RESTRICT, ON UPDATE CASCADE)
- **Other indexes:** ix_case_assignees_officer

#### suggestion_dismissals

Dismissed Related Incident suggestions with the required reason. Suggestions themselves are computed (same contact number), not stored. Undo deletes the row; the audit log keeps the history.

| Table Name | Column Name | Data Type | Length | Primary Key | Foreign Key | References | Nullable | Default Value | Description |
|---|---|---|---|---|---|---|---|---|---|
| suggestion_dismissals | dismissal_id | UUID | - | Yes | No | - | No | gen_random_uuid() | Unique ID of the dismissal. |
| suggestion_dismissals | source_report_id | UUID | - | No | Yes | reports.report_id | No | - | Report being examined. |
| suggestion_dismissals | suggested_report_id | UUID | - | No | Yes | reports.report_id | No | - | Suggested report that was dismissed. |
| suggestion_dismissals | reason | VARCHAR | 500 | No | No | - | No | - | Required reason; spaces alone are not accepted. |
| suggestion_dismissals | dismissed_by | UUID | - | No | Yes | users.user_id | No | - | Officer who dismissed it. |
| suggestion_dismissals | dismissed_at | TIMESTAMPTZ | - | No | No | - | No | now() | When it was dismissed. |

- **Primary key:** dismissal_id
- **Foreign keys:** source_report_id → reports.report_id (ON DELETE RESTRICT, ON UPDATE CASCADE); suggested_report_id → reports.report_id (ON DELETE RESTRICT, ON UPDATE CASCADE); dismissed_by → users.user_id (ON DELETE RESTRICT, ON UPDATE CASCADE)
- **Unique:** uq_suggestion_dismissals_pair (source_report_id, suggested_report_id)
- **Checks:** ck_sd_different: `((source_report_id <> suggested_report_id))`; ck_sd_reason: `((btrim((reason)) <> ''))`
- **Other indexes:** ix_sd_suggested

### E. Access, audit, notifications and public content

#### evidence_access

Changeable switches in Who can open this evidence (Manage Evidence & Access), one per officer and report. Fixed switches are not stored: the owner always sees their own report, the Admin all reports. No row means the officer of the report's city can open it.

| Table Name | Column Name | Data Type | Length | Primary Key | Foreign Key | References | Nullable | Default Value | Description |
|---|---|---|---|---|---|---|---|---|---|
| evidence_access | report_id | UUID | - | Yes | Yes | reports.report_id | No | - | Report whose evidence is controlled. |
| evidence_access | officer_id | UUID | - | Yes | Yes | users.user_id | No | - | Officer of the report's city the switch applies to. Officers of other cities see evidence only through the Limited Report View. |
| evidence_access | can_open | BOOLEAN | - | No | No | - | No | - | Switch state: TRUE can open, FALSE blocked. |
| evidence_access | updated_by | UUID | - | No | Yes | users.user_id | No | - | Who saved the switch with Save Access: the Admin or an officer of the report's city (team decision, Dec 6). Each save is also written to audit_logs (Access Log). |
| evidence_access | updated_at | TIMESTAMPTZ | - | No | No | - | No | now() | When the switch was saved. |

- **Primary key:** report_id, officer_id
- **Foreign keys:** report_id → reports.report_id (ON DELETE CASCADE, ON UPDATE CASCADE); officer_id → users.user_id (ON DELETE RESTRICT, ON UPDATE CASCADE); updated_by → users.user_id (ON DELETE RESTRICT, ON UPDATE CASCADE)
- **Other indexes:** ix_evidence_access_officer

#### audit_logs

Append-only audit trail: evidence opened, blocked access attempts, access switch changes, and link and dismissal decisions (Access Log).

| Table Name | Column Name | Data Type | Length | Primary Key | Foreign Key | References | Nullable | Default Value | Description |
|---|---|---|---|---|---|---|---|---|---|
| audit_logs | log_id | BIGINT | - | Yes | No | - | No | Auto-number (identity) | Unique ID of the entry. |
| audit_logs | actor_id | UUID | - | No | Yes | users.user_id | Yes | - | Account that acted or was blocked. |
| audit_logs | action | VARCHAR | 25 | No | No | - | No | - | evidence_opened, access_blocked, access_changed, link_confirmed, suggestion_dismissed or suggestion_restored. |
| audit_logs | report_id | UUID | - | No | Yes | reports.report_id | Yes | - | Report concerned. |
| audit_logs | evidence_id | UUID | - | No | Yes | evidence_files.evidence_id | Yes | - | Evidence file concerned, if any. |
| audit_logs | details | VARCHAR | 500 | No | No | - | Yes | - | Extra detail, e.g. dismissal reason, blocked: officer from Makati City. |
| audit_logs | created_at | TIMESTAMPTZ | - | No | No | - | No | now() | When it happened. |

- **Primary key:** log_id
- **Foreign keys:** actor_id → users.user_id (ON DELETE RESTRICT, ON UPDATE CASCADE); report_id → reports.report_id (ON DELETE RESTRICT, ON UPDATE CASCADE); evidence_id → evidence_files.evidence_id (ON DELETE RESTRICT, ON UPDATE CASCADE)
- **Checks:** ck_audit_logs_action: `(((action) IN ('evidence_opened', 'access_blocked', 'access_changed', 'link_confirmed', 'suggestion_dismissed', 'suggestion_restored')))`
- **Other indexes:** ix_audit_logs_actor; ix_audit_logs_report_time

#### notifications

In-app notifications for Reporting Users and personnel. Every event creates one, whether or not push or email is on. Mark all read sets read_at.

| Table Name | Column Name | Data Type | Length | Primary Key | Foreign Key | References | Nullable | Default Value | Description |
|---|---|---|---|---|---|---|---|---|---|
| notifications | notification_id | UUID | - | Yes | No | - | No | gen_random_uuid() | Unique ID of the notification. |
| notifications | recipient_id | UUID | - | No | Yes | users.user_id | No | - | Account that receives it. |
| notifications | type | VARCHAR | 30 | No | No | - | No | - | Reporter types (report_submitted, status_*, info_received_by_officer, scam_alert, safety_advisory, system_announcement) or personnel types (new_report, reporter_replied, possible_connection, final_review_complete, response_period_ended, case_updated, returned_to_officer). |
| notifications | title | VARCHAR | 100 | No | No | - | No | - | Title, e.g. Report verified. |
| notifications | body | VARCHAR | 300 | No | No | - | No | - | Short description with the reference number. Never the description, evidence, officer message or personal data. |
| notifications | report_id | UUID | - | No | Yes | reports.report_id | Yes | - | Report it opens (Status Timeline or Report Details). |
| notifications | alert_id | UUID | - | No | Yes | scam_alerts.alert_id | Yes | - | Scam alert it opens, for alert notifications. |
| notifications | read_at | TIMESTAMPTZ | - | No | No | - | Yes | - | When it was read. Empty means unread (red dot). |
| notifications | created_at | TIMESTAMPTZ | - | No | No | - | No | now() | When it was created (shown as time ago). |

- **Primary key:** notification_id
- **Foreign keys:** recipient_id → users.user_id (ON DELETE CASCADE, ON UPDATE CASCADE); report_id → reports.report_id (ON DELETE CASCADE, ON UPDATE CASCADE); alert_id → scam_alerts.alert_id (ON DELETE CASCADE, ON UPDATE CASCADE)
- **Checks:** ck_notifications_target: `((NOT ((report_id IS NOT NULL) AND (alert_id IS NOT NULL))))`; ck_notifications_type: `(((type) IN ('report_submitted', 'status_under_review', 'status_needs_more_information', 'status_verified', 'status_rejected', 'status_resolved', 'info_received_by_officer', 'scam_alert', 'safety_advisory', 'system_announcement', 'new_report', 'reporter_replied', 'possible_connection', 'final_review_complete', 'response_period_ended', 'case_updated', 'returned_to_officer')))`
- **Other indexes:** ix_notifications_recipient; ix_notifications_unread

#### scam_alerts

Scam Alerts and Updates on the Public Dashboard (Guest Home and Explore). Contains no reporter information. NEEDS CONFIRMATION: who publishes alerts.

| Table Name | Column Name | Data Type | Length | Primary Key | Foreign Key | References | Nullable | Default Value | Description |
|---|---|---|---|---|---|---|---|---|---|
| scam_alerts | alert_id | UUID | - | Yes | No | - | No | gen_random_uuid() | Unique ID of the alert. |
| scam_alerts | category_id | SMALLINT | - | No | Yes | incident_categories.category_id | No | - | Category chip and filter. |
| scam_alerts | title | VARCHAR | 120 | No | No | - | No | - | Alert title, e.g. Phishing link via SMS. |
| scam_alerts | summary | VARCHAR | 300 | No | No | - | No | - | Short description. |
| scam_alerts | status | VARCHAR | 10 | No | No | - | No | - | verified or resolved (status chip). |
| scam_alerts | reference_report_id | UUID | - | No | Yes | reports.report_id | Yes | - | Representative verified report whose reference number is shown. |
| scam_alerts | report_count | INTEGER | - | No | No | - | No | 0 | Number of related reports shown, e.g. 128 reports. |
| scam_alerts | is_published | BOOLEAN | - | No | No | - | No | TRUE | FALSE hides the alert. |
| scam_alerts | created_at | TIMESTAMPTZ | - | No | No | - | No | now() | When the alert was created. |
| scam_alerts | updated_at | TIMESTAMPTZ | - | No | No | - | No | now() | Shown as Updated ... |

- **Primary key:** alert_id
- **Foreign keys:** category_id → incident_categories.category_id (ON DELETE RESTRICT, ON UPDATE CASCADE); reference_report_id → reports.report_id (ON DELETE SET NULL, ON UPDATE CASCADE)
- **Checks:** ck_scam_alerts_count: `((report_count >= 0))`; ck_scam_alerts_status: `(((status) IN ('verified', 'resolved')))`
- **Other indexes:** ix_scam_alerts_published

### Relationships (parent → child, cardinality)

| Parent table | Parent side | Child table | Child side | Through column |
|---|---|---|---|---|
| incident_categories | 1 | category_authorities | 0..* | category_id |
| authorities | 1 | category_authorities | 0..* | authority_id |
| cities | 0..1 | users | 0..* | city_id |
| users | 1 | reporting_user_profiles | 0..1 | user_id |
| users | 1 | personnel_profiles | 0..1 | user_id |
| users | 0..1 | personnel_profiles | 0..* | created_by |
| users | 1 | account_status_changes | 0..* | user_id |
| users | 1 | account_status_changes | 0..* | changed_by |
| users | 0..1 | verification_codes | 0..* | user_id |
| users | 1 | password_history | 0..* | user_id |
| users | 1 | user_sessions | 0..* | user_id |
| users | 1 | reports | 0..* | reporter_id |
| incident_categories | 0..1 | reports | 0..* | category_id |
| cities | 0..1 | reports | 0..* | city_id |
| reports | 1 | evidence_files | 0..* | report_id |
| information_requests | 0..1 | evidence_files | 0..* | request_id |
| users | 1 | evidence_files | 0..* | uploaded_by |
| reports | 1 | information_requests | 0..* | report_id |
| users | 1 | information_requests | 0..* | requested_by |
| reports | 1 | first_screenings | 0..* | report_id |
| users | 1 | first_screenings | 0..* | officer_id |
| first_screenings | 1 | second_screenings | 0..1 | screening_id |
| users | 1 | second_screenings | 0..* | admin_id |
| reports | 1 | report_rejections | 0..1 | report_id |
| rejection_reasons | 1 | report_rejections | 0..* | reason_id |
| users | 1 | report_rejections | 0..* | rejected_by |
| reports | 1 | report_resolutions | 0..1 | report_id |
| users | 1 | report_resolutions | 0..* | resolved_by |
| reports | 1 | incident_records | 0..1 | report_id |
| reports | 1 | report_events | 0..* | report_id |
| users | 0..1 | report_events | 0..* | actor_id |
| users | 1 | cases | 0..* | created_by |
| reports | 1 | case_reports | 0..1 | report_id |
| users | 1 | case_reports | 0..* | added_by |
| cases | 1 | case_reports | 0..* | case_id |
| cases | 1 | case_assignees | 0..* | case_id |
| users | 1 | case_assignees | 0..* | officer_id |
| reports | 1 | suggestion_dismissals | 0..* | source_report_id |
| reports | 1 | suggestion_dismissals | 0..* | suggested_report_id |
| users | 1 | suggestion_dismissals | 0..* | dismissed_by |
| reports | 1 | evidence_access | 0..* | report_id |
| users | 1 | evidence_access | 0..* | officer_id |
| users | 1 | evidence_access | 0..* | updated_by |
| users | 0..1 | audit_logs | 0..* | actor_id |
| reports | 0..1 | audit_logs | 0..* | report_id |
| evidence_files | 0..1 | audit_logs | 0..* | evidence_id |
| users | 1 | notifications | 0..* | recipient_id |
| reports | 0..1 | notifications | 0..* | report_id |
| scam_alerts | 0..1 | notifications | 0..* | alert_id |
| incident_categories | 1 | scam_alerts | 0..* | category_id |
| reports | 0..1 | scam_alerts | 0..* | reference_report_id |

Many-to-many relationships use junction tables: incident_categories ↔ authorities (category_authorities), cases ↔ reports (case_reports), cases ↔ users (case_assignees).
