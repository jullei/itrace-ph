# iTracePH backend (Supabase)

The app's backend is a Supabase project: PostgreSQL for the data and its
rules, Supabase Auth for passwords, email codes and sign-in tokens.

| | |
|---|---|
| Project | `itraceph` (ref `rmbzsevvrrfzdkagafbn`), region Southeast Asia (Singapore) |
| Database | PostgreSQL 17, built from `Database/02`–`06` plus the files in `migrations/` |
| App connection | Project URL + the public anon key, passed at build time (below) |

Never put the **service_role** key or the database password in the app, in
this repository or in a chat. The app only ever uses the public anon key,
and the database's access rules decide what that key can do.

## 1. Run or build the app against Supabase

Create `env/supabase.json` in the project root (the `env/` folder is ignored
by git; copy `supabase/env.example.json`):

```json
{
  "SUPABASE_URL": "https://<project-ref>.supabase.co",
  "SUPABASE_ANON_KEY": "<anon key from Project Settings → API Keys>"
}
```

Then:

```sh
flutter run --dart-define-from-file=env/supabase.json
flutter build apk --release --dart-define-from-file=env/supabase.json
```

Without the file the app runs on the built-in sample accounts
(`DemoAccountService`), which is what `flutter test` uses. Slot 4 has no
sample data: without the file, the Reporting User Dashboard, Profile &
Settings and the Admin screens show their connection error with Retry.
Its tests use the test data in `test/slot4_fakes.dart`.

## 2. Supabase Auth settings (Dashboard, once)

These cannot be set from SQL; set them in the Dashboard.

1. **Authentication → Sign In / Providers → Email**
   * Email provider on, **Confirm email** on (never turn it off).
   * **Email OTP Expiration**: `300` seconds (5 minutes, as the paper says).
   * **Email OTP Length**: `6`.
2. **Authentication → Emails → Templates**: the app asks for a 6-digit
   code, so the emails show `{{ .Token }}`. The designs are the team's
   email templates, ready for Supabase in `supabase/email-templates/`:
   * **Confirm sign up**: `confirm-signup.html`, subject
     `Your iTracePH verification code`.
   * **Reset password**: `reset-password.html`, subject
     `{{ if eq .RedirectTo "itraceph://change-password" }}Your iTracePH password change code{{ else }}Reset your iTracePH password{{ end }}`.
     Supabase Auth has one Reset Password email for Forgot Password,
     Change Password and new officers. Change Password sends its code with
     the redirect address `itraceph://change-password`, and the template
     then shows the "Confirm your password change" design; everything else
     gets "Reset your password".
   * The "Open iTracePH" button of the designs is left out until the app
     has a link to open.
3. **Authentication → URL Configuration → Redirect URLs**: add
   `itraceph://change-password`. Without it Supabase Auth replaces the
   address and Change Password gets the Reset Password design.
4. **Authentication → Emails → SMTP Settings**: until a custom SMTP server
   is set, Supabase only emails the organization's team members, and only a
   few emails per hour. The project sends through Gmail:
   `smtp.gmail.com`, port `465`, user and sender `itraceph.support@gmail.com`
   (sender name `iTracePH`), with a Google App Password of that account
   (never put it in the repository or a chat). Gmail sends about 500
   emails a day, and some may land in Spam at first. Then raise the email
   limit in **Authentication → Rate Limits** if needed. Resend is allowed
   once every 60 seconds per address.

## 3. Personnel accounts (the Admin and Authorized Officers)

Reporting Users register in the app. The Admin and officers are created
in **SQL Editor**, where you type the password yourself (never in a chat or
a file). The Admin comes first; each officer is recorded as created by the
Admin. Passwords follow the app's rules (8+ characters, a number, a special
character).

```sql
SELECT setup_personnel_account('admin', '<email>', '<password>', '<full name>');
SELECT setup_personnel_account('authorized_officer', '<email>', '<password>',
                               '<full name>', '<11-digit mobile>', '<city, e.g. Quezon City>');
```

