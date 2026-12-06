# iTracePH database (PostgreSQL 16)

## Why PostgreSQL
The project documents do not name a DBMS (the Final Paper's Technology Stack section is still empty). PostgreSQL was chosen because the
rules in the paper need features it has built in: CHECK constraints with regular expressions (ITP-YYYY-NNNN, 11-digit numbers),
partial unique indexes (only one valid OTP, one open information request, one Original report per case), triggers (status flow,
append-only history and audit), UUID keys and time-zone-aware timestamps. It is free, runs on Windows, macOS and Linux, and is also
the engine behind hosted services such as Supabase if the team wants a cloud backend for the APK. If the team has already chosen
another DBMS, tell the database owner: the design (tables, keys, rules) carries over, but the scripts would need porting.

## Files
| File | Purpose |
|---|---|
| 01_create_database.sql | Creates the `itraceph` database |
| 02_schema.sql | 31 tables with primary keys, foreign keys, UNIQUE/CHECK/NOT NULL rules and a description on every table and column |
| 03_functions_triggers.sql | Number generators (ITP-, INC-, CASE-) and the business rules (status flow, screenings, evidence lock, history, notifications, audit) |
| 04_indexes.sql | Indexes for lists, searches and joins, plus 3 partial UNIQUE indexes that enforce rules |
| 05_views.sql | 11 read-only views for computed screens (dashboard counts, queues, suggestions, limited view) |
| 06_seed_reference.sql | Lookup data: 17 NCR cities/municipality, 11 categories, 6 rejection reasons, 4 authorities and their mapping, 5 safety tips |
| 07_seed_sample.sql | Fictional test data created through the real workflow (example.com emails, placeholder hashes) |
| 08_verification_tests.sql | 80 automatic tests (structure, rules, workflows); every test is rolled back |
| 10_migration_2026_12_06.sql | Migration for a database built before Dec 6, 2026: new report form fields, generated title, Limited Report View, evidence switch rule. Keeps existing data |
| 11_authority_contacts_2026_12_07.sql | Adds the official contact details of the four reporting authorities to a database built before Dec 7, 2026. Safe to run again |
| 09_sample_queries.sql | Inspection queries and the queries behind the main screens |
| itraceph_full_dump.sql | Full dump of the current database after the Dec 6 migration (schema + data) |
| run_all.sh | Builds everything from scratch and runs the tests |

## Set up
1. Install PostgreSQL 16 (https://www.postgresql.org/download/). Note the password you give the `postgres` user.
2. Open a terminal in this folder.
3. Either run the scripts in order:
   ```
   psql -U postgres -f 01_create_database.sql
   psql -U postgres -d itraceph -f 02_schema.sql
   psql -U postgres -d itraceph -f 03_functions_triggers.sql
   psql -U postgres -d itraceph -f 04_indexes.sql
   psql -U postgres -d itraceph -f 05_views.sql
   psql -U postgres -d itraceph -f 06_seed_reference.sql
   psql -U postgres -d itraceph -f 07_seed_sample.sql      (optional: test data)
   psql -U postgres -d itraceph -f 08_verification_tests.sql (expect 80 passed, 0 failed)
   ```
   or, on macOS/Linux, `./run_all.sh`; or restore the ready database: `createdb -U postgres itraceph && psql -U postgres -d itraceph -f itraceph_full_dump.sql`.
4. pgAdmin users: create the database with Query Tool on `postgres`, then open each file in Query Tool connected to `itraceph` and run it.
   (Files 07, 08 and 09 contain psql commands, the lines that start with a backslash; delete those lines before running them in pgAdmin.)
5. For production, skip 07 and create the first Admin account by hand.

## Updating a database built before Dec 6, 2026
A database built from the earlier scripts keeps its data. Update it in place instead of rebuilding:
1. Back up first: `pg_dump -U postgres -d itraceph -Fc -f itraceph_before_dec6.dump`
   (to restore: `pg_restore -U postgres -d itraceph --clean itraceph_before_dec6.dump`).
2. Run the migration once: `psql -U postgres -d itraceph -v ON_ERROR_STOP=1 -f 10_migration_2026_12_06.sql`.
   It runs in one transaction and refuses to run twice.
3. Run `08_verification_tests.sql` (expect 80 passed, 0 failed).

What the migration changes: three new optional report columns (`platform_other_text`, `suspect_link`, `amount_lost`);
the platform must be Facebook, Facebook Marketplace, GCash, Telegram, SMS or Other (earlier values outside the list become Other,
with the old text kept in `platform_other_text`); the title is generated from the description (drafts are updated; submitted reports
keep the title they were submitted with, because a submitted report cannot be edited); the Limited Report View shows the team's fields;
evidence switches exist only for officers of the report's city. A database built from today's 01-07 scripts already has all of this.

The official contact details of the four reporting authorities were added on Dec 7, 2026. For a database built before then, run
`psql -U postgres -d itraceph -v ON_ERROR_STOP=1 -f 11_authority_contacts_2026_12_07.sql` (safe to run again).

## Connecting from the backend
Use a connection string such as `postgresql://<app_user>:<password>@<host>:5432/itraceph`. Keep the real user name, password
and host in environment variables or a secrets file, never in the code or the repository. Create a dedicated app role instead of
using `postgres`, for example:
```
CREATE ROLE itraceph_app LOGIN PASSWORD '<set-a-strong-password>';
GRANT CONNECT ON DATABASE itraceph TO itraceph_app;
GRANT USAGE ON SCHEMA public TO itraceph_app;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO itraceph_app;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO itraceph_app;
```

In every request transaction, tell the database who is acting so the history rows record the right person:
`SET LOCAL app.user_id = '<uuid of the signed-in account>';`

## What the backend still does
The database stores and protects the data. The app/backend still: hashes passwords (and checks the password rules before hashing),
generates and sends OTP codes and emails/SMS, sends push and email notifications for users who turned them on, stores evidence
files in file storage (the database keeps only the storage key), shows the standard outcome message when none was written, shows the form's helper texts (such as "Adding a contact number helps find related reports."),
and runs a scheduled job for "Response period ended" and "Possible connection found" notifications.
