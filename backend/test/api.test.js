// Run with: npm test   (needs the local itraceph database from .env).
// Every test runs inside one transaction that is rolled back at the end, so no data is left behind.
const { test, before, after } = require('node:test');
const assert = require('node:assert/strict');
const crypto = require('node:crypto');
const { pool, useTestClient } = require('../src/config/db');
const app = require('../src/app');

const OFFICER_EMAIL = 'j.reyes@example.com'; // Quezon City
const sha = (t) => crypto.createHash('sha256').update(t).digest('hex');
let client, server, base;

async function addSession(token, email, { ageMinutes = 0, ended = false } = {}) {
  await client.query(
    `INSERT INTO user_sessions (user_id, token_hash, created_at, expires_at, ended_at)
     SELECT user_id, $2, now() - make_interval(mins => $3), now() - make_interval(mins => $3) + INTERVAL '15 minutes',
            CASE WHEN $4 THEN now() ELSE NULL END
       FROM users WHERE email = $1`,
    [email, sha(token), ageMinutes, ended]
  );
}
async function call(method, path, token, payload) {
  const res = await fetch(base + '/api/slot5' + path, {
    method,
    headers: { ...(token ? { Authorization: `Bearer ${token}` } : {}), 'Content-Type': 'application/json' },
    body: payload ? JSON.stringify(payload) : undefined,
  });
  return { status: res.status, json: await res.json() };
}
async function newSubmittedReport() {
  const { rows } = await client.query(
    `INSERT INTO reports (reporter_id, category_id, incident_at, description, city_id, incident_platform, status)
     SELECT (SELECT user_id FROM users WHERE role = 'reporting_user' LIMIT 1),
            (SELECT category_id FROM incident_categories WHERE NOT requires_specification LIMIT 1),
            now() - INTERVAL '1 day', 'Test report for the Slot 5 API tests.', 14, 'SMS', 'submitted'
     RETURNING report_id`
  );
  return rows[0].report_id;
}
const status = async (id) => (await client.query('SELECT status FROM reports WHERE report_id = $1', [id])).rows[0].status;

before(async () => {
  client = await pool.connect();
  await client.query('BEGIN');
  useTestClient(client);
  await addSession('t-good', OFFICER_EMAIL);
  server = app.listen(0);
  base = `http://localhost:${server.address().port}`;
});
after(async () => {
  server.close();
  useTestClient(null);
  await client.query('ROLLBACK');
  client.release();
  await pool.end();
});

test('session check: missing, unknown, expired, ended and non-officer tokens are refused', async () => {
  assert.equal((await call('GET', '/me')).status, 401);
  assert.equal((await call('GET', '/me', 'nope')).status, 401);
  await addSession('t-old', OFFICER_EMAIL, { ageMinutes: 60 });
  assert.equal((await call('GET', '/me', 't-old')).json.error, 'session_expired');
  await addSession('t-ended', OFFICER_EMAIL, { ended: true });
  assert.equal((await call('GET', '/me', 't-ended')).status, 401);
  await addSession('t-reporter', 'ana.cruz@example.com');
  const r = await call('GET', '/me', 't-reporter');
  assert.equal(r.status, 403);
  assert.equal(r.json.error, 'not_an_officer');
});

test('session check: a valid token loads the officer', async () => {
  const r = await call('GET', '/me', 't-good');
  assert.equal(r.status, 200);
  assert.equal(r.json.officer.cityId, 14);
});

test('action flow: start review, first screening, request info, reject; rules come from the database', async () => {
  const id = await newSubmittedReport();
  const T = 't-good';

  // Cannot screen or reject-before-review rules: screening needs Under Review.
  const early = await call('POST', `/reports/${id}/first-screening`, T,
    { checks: { information_reviewed: true, evidence_examined: true, details_complete: true, incident_legitimate: true, report_relevant: true } });
  assert.equal(early.status, 409);

  assert.equal((await call('POST', `/reports/${id}/start-review`, T)).status, 200);
  assert.equal(await status(id), 'under_review');
  assert.equal((await call('POST', `/reports/${id}/start-review`, T)).status, 409); // already started

  // All 5 checks are required.
  const partial = await call('POST', `/reports/${id}/first-screening`, T, { checks: { information_reviewed: true } });
  assert.equal(partial.status, 400);
  assert.equal(partial.json.error, 'checks_incomplete');

  // Request info needs a message.
  assert.equal((await call('POST', `/reports/${id}/request-info`, T, {})).status, 400);
  const ask = await call('POST', `/reports/${id}/request-info`, T, { message: 'Please send the payment receipt.' });
  assert.equal(ask.status, 201);
  assert.equal(ask.json.status, 'needs_more_information');
  assert.equal(await status(id), 'needs_more_information');
  assert.equal((await call('POST', `/reports/${id}/request-info`, T, { message: 'Again' })).status, 409); // only under_review

  // Reject needs a valid reason and an explanation.
  assert.equal((await call('POST', `/reports/${id}/reject`, T, { reason_id: 1 })).status, 400);
  assert.equal((await call('POST', `/reports/${id}/reject`, T, { reason_id: 999, explanation: 'x' })).status, 400);
  assert.equal(await status(id), 'needs_more_information'); // failed attempts changed nothing
  const rej = await call('POST', `/reports/${id}/reject`, T, { reason_id: 2, explanation: 'No proof was sent.' });
  assert.equal(rej.status, 201);
  assert.equal(await status(id), 'rejected');

  // The reporter's timeline shows each step.
  const h = await call('GET', `/reports/${id}/history`, T);
  assert.deepEqual(h.json.events.map((e) => e.event_type), ['submitted', 'review_started', 'info_requested', 'rejected']);
});