The function cannot be called from the app or the API. When the Admin's
Add Officer page (Slot 4) is built, it replaces this for officers.

## 4. How the Final Paper's rules map to Supabase

| Rule | Where it lives |
|---|---|
| Passwords stored as hashes | Supabase Auth (bcrypt). `users.password_hash` keeps a copy so `password_history` works. |
| Registration code (6 digits, 5 minutes, Resend after 60 s) | Supabase Auth email OTP, settings in section 2 |
| Account created only after the code is verified | `trg_auth_user_sync` on `auth.users` |
| Registration fields checked on the server (names, 18+, 11-digit mobile, city, privacy terms) | `fn_registration_city`, run at sign-up |
| "Already registered" / "restricted" email | `account_email_status` |
| 3 wrong tries (wrong password, or an email with no account) → 15-minute lock; checked before the password | `account_sign_in_check`, `account_record_failed_sign_in`, `account_record_sign_in`, table `unregistered_login_attempts` |
| A successful Reporting User password recovery clears the lock and failed-login count; unsuccessful recovery leaves them unchanged | `trg_auth_user_lockout_reset` on `auth.users` |
| Suspended accounts refused | `account_record_sign_in`, and `fn_account_usable()` in every access rule |
| Role decides the dashboard | `users.role`, returned by `account_record_sign_in`. Set when the account is created (Create Account → Reporting User; the Admin → officers), never read from the email's text |
| The signed-in person's own name, initials and email on their screens | `account_record_sign_in` also returns the name (first name + surname, or the full name the Admin entered), email and city; the app makes the initials (Abby Chu → AC) |
| Guests read cities, categories, safety tips, published scam alerts | access rules (RLS) and `public_scam_alerts()` |
| A signed-in person reads only their own account, never the password hash | RLS + column privileges |
| A Reporting User sees only their own reports, evidence, timeline and notifications | RLS (section 6) |
| Drafts are edited and deleted; a submitted report cannot be edited | `report_save`, `report_delete_draft`, and the report rules in `Database/03` |
| Withdraw or Delete only while Submitted | `report_withdraw` |
| Add More Evidence only while Needs More Information and before the 3-day deadline | `report_add_more_evidence` |
| The reporter never sees which officer acted | column privileges (officer id columns are not readable) |
| Evidence files: PNG, JPG/JPEG or PDF, 10 MB each, opened only by those allowed | private Storage bucket `evidence` and its access rules (section 6) |
| Personal Information follows the registration rules; email and mobile cannot be changed | `reporting_user_update_profile` (section 7) |
| Change Password refuses a password used before; the user stays logged in | `account_password_used_before` and Supabase Auth (section 7) |
| Only the Admin decides second screenings, suspends or reactivates accounts and adds officers; Admin accounts cannot be suspended | `admin_*` functions (section 8), checked on the server |
| A session expires 15 minutes after log in | `user_sessions` (section 5), checked by the backend API and the Profile and Settings functions |

The public Scam Alerts feed calls only `public_scam_alerts()`. That function
returns published alert fields, not complete reports or evidence. The Admin
must ensure alert titles and summaries are sanitized and only authorized,
eligible alerts are marked published; the app does not infer publication
eligibility from submitted reports.

Every table has Row Level Security on. Tables without a rule are closed to
the app until the slot that uses them adds its rules. Every view uses the
asker's rules (`security_invoker`), and every function has a fixed
`search_path`.

## 5. Sessions for the backend API (`backend/`)

