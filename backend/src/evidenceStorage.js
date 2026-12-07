// Where uploaded evidence files are kept.
//
// Hosted backend: the private Supabase Storage bucket "evidence", so files survive restarts and the
// Admin's evidence preview can open them. Needs SUPABASE_URL and SUPABASE_SERVICE_KEY (the project's
// secret / service_role key) in the server's environment only. Never put that key in the app.
//
// Without those two (a laptop run, the tests): the backend's own storage/ folder. A hosted server
// loses that folder on every restart, so set the two values there.
const fs = require('fs/promises');
const path = require('path');

const BUCKET = 'evidence';
const DIR = process.env.SLOT2_STORAGE_DIR || path.join(__dirname, '..', 'storage');
const BASE = (process.env.SUPABASE_URL || '').replace(/\/+$/, '');
const KEY = process.env.SUPABASE_SERVICE_KEY || '';

const CONTENT_TYPES = { PNG: 'image/png', JPG: 'image/jpeg', PDF: 'application/pdf' };

function usesSupabase() {
  return Boolean(BASE && KEY);
}

function headers(extra) {
  const h = { apikey: KEY, ...extra };
  // A legacy service_role key is a JWT and also goes in Authorization; a new sb_secret_ key does not.
  if (KEY.startsWith('eyJ')) h.Authorization = `Bearer ${KEY}`;
  return h;
}

function objectUrl(key) {
  return `${BASE}/storage/v1/object/${BUCKET}/${key.split('/').map(encodeURIComponent).join('/')}`;
}

// Stores buf under key. type is PNG, JPG or PDF. Throws when the file could not be stored.
async function save(key, buf, type) {
  if (!usesSupabase()) {
    const file = path.join(DIR, key);
    await fs.mkdir(path.dirname(file), { recursive: true });
    await fs.writeFile(file, buf);
    return;
  }
  const res = await fetch(objectUrl(key), {
    method: 'POST',
    headers: headers({ 'Content-Type': CONTENT_TYPES[type] || 'application/octet-stream', 'x-upsert': 'false' }),
    body: buf,
  });
  if (!res.ok) {
    const detail = await res.text().catch(() => '');
    throw new Error(`Evidence upload to storage failed (${res.status}): ${detail.slice(0, 200)}`);
  }
}

// Deletes the files. A file that is already gone is fine; a failure is only logged, because the
// database change it follows has already happened.
async function remove(keys) {
  const list = keys.filter(Boolean);
  if (list.length === 0) return;
  if (!usesSupabase()) {
    await Promise.all(list.map((k) => fs.rm(path.join(DIR, k), { force: true })));
    return;
  }
  try {
    const res = await fetch(`${BASE}/storage/v1/object/${BUCKET}`, {
      method: 'DELETE',
      headers: headers({ 'Content-Type': 'application/json' }),
      body: JSON.stringify({ prefixes: list }),
    });
    if (!res.ok) console.error(`Evidence delete in storage failed (${res.status})`);
  } catch (err) {
    console.error('Evidence delete in storage failed:', err.message);
  }
}

module.exports = { save, remove, usesSupabase };