test('resolve works only on a Verified report and falls back to the standard message', async () => {
  const T = 't-good';
  const id = await newSubmittedReport();
  assert.equal((await call('POST', `/reports/${id}/resolve`, T, {})).status, 409); // not verified yet
  await call('POST', `/reports/${id}/start-review`, T);
  const all = { information_reviewed: true, evidence_examined: true, details_complete: true, incident_legitimate: true, report_relevant: true };
  await call('POST', `/reports/${id}/first-screening`, T, { checks: all });
  assert.equal((await call('POST', `/reports/${id}/resolve`, T, {})).status, 409); // still waiting for the Admin
  // The Admin's second screening belongs to another slot; do it directly in the (rolled-back) database.
  await client.query(
    `INSERT INTO second_screenings (screening_id, admin_id, decision)
     SELECT f.screening_id, (SELECT user_id FROM users WHERE role = 'admin' LIMIT 1), 'approved'
       FROM first_screenings f WHERE f.report_id = $1`, [id]);
  assert.equal(await status(id), 'verified');
  const r = await call('POST', `/reports/${id}/resolve`, T, {});
  assert.equal(r.status, 201);
  assert.equal(r.json.status, 'resolved');
  assert.equal(r.json.used_standard_message, true);
});

test('another city is blocked from actions and gets the limited view only for verified reports', async () => {
  const { rows } = await client.query("SELECT report_id FROM reports WHERE city_id = 3 AND status = 'verified' LIMIT 1");
  const id = rows[0].report_id;
  assert.equal((await call('POST', `/reports/${id}/resolve`, 't-good', {})).status, 403);
  const lim = await call('GET', `/reports/${id}/limited`, 't-good');
  assert.equal(lim.status, 200);
  assert.equal('reporter_id' in lim.json.report, false);
});

test('first screening, evidence, notifications and evidence access', async () => {
  const T = 't-good';
  const id = await newSubmittedReport();
  await call('POST', `/reports/${id}/start-review`, T);
  const all = { information_reviewed: true, evidence_examined: true, details_complete: true, incident_legitimate: true, report_relevant: true };
  const s = await call('POST', `/reports/${id}/first-screening`, T, { checks: all });
  assert.equal(s.status, 201);
  assert.equal(s.json.status, 'under_review'); // the Admin's second screening comes next
  assert.equal((await call('POST', `/reports/${id}/first-screening`, T, { checks: all })).status, 409);

  assert.equal((await call('GET', `/reports/${id}/evidence`, T)).status, 200);

  // The new-report notification reaches the officer, and read-all marks it.
  const n = await call('GET', '/notifications', T);
  assert.ok(n.json.unread_count >= 1);
  const m = await call('POST', '/notifications/read-all', T);
  assert.equal(m.json.marked_read, n.json.unread_count);
  assert.equal((await call('GET', '/notifications', T)).json.unread_count, 0);

  // Evidence access: switch another Quezon City officer off; it is saved and written to audit_logs.
  const list = (await call('GET', `/reports/${id}/evidence-access`, T)).json.officers;
  const other = list.find((o) => o.name !== 'J. Reyes');
  const put = await call('PUT', `/reports/${id}/evidence-access`, T, { changes: [{ officer_id: other.officer_id, can_open: false }] });
  assert.equal(put.status, 200);
  const audit = await client.query("SELECT 1 FROM audit_logs WHERE report_id = $1 AND action = 'access_changed'", [id]);
  assert.equal(audit.rowCount, 1);
  assert.equal((await call('PUT', `/reports/${id}/evidence-access`, T, { changes: [{ officer_id: 'x', can_open: 1 }] })).status, 400);
  // An officer of another city cannot be given a switch.
  const outsider = (await client.query("SELECT user_id FROM users WHERE email = 'r.garcia@example.com'")).rows[0].user_id;
  assert.equal((await call('PUT', `/reports/${id}/evidence-access`, T, { changes: [{ officer_id: outsider, can_open: true }] })).status, 409);
});