The Node.js backend checks `Authorization: Bearer <token>` against
`user_sessions` (the SHA-256 hash of the token; 15 minutes from log in, as
the schema requires). Right after a successful log in the app calls
`account_open_backend_session()`, which stores the hash and returns the
token; `lib/shared/services/backend_session.dart` gives it to the API
clients (Slot 5's `Slot5Api.setToken`). Log out calls
`account_close_backend_session(token)`. After 15 minutes the backend answers
`session_expired`, and the person logs in again.

The backend connects to this database with the values from **Connect →
Session pooler** in its git-ignored `backend/.env` (`PGHOST`, `PGPORT`,
`PGDATABASE`, `PGUSER`, `PGPASSWORD`). Share them privately; never commit
them.

## 6. Reports for Reporting Users (Slots 2 and 3)

The app calls Supabase directly (`Supabase.instance.client`), signed in as
the Reporting User. Reading uses the tables and views below; every change
goes through one function that checks the Final Paper's rules and saves
everything in one step, so nothing is partly saved. Officers (Slot 5) keep
using the backend, except for opening evidence files (below).

**Read.** Each returns only the signed-in user's own rows, and nothing for a
suspended or locked account. A report that is not theirs (or was withdrawn)
returns no row: show Access Blocked.

| Screen | Read from |
|---|---|
| My Reports cards and the Drafts section | `v_my_reports`. Order by `list_group`, then `last_saved_at` descending (`list_group` 0 = draft, 1 = Needs More Information, 2 = the rest). Filters: `status`. First 20: `.range(0, 19)` |
| Report summary, or a draft opened in the form | `reports` (names from `incident_categories` and `cities`) |
| View Evidence | `evidence_files`: `file_name`, `file_type`, `uploaded_at`; `request_id` set = "Added after request". Open the file with its `storage_key` (below) |
| Status Timeline | `v_status_timeline`, ordered by `created_at` |
| Needs More Information, and the user's response | `information_requests`: `reason`, `info_needed`, `guidance_message`, `due_at`, `responded_at`, `response_text` |
| Rejected | `report_rejections` (`explanation`) with `rejection_reasons` (`name`) |
| Outcome | `report_resolutions`: `outcome_message`, `resolved_at` |
| Notifications list and bell | `notifications`, newest first; unread = `read_at` is null |
| Dashboard counts | `v_reporting_user_counts` |

**Change** (`supabase.rpc`):

| Action | Function | Returns |
|---|---|---|
| Save as Draft, or save an edited draft | `report_save` with `p_report_id` (null for a new report), `p_details`, `p_evidence` | `report_id`, `status`, `reference_no`, `title`, `last_saved_at`, `submitted_at`, `evidence_count` |
| Submit | `report_save` with `p_submit: true` | the same, with status `submitted` and the reference number |
| Delete a draft | `report_delete_draft(p_report_id)` | nothing |
| Withdraw or Delete Report (Submitted only) | `report_withdraw(p_report_id)` | nothing |
| Add More Evidence | `report_add_more_evidence` with `p_report_id`, `p_response`, `p_evidence` | `reference_no`, `files_added`, `status` |
| Open a notification | `notification_mark_read(p_notification_id)` | nothing |
| Mark all read | `notifications_mark_all_read()` | how many were marked |

* `p_details` uses the `reports` column names: `category_id`,
  `category_other_text`, `incident_at` (send `toUtc().toIso8601String()`),
  `city_id`, `description`, `incident_platform` (Facebook, Facebook
  Marketplace, GCash, Telegram, SMS or Other), `platform_other_text`,
  `suspect_contact_number` (digits only), `ewallet_provider` (GCash, Maya,
  Bank transfer, or the typed name; leave it out for No e-wallet used),
  `suspect_name`, `suspect_link`, `amount_lost`, `evidence_note`. Leave a
  field out for empty. The title is made from the description.
* `p_evidence` is a list of files. For each new file, upload it first
  (below) and send `{"file_name": <the original name>, "storage_key": <its
  path>}`; the database checks that the file is there and takes its size and
  type from Storage. When saving a draft, send the whole list: add
  `{"evidence_id": ...}` for each file already on the draft that stays;
  files left out are removed from the draft. Send null to leave the files
  as they are. (An item with `file_type` and `file_size_bytes` instead of
  `storage_key` is recorded as a description only, without a file.)
* Errors come back as `PostgrestException` (`code`, `message`):
  `42501` not signed in or the account is suspended or locked (back to Log
  In); `P0002` not the user's report (Access Blocked); `23505` "This file is
  already attached: <name>"; `23514` a rule, named in the message (missing
  required fields, description length, already submitted, only a Submitted
  report can be withdrawn, "This report no longer needs additional
  information.", the deadline has passed, file type or size).

```dart
final db = Supabase.instance.client;

final saved = await db.rpc('report_save', params: {
  'p_report_id': null,
  'p_details': {
    'category_id': categoryId,
    'incident_at': incidentAt.toUtc().toIso8601String(),
    'city_id': cityId,
    'description': description,
  },
  'p_evidence': [
    {'file_name': 'receipt.jpg', 'storage_key': uploadedPath},
  ],
  'p_submit': true,
});
// saved['reference_no'] is the new reference number, e.g. ITP-2026-0010.

final cards = await db
    .from('v_my_reports')
    .select()
    .order('list_group')
    .order('last_saved_at', ascending: false)
    .range(0, 19);
```

**Evidence files.** Files are kept in the private Storage bucket `evidence`
(PNG, JPG/JPEG or PDF, at most 10 MB each), in a folder named after the
uploader's user id.

* **Upload** (Slot 2, report form and Add More Evidence): only an active
  Reporting User, only into their own folder. Upload when the file is
  picked, then send its path as `storage_key`.
* **Open** (View Evidence, Evidence Preview, Second Screening): the reporter,
  the Admin, officers of the report's city (unless their access was turned
  off) and, for Verified or Resolved reports, officers of other cities
  (`fn_can_open_evidence`). Anyone else gets no file. Officers and the Admin
  use their own signed-in Supabase session for this.
