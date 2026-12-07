# iTracePH Slot 5 backend

Express API for the Authorized Officer side (Incident Management). MVC: `routes` -> `controllers` -> `models` (SQL); JSON is the view.
Stateless: each request sends `Authorization: Bearer <token>`; the token's SHA-256 hash is checked against `user_sessions` (15-minute expiry). Login belongs to Slot 1.
The database triggers enforce the status rules; the API maps their refusals to clean 4xx JSON (`action_not_allowed`, `invalid_input`, `conflict`).

## Run (on your Mac)
1. Database running (local: port 5433, db `itraceph`).
2. `cd backend && cp .env.example .env` and set the connection values (`.env` is git-ignored; never commit it).
3. `npm install && npm start`  (`npm test` runs the tests; they roll back, nothing is left in the database)
4. `curl localhost:3000/health`

## Try it with curl (dev session)
```
psql -p 5433 -d itraceph -f backend/dev/create_test_session.sql     # token: dev-officer-token, officer J. Reyes (Quezon City)
TOKEN=dev-officer-token
curl -H "Authorization: Bearer $TOKEN" localhost:3000/api/slot5/me
curl -H "Authorization: Bearer $TOKEN" "localhost:3000/api/slot5/reports?status=under_review"
curl -X POST -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
     -d '{"message":"Please send the payment receipt."}' localhost:3000/api/slot5/reports/<id>/request-info
```
The session lasts 15 minutes; run the script again for a fresh one. Other officer/token:
`psql ... -v email="'t.mendoza@example.com'" -v token="'my-token'" -f backend/dev/create_test_session.sql`.
Action calls change real rows, and history tables are append-only: try them on a report you can afford to change, or rebuild the DB with `Database/run_all.sh`.

## Endpoints (all under /api/slot5, all need the Bearer token)
| Method | Path | Notes |
|---|---|---|
| GET | /me, /dashboard | |
| GET | /reports?status=&q= | own city only |
| GET | /reports/:id | 403 `access_blocked` for another city |
| POST | /reports/:id/start-review | Submitted -> Under Review |
| POST | /reports/:id/first-screening | body `{"checks":{information_reviewed,evidence_examined,details_complete,incident_legitimate,report_relevant}}`, all `true`; status stays Under Review until the Admin's second screening |
| POST | /reports/:id/request-info | body `{"message":"...","reason"?,"guidance"?}`; only Under Review; due in 3 days -> Needs More Information |
| POST | /reports/:id/reject | body `{"reason_id":1-6,"explanation":"..."}`; from Under Review or Needs More Information |
| POST | /reports/:id/resolve | body `{"outcome_message"?}`; only Verified; empty -> standard message |
| GET | /reports/:id/history | reporter-visible timeline (`v_status_timeline`) |
| GET | /reports/:id/evidence | file list (no file bytes); a refused attempt is logged in `audit_logs` |
| GET | /reports/:id/limited | Limited Report View, other cities, Verified/Resolved only |
| GET / PUT | /reports/:id/evidence-access | PUT body `{"changes":[{"officer_id","can_open"}]}`; the DB trigger logs each change in `audit_logs` |
| GET | /rejection-reasons | the 6 reasons |
| GET | /notifications | |
| POST | /notifications/read-all | |

## Slot 2 route (Reporting User, all under /api/reporter, Bearer token of a Reporting User)
| Method | Path | Notes |
|---|---|---|
| GET | /options | categories and cities for the form's dropdowns |
| POST | /reports | files a report; body: `category` (name) or `category_id`, `category_other_text`, `incident_at`, `description` (20-1000), `city` or `city_id`, `incident_platform`, `platform_other_text`, `suspect_name`, `suspect_contact_number`, `ewallet_provider`, `suspect_link`, `amount_lost`, `evidence_note`, `evidence: [{file_name,file_type,file_size_bytes}]` (max 5, PNG/JPG/PDF, up to 10 MB). Returns 201 with reference_no and title; the city's officers see it right away |

Dev token: `psql -p 5433 -d itraceph -f backend/dev/create_reporter_session.sql` (token `dev-reporter-token`, paolo.santos@example.com).
New-report files (Slot 2) are saved with a `pending-upload/...` storage key. Evidence added after a request (`POST /reports/:id/evidence-response`, Slot 3) is uploaded by the app to the Supabase bucket `evidence` first; each item in `files` must carry `storage_key` (`<reporter id>/<timestamp>.<ext>`, in the reporter's own folder, extension matching `file_type`) and is stored as sent, otherwise 400 `invalid_evidence`.

Not done here: file storage (the API lists evidence metadata only), the Admin's second screening (Slot 1/Admin side).

## Evidence files (Slot 2 report form, `/api/slot2`)
Uploaded files go to the private Supabase Storage bucket `evidence`, in `<reporter id>/<report id>/<file>`, when the server has these two values in its environment (Render: Environment; laptop: `backend/.env`):

| Name | Value |
|---|---|
| `SUPABASE_URL` | `https://<project-ref>.supabase.co` |
| `SUPABASE_SERVICE_KEY` | Supabase → Project Settings → API Keys → the **secret** (or legacy service_role) key |

The secret key bypasses the database's access rules, so it lives only on the server. Never put it in the app, in `env/supabase.json`, in the repository or in a chat.
Without the two values the files are written to `backend/storage/` (fine on a laptop; a hosted server loses that folder on every restart).

## Demo data
The seeded Quezon City reports are all past Submitted. To demo Start Review, run once after a fresh DB build:
`PGPORT=5433 psql -d itraceph -f backend/dev/add_submitted_reports.sql`
