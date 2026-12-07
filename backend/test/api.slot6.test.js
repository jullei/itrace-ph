// Slot 6 API tests. Run with: npm test   (needs the local itraceph database from .env, built with Database/run_all.sh).
// Every test runs inside one transaction that is rolled back at the end, so no data is left behind.
const { test, before, after } = require('node:test');
const assert = require('node:assert/strict');
const crypto = require('node:crypto');
const { pool, useTestClient } = require('../src/config/db');
const app = require('../src/app');

// Seeded accounts and reports (Database/07_seed_sample.sql)
const REYES = '00000000-0000-0000-0000-0000000000f1';   // officer, Quezon City
const MAKATI = '00000000-0000-0000-0000-0000000000f3';  // officer, Makati City
const ADMIN = '00000000-0000-0000-0000-00000000ad01';
const R1 = '00000000-0000-0000-0000-0000000000b1';      // Quezon City, Under Review, in the case with R2
const R2 = '00000000-0000-0000-0000-0000000000b2';      // Quezon City, Verified, original of the case
const R7 = '00000000-0000-0000-0000-0000000000b7';      // Makati City, Verified, same contact number
const CASE1 = '00000000-0000-0000-0000-0000000000c1';

const sha = (t) => crypto.createHash('sha256').update(t).digest('hex');
let client, server, base;
const refOf = async (id) => (await client.query('SELECT reference_no FROM reports WHERE report_id=$1', [id])).rows[0].reference_no;

async function addSession(token, userId) {
  await client.query(
    `INSERT INTO user_sessions (user_id, token_hash, created_at, expires_at)
     VALUES ($1, $2, now(), now() + INTERVAL '15 minutes')`, [userId, sha(token)]);
}
async function call(method, path, token, payload) {
  const res = await fetch(base + '/api/slot6' + path, {
    method,
    headers: { ...(token ? { Authorization: `Bearer ${token}` } : {}), 'Content-Type': 'application/json' },
    body: payload ? JSON.stringify(payload) : undefined,
  });
  return { status: res.status, json: await res.json() };
}
// A new Verified report in the officer's city, built through the same steps as the seed data.
async function makeVerified(contact, officerId = REYES) {
  const { rows } = await client.query(
    `INSERT INTO reports (reporter_id, category_id, incident_at, description, city_id, incident_platform,
                          suspect_contact_number, status)
     SELECT '00000000-0000-0000-0000-0000000000a2',
            (SELECT category_id FROM incident_categories WHERE NOT requires_specification LIMIT 1),
            now() - INTERVAL '1 day', 'Slot 6 API test report with enough text.', u.city_id, 'SMS', $1, 'submitted'
       FROM users u WHERE u.user_id = $2 RETURNING report_id, reference_no`, [contact, officerId]);
  const id = rows[0].report_id;
  await client.query("SELECT set_config('app.user_id', $1, true)", [officerId]);
  await client.query("UPDATE reports SET status = 'under_review' WHERE report_id = $1", [id]);
  await client.query(
    `INSERT INTO first_screenings (report_id, officer_id, chk_information_reviewed, chk_evidence_examined,
       chk_details_complete, chk_incident_legitimate, chk_report_relevant) VALUES ($1, $2, TRUE, TRUE, TRUE, TRUE, TRUE)`,
    [id, officerId]);
  await client.query(
    `INSERT INTO second_screenings (screening_id, admin_id, decision)
     SELECT screening_id, $2, 'approved' FROM first_screenings WHERE report_id = $1`, [id, ADMIN]);
  return rows[0].reference_no;
}