* **Remove:** the uploader's own file, only while it is not on a report.
  After a file is taken off a draft (or the draft is deleted), remove the
  upload. A file on a submitted report is never removed or replaced.

```dart
final uid = db.auth.currentUser!.id;
final ext = fileName.split('.').last.toLowerCase();           // png, jpg, jpeg or pdf
final path = '$uid/${DateTime.now().microsecondsSinceEpoch}.$ext';
await db.storage.from('evidence').uploadBinary(path, bytes,
    fileOptions: FileOptions(contentType: mimeType));          // image/png, image/jpeg or application/pdf
// then: {'file_name': fileName, 'storage_key': path} in p_evidence

final url = await db.storage.from('evidence').createSignedUrl(storageKey, 300); // 5 minutes
await db.storage.from('evidence').remove([path]);              // an upload that is not on a report
```

**A Reporting User for testing.** Until custom SMTP is set (section 2),
sign-up codes reach only the project's team members. To test Slots 2 and 3,
create a sample Reporting User in **SQL Editor** (type the password there):

```sql
DO $$
DECLARE
    v_id       UUID := gen_random_uuid();
    v_email    TEXT := lower(btrim('<test email>'));
    v_password TEXT := '<password>';
BEGIN
    IF char_length(v_password) < 8 OR v_password !~ '[0-9]' OR v_password !~ '[^A-Za-z0-9[:space:]]' THEN
        RAISE EXCEPTION 'The password needs 8 or more characters, a number and a special character';
    END IF;
    INSERT INTO auth.users (
        instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
        raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
        confirmation_token, recovery_token, email_change_token_new, email_change)
    VALUES (
        '00000000-0000-0000-0000-000000000000', v_id, 'authenticated', 'authenticated',
        v_email, extensions.crypt(v_password, extensions.gen_salt('bf')), now(),
        '{"provider":"email","providers":["email"]}',
        jsonb_build_object('first_name', 'Test', 'surname', 'Reporter', 'birthdate', '2000-01-15',
                           'sex', 'Female', 'contact_number', '<11-digit mobile>',
                           'city', 'Quezon City', 'privacy_accepted', true),
        now(), now(), '', '', '', '');
    INSERT INTO auth.identities (provider_id, user_id, identity_data, provider, created_at, updated_at)
    VALUES (v_id::text, v_id,
            jsonb_build_object('sub', v_id::text, 'email', v_email, 'email_verified', TRUE),
            'email', now(), now());
END $$;
```

