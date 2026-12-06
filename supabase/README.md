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
(`DemoAccountService`), which is what `flutter test` uses.

## 2. Supabase Auth settings (Dashboard, once)

These cannot be set from SQL; set them in the Dashboard.

1. **Authentication → Sign In / Providers → Email**
   * Email provider on, **Confirm email** on (never turn it off).
   * **Email OTP Expiration**: `300` seconds (5 minutes, as the paper says).
   * **Email OTP Length**: `6`.
2. **Authentication → Emails → Templates**: the app asks for a 6-digit
   code, so the emails must show it. In **Confirm signup** and
   **Reset Password**, put `{{ .Token }}` in the message, for example
   `<p>Your iTracePH code is <strong>{{ .Token }}</strong>. It expires in 5 minutes.</p>`.
3. **Authentication → Emails → SMTP Settings**: until a custom SMTP server
   is set, Supabase only emails the organization's team members, and only a
   few emails per hour. For a demo with other people's emails, set up a
   sending service (for example Resend or Brevo) and enter its SMTP host,
   port, user and password there. Then raise the email limit in
   **Authentication → Rate Limits** if needed. Resend is allowed once every
   60 seconds per address.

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
| 3 wrong passwords → 15-minute lock; checked before the password | `account_sign_in_check`, `account_record_failed_sign_in`, `account_record_sign_in` |
| Suspended accounts refused | `account_record_sign_in`, and `fn_account_usable()` in every access rule |
| Role decides the dashboard | `users.role`, returned by `account_record_sign_in`. Set when the account is created (Create Account → Reporting User; the Admin → officers), never read from the email's text |
| The signed-in person's own name, initials and email on their screens | `account_record_sign_in` also returns the name (first name + surname, or the full name the Admin entered), email and city; the app makes the initials (Abby Chu → AC) |
| Guests read cities, categories, safety tips, published scam alerts | access rules (RLS) and `public_scam_alerts()` |
| A signed-in person reads only their own account, never the password hash | RLS + column privileges |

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

## 6. Known limits (say these in the paper's Project Limitations)

* **SMS codes** are not available: the project has no SMS provider. The app
  hides the "send by SMS" option when the backend cannot send SMS.
  `verification_codes` stays in the schema for that.
* `verification_codes` is not used for email codes: Supabase Auth keeps
  them in its own `auth` schema.
* The lock count is kept by the app's log-in page. Someone calling Supabase
  Auth directly (not through the app) is limited by Supabase Auth's own
  rate limits instead. As with any lockout rule, entering wrong passwords
  for someone else's email locks that account for 15 minutes.
* The email check tells the Create Account and Forgot Password pages
  whether an email is registered or restricted, as the paper requires;
  this also lets anyone learn whether an email has an account.
* Supabase's security advisor flags the account functions above as callable
  without signing in. That is intended: the log-in and sign-up pages need
  them before anyone is signed in. Each one does one narrow thing.

## 7. Changing the database

* Add a new file to `migrations/` (`YYYYMMDDHHMMSS_name.sql`), test it
  locally, then apply it to the project.
* New tables: turn on Row Level Security and add the access rules.
* New functions: declare `SET search_path = public`, and `GRANT EXECUTE`
  only to the roles that need it (nothing is granted by default).

The live project was set up from these files through the Supabase
connector, in parts named `itraceph_01_tables` … `itraceph_10_authority_contacts`.
The `COMMENT ON` descriptions in `Database/02`–`06` were left out of the
live project to keep the uploads small; they change no behaviour. Do not
run `supabase db push` against the live project without first marking
these files as applied (`supabase migration repair`).

`migrations/20261206140000_itraceph_schema.sql` is generated from
`Database/02`–`06` by `build_schema_migration.sh`; edit those files, not
the generated one.

## 8. Tests

```sh
sudo -u postgres bash supabase/tests/run_local.sh
```

Needs a local PostgreSQL 16+. It builds a throw-away database with a small
stand-in for Supabase's `auth` schema and roles (`tests/00_local_supabase_stub.sql`,
never run on Supabase), applies every migration and runs the checks:
`10_slot1_accounts_test.sql` (49 checks), `20_personnel_setup_test.sql`
(11 checks) and `30_backend_sessions_test.sql` (10 checks).
