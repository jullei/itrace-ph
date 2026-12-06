// Run with: npm test   (needs the local itraceph database from .env). Everything is rolled back at the end.
const { test, before, after } = require('node:test');
const assert = require('node:assert/strict');
const crypto = require('node:crypto');
const { pool, useTestClient } = require('../src/config/db');
const app = require('../src/app');

const sha = (t) => crypto.createHash('sha256').update(t).digest('hex');
let client, server, base;

async function addSession(token, email) {
  await client.query(
    `INSERT INTO user_sessions (user_id, token_hash, created_at, expires_at)
     SELECT user_id, $2, now(), now() + INTERVAL '15 minutes' FROM users WHERE email = $1`,
    [email, sha(token)]
  );
}
async function call(method, path, token, payload) {
  const res = await fetch(base + path, {
    method,
    headers: { ...(token ? { Authorization: `Bearer ${token}` } : {}), 'Content-Type': 'application/json' },
    body: payload ? JSON.stringify(payload) : undefined,
  });
  return { status: res.status, json: await res.json() };
}
const form = (extra = {}) => ({
  category: 'Online shopping scam',
  incident_at: new Date(Date.now() - 86400000).toISOString(),
  description: 'Paid 4800 pesos through GCash for a camera and the seller blocked me.',
  city: 'Quezon City',
  incident_platform: 'Facebook Marketplace',
  suspect_name: 'Rico Santos',
  suspect_contact_number: '09181112222',
  ewallet_provider: 'GCash',
  suspect_link: 'https://example.com/seller',
  amount_lost: 4800,
  evidence: [{ file_name: 'receipt.jpg', file_type: 'jpg', file_size_bytes: 120000 }],
  ...extra,
});

before(async () => {
  client = await pool.connect();
  await client.query('BEGIN');
  useTestClient(client);
  await addSession('r-good', 'paolo.santos@example.com');
  await addSession('o-good', 'j.reyes@example.com');
  server = app.listen(0);
  base = `http://localhost:${server.address().port}`;
});
after(async () => {
  server.close();
  await client.query('ROLLBACK');
  client.release();
  await pool.end();
});

test('options lists categories and cities for the form', async () => {
  const r = await call('GET', '/api/reporter/options', 'r-good');
  assert.equal(r.status, 200);
  assert.ok(r.json.categories.length > 0 && r.json.cities.length > 0);
});

test('no token and an officer token are refused', async () => {
  assert.equal((await call('POST', '/api/reporter/reports', null, form())).status, 401);
  assert.equal((await call('POST', '/api/reporter/reports', 'o-good', form())).status, 403);
});

test('a submitted report gets a reference number and title, and the officer sees it', async () => {
  const r = await call('POST', '/api/reporter/reports', 'r-good', form());
  assert.equal(r.status, 201);
  assert.match(r.json.report.reference_no, /^ITP-\d{4}-\d{4}$/);
  assert.equal(r.json.report.status, 'submitted');
  assert.ok(r.json.report.title.startsWith('Paid 4800 pesos'));

  const list = await call('GET', '/api/slot5/reports?status=submitted', 'o-good');
  assert.ok(list.json.reports.some((x) => x.report_id === r.json.report.report_id));
  const details = await call('GET', `/api/slot5/reports/${r.json.report.report_id}`, 'o-good');
  assert.equal(details.json.report.suspect_name, 'Rico Santos');
  assert.equal(details.json.evidence.length, 1);
});

test('a short description or a future date is refused', async () => {
  assert.equal((await call('POST', '/api/reporter/reports', 'r-good', form({ description: 'too short' }))).status, 400);
  const future = new Date(Date.now() + 86400000 * 3).toISOString();
  assert.equal((await call('POST', '/api/reporter/reports', 'r-good', form({ incident_at: future }))).status, 400);
});