## 7. Profile and Settings for Reporting Users (Slot 4)

Reading uses the person's own rows, which the rules in section 4 already
allow: `users` (email, `email_verified_at`, `contact_number`, `city_id`,
`push_notifications_enabled`, `email_notifications_enabled`, `role`),
`reporting_user_profiles` (names, birthdate, sex) and `cities` (the city's
name). Every change goes through a function:

| Function | Does |
|---|---|
| `reporting_user_update_profile(p_first_name, p_middle_name, p_surname, p_city, p_birthdate, p_sex)` | Personal Information. Same rules as Create Account (letters only, at most 50 characters, 18 or older, born 1900 or later, an NCR city, one of the three sex options). Email and mobile number cannot be changed. Changing the city changes the account only: reports keep their own city. Returns the saved values. |
| `account_set_notification_preferences(p_push, p_email)` | The push and email switches; a missing (NULL) argument keeps that one. Returns both. |
| `account_password_used_before(p_password)` | Change Password: `true` when the account has used this password before (`password_history`). The app asks before giving the new password to Supabase Auth. |

Errors: `42501` not signed in, suspended, or not a Reporting User;
`28000` the 15-minute session (section 5) has ended, so the app shows
"Session expired" (Figma 4.18) and the person logs in again; `23514` a
rule above.

Change Password uses Supabase Auth like Forgot Password:
`resetPasswordForEmail` sends the 6-digit code, `verifyOTP(type: recovery)`
checks it, then `account_password_used_before` and
`updateUser(password: ...)`. Unlike Forgot Password, the person stays
logged in afterwards. The trigger on `auth.users` copies the new hash, so
the next change refuses it too.

```dart
await supabase.rpc('reporting_user_update_profile', params: {
  'p_first_name': 'Gabrielle', 'p_middle_name': '', 'p_surname': 'Lim',
  'p_city': 'Makati City', 'p_birthdate': '1990-10-14', 'p_sex': 'Female',
});
await supabase.rpc('account_set_notification_preferences',
    params: {'p_push': true});
```

## 8. Admin screens (Slot 4)

The Admin screens (Figma 4.23–4.43, Final Paper 2.3.4.4) call only these
functions. Each one is an HTTP endpoint of the project's API:

```
POST https://<project-ref>.supabase.co/rest/v1/rpc/<function>
apikey: <publishable key>
Authorization: Bearer <the signed-in Admin's access token>
Content-Type: application/json
{ "p_...": ... }          (the arguments below; {} when there are none)
```

The app sends these with `supabase.rpc(...)`. Every function checks, on the
server, that the caller is the active Admin with an open 15-minute session
(section 5). Hiding a button is never the only protection: an officer or a
Reporting User calling them gets `42501`.

| Function (POST /rest/v1/rpc/…) | Body | Returns | Screen |
|---|---|---|---|
| `admin_account` | `{}` | `{name, email}` | Account (4.42) |
| `admin_dashboard` | `{}` | `{name, email, pending_screenings, authorized_officers, active_users, suspended_users, oldest}`; `oldest` is the report waiting longest (`screening_id, report_id, reference_no, title, category, city, officer_name, screened_at`) or `null` | Dashboard (4.23–4.25) |
| `admin_second_screening_queue` | `{}` | array of the same report objects, oldest first, all NCR cities | Second Screening (4.26, 4.27) |
| `admin_screening_details` | `{"p_screening_id": uuid}` | the report object plus `status, description, incident_at, checks` (5 booleans), `reporter_name, reporter_city` (no contact details) and `evidence` (`evidence_id, file_name, file_type, file_size_bytes, storage_key, uploaded_at`) | Screening Details (4.28) |
| `admin_decide_screening` | `{"p_screening_id": uuid, "p_decision": "approved" \| "returned", "p_reason": text, "p_note": text}` | the report object plus `decision, status, reporter_name` | Approve (4.31, 4.33) / Return (4.32) |
| `admin_user_list` | `{}` | array of `{user_id, role, name, email, contact_number, city, status, joined_at, reports_filed, suspension_reason, suspended_at}`; Reporting Users and officers only | User Management (4.34–4.36) |
| `admin_suspend_account` | `{"p_user_id": uuid, "p_reason": text, "p_details": text or null}` | the updated account | Suspend (4.37) |
| `admin_reactivate_account` | `{"p_user_id": uuid}` | the updated account | Reactivate (4.38) |
| `admin_officer_list` | `{}` | array of `{user_id, name, email, contact_number, city, status}` | Officer Accounts (4.39) |
| `admin_add_officer` | `{"p_full_name", "p_email", "p_contact_number", "p_city"}` | the new officer | Add Officer (4.40, 4.41) |

