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
| 08_verification_tests.sql | 68 automatic tests (structure, rules, workflows); every test is rolled back |
| 09_sample_queries.sql | Inspection queries and the queries behind the main screens |
| itraceph_full_dump.sql | Full dump of the built and tested database (schema + data) |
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
   psql -U postgres -d itraceph -f 08_verification_tests.sql (expect 68 passed, 0 failed)
   ```
   or, on macOS/Linux, `./run_all.sh`; or restore the ready database: `createdb -U postgres itraceph && psql -U postgres -d itraceph -f itraceph_full_dump.sql`.
4. pgAdmin users: create the database with Query Tool on `postgres`, then open each file in Query Tool connected to `itraceph` and run it.
   (Files 07, 08 and 09 contain psql commands, the lines that start with a backslash; delete those lines before running them in pgAdmin.)
5. For production, skip 07 and create the first Admin account by hand.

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
files in file storage (the database keeps only the storage key), shows the standard outcome message when none was written,
and runs a scheduled job for "Response period ended" and "Possible connection found" notifications.