before(async () => {
  client = await pool.connect();
  await client.query('BEGIN');
  useTestClient(client);
  await addSession('s6-reyes', REYES);
  await addSession('s6-makati', MAKATI);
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

test('every Slot 6 route needs a session', async () => {
  assert.equal((await call('GET', '/search?q=x')).status, 401);
  assert.equal((await call('GET', '/incident-records', 'wrong')).status, 401);
});

test('Related Incidents: other-city match is limited (no title); same-case report is left out', async () => {
  const r = await call('GET', `/reports/${await refOf(R1)}/related`, 's6-reyes');
  assert.equal(r.status, 200);
  const refs = r.json.suggestions.map((s) => s.reference_no);
  assert.ok(refs.includes(await refOf(R7)), 'Makati report is suggested');
  assert.ok(!refs.includes(await refOf(R2)), 'already in the same case');
  const r7 = await refOf(R7);
  const makati = r.json.suggestions.find((s) => s.reference_no === r7);
  assert.equal(makati.same_city, false);
  assert.equal(makati.title, null);
});

test('an officer of another city is refused, and the attempt is written to the audit trail', async () => {
  const before = (await client.query("SELECT count(*)::int n FROM audit_logs WHERE action='access_blocked' AND report_id=$1", [R1])).rows[0].n;
  const r = await call('GET', `/reports/${await refOf(R1)}/related`, 's6-makati');
  assert.equal(r.status, 403);
  assert.equal(r.json.error, 'access_blocked');
  const after = (await client.query("SELECT count(*)::int n FROM audit_logs WHERE action='access_blocked' AND report_id=$1", [R1])).rows[0].n;
  assert.equal(after, before + 1);
});

test('Search across cities: full view for own city, limited for others; empty and no-result cases', async () => {
  assert.equal((await call('GET', '/search?q=', 's6-reyes')).status, 400);
  const hit = await call('GET', '/search?q=' + encodeURIComponent('0917 555 0198'), 's6-reyes');
  assert.equal(hit.status, 200);
  const [ref2, ref7] = [await refOf(R2), await refOf(R7)];
  const own = hit.json.results.find((x) => x.reference_no === ref2);
  const other = hit.json.results.find((x) => x.reference_no === ref7);
  assert.equal(own.same_city, true);
  assert.ok(own.title);
  assert.equal(other.same_city, false);
  assert.equal(other.title, null);
  const none = await call('GET', '/search?q=' + encodeURIComponent('0999 000 1111'), 's6-reyes');
  assert.equal(none.json.count, 0);

  // A reference number finds the report, in All and in its own field, and says why.
  for (const field of ['all', 'reference']) {
    const byRef = await call('GET', `/search?field=${field}&q=` + encodeURIComponent(ref2), 's6-reyes');
    assert.equal(byRef.status, 200);
    const found = byRef.json.results.find((x) => x.reference_no === ref2);
    assert.ok(found, `reference search (${field}) finds the report`);
    assert.equal(found.matched, 'reference number');
  }
  // Another field does not look at the reference.
  const wrongField = await call('GET', '/search?field=suspect&q=' + encodeURIComponent(ref2), 's6-reyes');
  assert.equal(wrongField.json.count, 0);
});

test('Compare and Link: other city cannot be linked; already-linked pair says so', async () => {
  const [a, b, x] = [await refOf(R1), await refOf(R2), await refOf(R7)];
  const other = await call('GET', `/reports/${a}/compare/${x}`, 's6-reyes');
  assert.equal(other.status, 200);
  assert.equal(other.json.link.state, 'unavailable');
  assert.equal(other.json.suggested.reporter, null);
  assert.equal(other.json.basis.value, '09175550198');
  const link = await call('POST', '/links', 's6-reyes', { source: a, match: x });
  assert.equal(link.status, 403);
  assert.equal(link.json.error, 'link_unavailable');

  const same = await call('GET', `/reports/${a}/compare/${b}`, 's6-reyes');
  assert.equal(same.json.link.state, 'already_linked');
  assert.equal((await call('POST', '/links', 's6-reyes', { source: a, match: b })).status, 409);
});

test('Dismiss needs a reason (spaces rejected); Undo restores the suggestion; both are audited', async () => {
  const [a, x] = [await refOf(R1), await refOf(R7)];
  assert.equal((await call('POST', '/dismissals', 's6-reyes', { source: a, match: x, reason: '   ' })).status, 400);
  const d = await call('POST', '/dismissals', 's6-reyes', { source: a, match: x, reason: 'Legitimate courier number.' });
  assert.equal(d.status, 201);
  assert.equal(d.json.remaining, 0);
  const gone = await call('GET', `/reports/${a}/related`, 's6-reyes');
  assert.equal(gone.json.suggestions.length, 0);
  assert.equal((await call('POST', '/dismissals', 's6-reyes', { source: a, match: x, reason: 'again' })).status, 409);
  const u = await call('POST', '/dismissals/undo', 's6-reyes', { source: a, match: x });
  assert.equal(u.status, 200);
  assert.equal(u.json.remaining, 1);
  assert.equal((await call('POST', '/dismissals/undo', 's6-reyes', { source: a, match: x })).status, 404);
  const log = (await client.query(
    "SELECT action FROM audit_logs WHERE report_id=$1 AND action IN ('suggestion_dismissed','suggestion_restored') ORDER BY log_id DESC LIMIT 2", [R1])).rows;
  assert.deepEqual(log.map((l) => l.action), ['suggestion_restored', 'suggestion_dismissed']);
});

test('Link creates a case, then Add report puts another Verified report in it', async () => {
  const x = await makeVerified('09170000001');
  const y = await makeVerified('09170000001');
  const link = await call('POST', '/links', 's6-reyes', { source: x, match: y });
  assert.equal(link.status, 201);
  assert.equal(link.json.created, true);
  const caseNo = link.json.case_no;
  const c = await call('GET', `/cases/${caseNo}`, 's6-reyes');
  assert.equal(c.json.report_count, 2);
  assert.equal(c.json.reports.filter((r) => r.is_original).length, 1);
  assert.ok(c.json.assignees.includes('J. Reyes'));
  assert.equal(c.json.shared.contact_number, '09170000001');

  const z = await makeVerified('09170000009');
  const el = await call('GET', `/cases/${caseNo}/eligible?q=${z}`, 's6-reyes');
  assert.equal(el.json.reports[0].state, 'add');
  const add = await call('POST', `/cases/${caseNo}/reports`, 's6-reyes', { reference_no: z });
  assert.equal(add.status, 201);
  assert.equal(add.json.report_count, 3);
  assert.equal((await call('POST', `/cases/${caseNo}/reports`, 's6-reyes', { reference_no: z })).status, 409);
});

test('Case Details: an officer with no report and no assignment in the case is refused', async () => {
  const no = (await client.query('SELECT case_no FROM cases WHERE case_id=$1', [CASE1])).rows[0].case_no;
  assert.equal((await call('GET', `/cases/${no}`, 's6-reyes')).status, 200);
  assert.equal((await call('GET', `/cases/${no}`, 's6-makati')).status, 403);
});

test('Access Log: filters, plain-language lines, own city only', async () => {
  const ref = await refOf(R2);
  const all = await call('GET', `/reports/${ref}/access-log`, 's6-reyes');
  assert.equal(all.status, 200);
  assert.ok(all.json.entries.some((e) => e.kind === 'opened' && /opened screenshot-1\.png/.test(e.message)));
  const blocked = await call('GET', `/reports/${ref}/access-log?filter=blocked`, 's6-reyes');
  assert.ok(blocked.json.entries.every((e) => e.kind === 'blocked'));
  assert.equal((await call('GET', `/reports/${ref}/access-log`, 's6-makati')).status, 403);
});

test('Incident Records: own city only, filter by status, details by INC number', async () => {
  const list = await call('GET', '/incident-records', 's6-reyes');
  assert.equal(list.status, 200);
  const rec = list.json.records.find((r) => r.status === 'verified');
  assert.ok(rec.incident_no.startsWith('INC-'));
  assert.ok(list.json.records.every((r) => r.status === 'verified' || r.status === 'resolved')); // never rejected
  const resolved = await call('GET', '/incident-records?filter=resolved', 's6-reyes');
  assert.ok(resolved.json.records.every((r) => r.status === 'resolved'));
  assert.equal((await call('GET', `/incident-records/${rec.incident_no}`, 's6-reyes')).status, 200);
  assert.equal((await call('GET', `/incident-records/${rec.incident_no}`, 's6-makati')).status, 404);
});

test('Report Access: full view in own city, limited view elsewhere, nothing for other statuses', async () => {
  const own = await call('GET', `/reports/${await refOf(R2)}/view`, 's6-reyes');
  assert.equal(own.status, 200);
  assert.equal(own.json.scope, 'full');
  assert.ok('reporter_name' in own.json.report);

  const other = await call('GET', `/reports/${await refOf(R7)}/view`, 's6-reyes');
  assert.equal(other.status, 200);
  assert.equal(other.json.scope, 'limited');
  assert.equal(other.json.report.reporter_name, undefined);
  assert.equal(other.json.report.reporter_phone, undefined);
  assert.deepEqual(other.json.evidence, []);

  // R1 is Under Review in Quezon City: Makati may not see that it exists.
  assert.equal((await call('GET', `/reports/${await refOf(R1)}/view`, 's6-makati')).status, 404);
  assert.equal((await call('GET', '/reports/not-a-ref/view', 's6-reyes')).status, 400);
});