Errors (PostgREST answers HTTP 4xx with `{"code": ..., "message": ...}`):

| Code | Meaning | The app shows |
|---|---|---|
| `42501` | not signed in, suspended, or not the Admin | Session expired (4.43) |
| `28000` | the 15-minute session ended | Session expired (4.43) |
| `P0002` | the report was already decided, or the account cannot be managed here (an Admin) | the message; the screen closes |
| `23505` | Add Officer: "This email is already registered. Use another email." | under the email field |
| `23514` | a rule: "Choose a reason", "Write a note to the officer", "Add details for this reason", "Choose a city within NCR", "Mobile number must be exactly 11 digits", "The account is already suspended", … | the message |

What each one saves:

* **Approve as Verified** adds a `second_screenings` row (`approved`). Its
  trigger makes the report Verified, adds the timeline event and notifies
  the Reporting User (`status_verified`) and the officer
  (`final_review_complete`).
* **Return to Officer** adds a `second_screenings` row (`returned`, reason
  and note). The report stays Under Review and leaves the list; the officer
  is notified with the reason (`returned_to_officer`) and the note is kept
  for the officer's screens. Only reports with all five checks can be
  decided, each once.
* **Suspend Account** adds an `account_status_changes` row (reason
  required; details required only for "Other confirmed policy or platform
  misuse") and closes the account's open sessions, so access ends right
  away. The account's reports are kept. **Reactivate** adds an `active`
  row. Admin accounts cannot be suspended.
* **Add Officer** creates the Supabase Auth user (email confirmed, no
  password), the `users` row (role `authorized_officer`, the NCR city) and
  `personnel_profiles` (`created_by` = the Admin). The app then calls
  `auth.resetPasswordForEmail(email)`, so the officer gets the
  set-password email and finishes with the Log In page's Forgot password.
  With Supabase's built-in email (section 2) only the team's own addresses
  receive it; the account is created either way.
* **Evidence**: the app asks Storage for a 5-minute link,
  `storage.from('evidence').createSignedUrl(storage_key, 300)`. The
  `evidence_open` rule (section 6) already lets the Admin open every
  report's files. A missing file shows "This file can't be opened" (4.30).

To try Second Screening with the sample data, an officer must first finish
the five checks on a report Under Review. Until the officer screens use the
database, do it in **SQL Editor** (sample data only), for example for
Paolo Santos's report in Quezon City and Officer J. Reyes:

```sql
INSERT INTO first_screenings (report_id, officer_id, chk_information_reviewed,
       chk_evidence_examined, chk_details_complete, chk_incident_legitimate, chk_report_relevant)
SELECT r.report_id, o.user_id, TRUE, TRUE, TRUE, TRUE, TRUE
  FROM reports r, users o
 WHERE r.reference_no = 'ITP-2026-0006' AND r.status = 'under_review'
   AND o.email = 'j.reyes@itraceph.gov.ph';
```

## 9. Known limits (say these in the paper's Project Limitations)

* **Verification channel**: email is the only channel for registration and
  password-reset codes (`verification_codes.channel = 'email'`). Supabase Auth
  keeps those email codes in its own `auth` schema.
* The lock count is kept by the app's log-in page. Someone calling Supabase
  Auth directly (not through the app) is limited by Supabase Auth's own
  rate limits instead. As with any lockout rule, entering wrong passwords
  for someone else's email locks that account for 15 minutes.
* An email with no account locks the same way after 3 failed tries
  (`unregistered_login_attempts`), so the Log In answers alone do not show
  which emails are registered.
* The email check tells the Create Account and Forgot Password pages
  whether an email is registered or restricted, as the paper requires;
  this also lets anyone learn whether an email has an account.
* Supabase's security advisor flags the account functions above as callable
  without signing in. That is intended: the log-in and sign-up pages need
  them before anyone is signed in. Each one does one narrow thing.
* It also flags the report and notification functions (section 6) as
  callable by signed-in people. That is intended: each one checks that the
  caller is an active Reporting User and that the report is theirs. The
  same goes for `fn_can_open_evidence_object`, `fn_evidence_object_attached`
  and `fn_is_active_reporter`, which the evidence file rules need; they
  only answer yes or no about the signed-in person or one file path.
* **Leftover uploads.** A file the user uploads but never attaches, or takes
  off a draft, stays in Storage until the app removes it; nothing deletes
  it automatically.
* **Sample evidence has no files.** The sample reports' evidence
  (`Database/07`) was recorded before files were stored, so opening it shows
  that the file cannot be opened. Evidence on new reports has its files.
* **The 15-minute session** is checked when Personal Information or a
  notification preference is saved (section 7) and by the backend API
  (section 5). The other Reporting User screens read Supabase directly and
  do not check it.
* **Earlier passwords** are refused by the app's Change Password page,
  which asks `account_password_used_before` first. Someone changing the
  password through Supabase Auth directly, outside the app, is not stopped
  by that check.
* The security advisor also flags the three Profile and Settings functions
  as callable by signed-in people. That is intended: each one acts only on
  the signed-in person's own account. The `admin_*` functions are flagged
  the same way; each one refuses anyone but the active Admin.
* **Officer set-password email.** Add Officer uses Supabase Auth's
  password-recovery email, so its wording is the Reset Password template's
  (section 2). Change that template's text, or set up the team's own SMTP,
  before real officers are added.

## 10. Changing the database

* Add a new file to `migrations/` (`YYYYMMDDHHMMSS_name.sql`), test it
  locally, then apply it to the project.
* New tables: turn on Row Level Security and add the access rules.
* New functions: declare `SET search_path = public`, and `GRANT EXECUTE`
  only to the roles that need it (nothing is granted by default).

The live project was set up from these files through the Supabase
connector, in parts named `itraceph_01_tables` … `itraceph_14_admin_screens`.
The `COMMENT ON` descriptions in `Database/02`–`06` were left out of the
live project to keep the uploads small; they change no behaviour. Do not
run `supabase db push` against the live project without first marking
these files as applied (`supabase migration repair`).

`migrations/20261206140000_itraceph_schema.sql` is generated from
`Database/02`–`06` by `build_schema_migration.sh`; edit those files, not
the generated one.

## 11. Tests

```sh
sudo -u postgres bash supabase/tests/run_local.sh
```

Needs a local PostgreSQL 16+. It builds a throw-away database with a small
stand-in for Supabase's `auth` schema and roles (`tests/00_local_supabase_stub.sql`,
never run on Supabase), applies every migration and runs the checks:
`10_slot1_accounts_test.sql` (52 checks), `20_personnel_setup_test.sql`
(11 checks), `30_backend_sessions_test.sql` (10 checks),
`40_reporting_user_reports_test.sql` (34 checks),
`50_evidence_storage_test.sql` (18 checks),
`60_reporting_user_profile_test.sql` (22 checks) and
`70_admin_screens_test.sql` (23 checks). The stand-in also has a small
copy of Supabase Storage's tables (`storage.buckets`, `storage.objects`).
