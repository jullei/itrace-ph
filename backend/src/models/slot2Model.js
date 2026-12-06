// Slot 2 model: all SQL for drafts, evidence and submit. The database triggers own the rules
// (reference number, title from description, evidence only while draft); we map their errors.
const fs = require('fs/promises');
const path = require('path');
const crypto = require('crypto');
const { query, withUser } = require('../config/db');
const { HttpError } = require('../errors');
const rules = require('../slot2Rules');

const STORAGE_DIR = process.env.SLOT2_STORAGE_DIR || path.join(__dirname, '..', '..', 'storage');

const REPORT_COLS = `r.report_id, r.reference_no, r.status, r.title, r.category_id, cat.name AS category,
  r.category_other_text, r.incident_at, r.description, r.city_id, ci.name AS city, r.incident_platform,
  r.platform_other_text, r.suspect_contact_number, r.ewallet_provider, r.suspect_name, r.suspect_link,
  r.amount_lost, r.evidence_note, r.created_at, r.updated_at, r.submitted_at`;
const REPORT_FROM = `FROM reports r LEFT JOIN incident_categories cat ON cat.category_id = r.category_id
  LEFT JOIN cities ci ON ci.city_id = r.city_id`;

async function meta() {
  const [cats, cities] = await Promise.all([
    query('SELECT category_id, name, requires_specification FROM incident_categories ORDER BY sort_order'),
    query('SELECT city_id, name FROM cities ORDER BY name'),
  ]);
  return {
    categories: cats.rows,
    cities: cities.rows,
    platforms: rules.PLATFORMS,
    ewallets: ['GCash', 'Maya', 'Bank transfer', 'Other (please specify)', 'No e-wallet used'],
    limits: { descriptionMin: 20, descriptionMax: 1000, fileMaxBytes: rules.MAX_FILE_BYTES, fileTypes: ['PNG', 'JPG', 'PDF'] },
  };
}

// Own draft, or throws 404. Another user's draft is also 404 (we never confirm it exists).
async function ownDraft(db, reporter, id) {
  const { rows } = await db.query(
    `SELECT ${REPORT_COLS} ${REPORT_FROM} WHERE r.report_id = $1 AND r.reporter_id = $2`, [id, reporter.id]);
  if (rows.length === 0) throw new HttpError(404, 'not_found');
  if (rows[0].status !== 'draft') throw new HttpError(409, 'already_submitted', { message: 'This report was already submitted.' });
  return rows[0];
}

async function evidenceOf(db, id) {
  const { rows } = await db.query(
    `SELECT evidence_id, file_name, file_type, file_size_bytes, uploaded_at
       FROM evidence_files WHERE report_id = $1 AND request_id IS NULL ORDER BY uploaded_at, evidence_id`, [id]);
  return rows;
}

// Saves the form as a draft: creates it when id is null, otherwise updates the own draft.
async function saveDraft(reporter, id, body) {
  const f = rules.clean(body);
  const errors = rules.validateDraft(f);
  if (Object.keys(errors).length) throw new HttpError(422, 'validation_failed', { fields: errors });
  const ewallet = f.ewallet === 'No e-wallet used' ? null : f.ewallet;
  const values = [f.categoryId, f.categoryOther, f.incidentAt, f.description, f.cityId, f.platform, f.platformOther,
    f.suspectContact, ewallet, f.suspectName, f.suspectLink, f.amountLost, f.evidenceNote];
  return withUser(reporter.id, async (db) => {
    let reportId = id;
    if (id) {
      await ownDraft(db, reporter, id);
      await db.query(
        `UPDATE reports SET category_id=$1, category_other_text=$2, incident_at=$3, description=$4, city_id=$5,
           incident_platform=$6, platform_other_text=$7, suspect_contact_number=$8, ewallet_provider=$9,
           suspect_name=$10, suspect_link=$11, amount_lost=$12, evidence_note=$13, updated_at=now()
         WHERE report_id=$14`, [...values, id]);
    } else {
      const ins = await db.query(
        `INSERT INTO reports (reporter_id, status, category_id, category_other_text, incident_at, description, city_id,
           incident_platform, platform_other_text, suspect_contact_number, ewallet_provider, suspect_name, suspect_link,
           amount_lost, evidence_note)
         VALUES ($14,'draft',$1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13) RETURNING report_id`, [...values, reporter.id]);
      reportId = ins.rows[0].report_id;
    }
    const report = await ownDraft(db, reporter, reportId);
    return { report, evidence: await evidenceOf(db, reportId) };
  });
}

async function listDrafts(reporter) {
  return withUser(reporter.id, async (db) => {
    const { rows } = await db.query(
      `SELECT ${REPORT_COLS}, (SELECT count(*)::int FROM evidence_files e WHERE e.report_id = r.report_id) AS file_count
         ${REPORT_FROM} WHERE r.reporter_id = $1 AND r.status = 'draft' ORDER BY r.updated_at DESC`, [reporter.id]);
    return rows;
  });
}

async function getDraft(reporter, id) {
  return withUser(reporter.id, async (db) => {
    const report = await ownDraft(db, reporter, id);
    return { report, evidence: await evidenceOf(db, id) };
  });
}

async function deleteDraft(reporter, id) {
  const keys = await withUser(reporter.id, async (db) => {
    await ownDraft(db, reporter, id);
    const files = await db.query('SELECT storage_key FROM evidence_files WHERE report_id = $1', [id]);
    await db.query('DELETE FROM reports WHERE report_id = $1 AND reporter_id = $2 AND status = $3', [id, reporter.id, 'draft']);
    return files.rows.map((r) => r.storage_key);
  });
  await Promise.all(keys.map((k) => fs.rm(path.join(STORAGE_DIR, k), { force: true })));
}

// Stores one uploaded file (raw bytes) for a draft.
async function addEvidence(reporter, id, fileName, buf) {
  if (!buf || buf.length === 0) throw new HttpError(400, 'invalid_input', { message: 'The file is empty.' });
  if (buf.length > rules.MAX_FILE_BYTES) throw new HttpError(413, 'file_too_large', { message: 'The file is over the 10 MB limit.' });
  const kind = rules.sniffType(buf);
  if (!kind) throw new HttpError(415, 'unsupported_file', { message: 'Only PNG, JPG/JPEG and PDF files are accepted.' });
  const name = rules.safeName(fileName);
  const key = `${id}/${crypto.randomUUID()}.${kind.ext}`;
  return withUser(reporter.id, async (db) => {
    await ownDraft(db, reporter, id);
    const dup = await db.query(
      'SELECT 1 FROM evidence_files WHERE report_id = $1 AND file_name = $2 AND file_size_bytes = $3', [id, name, buf.length]);
    if (dup.rows.length) throw new HttpError(409, 'duplicate_file', { message: 'This file is already in your list, so it was not added again.' });
    await fs.mkdir(path.join(STORAGE_DIR, id), { recursive: true });
    await fs.writeFile(path.join(STORAGE_DIR, key), buf);
    try {
      const { rows } = await db.query(
        `INSERT INTO evidence_files (report_id, file_name, file_type, file_size_bytes, storage_key, uploaded_by)
         VALUES ($1,$2,$3,$4,$5,$6) RETURNING evidence_id, file_name, file_type, file_size_bytes, uploaded_at`,
        [id, name, kind.type, buf.length, key, reporter.id]);
      return rows[0];
    } catch (err) {
      await fs.rm(path.join(STORAGE_DIR, key), { force: true });
      throw err;
    }
  });
}

async function removeEvidence(reporter, id, evidenceId) {
  const key = await withUser(reporter.id, async (db) => {
    await ownDraft(db, reporter, id);
    const { rows } = await db.query(
      'DELETE FROM evidence_files WHERE evidence_id = $1 AND report_id = $2 AND request_id IS NULL RETURNING storage_key', [evidenceId, id]);
    if (rows.length === 0) throw new HttpError(404, 'not_found');
    return rows[0].storage_key;
  });
  await fs.rm(path.join(STORAGE_DIR, key), { force: true });
}

// Re-checks every required field on the server, then turns the draft into a Submitted report.
// The trigger assigns the reference number and the submitted date and notifies the city's officers.
async function submit(reporter, id) {
  return withUser(reporter.id, async (db) => {
    const draft = await ownDraft(db, reporter, id);
    const cats = await db.query('SELECT category_id, requires_specification FROM incident_categories');
    const f = {
      categoryId: draft.category_id, categoryOther: draft.category_other_text,
      incidentAt: draft.incident_at ? new Date(draft.incident_at).toISOString() : null,
      description: draft.description ? draft.description.trim() : null, cityId: draft.city_id,
      platform: draft.incident_platform, platformOther: draft.platform_other_text,
      suspectContact: draft.suspect_contact_number, amountLost: draft.amount_lost === null ? null : Number(draft.amount_lost),
    };
    const errors = rules.validateSubmit(f, cats.rows);
    if (Object.keys(errors).length) throw new HttpError(422, 'validation_failed', { fields: errors });
    await db.query(`UPDATE reports SET status = 'submitted', updated_at = now() WHERE report_id = $1`, [id]);
    const { rows } = await db.query(
      'SELECT report_id, reference_no, status, submitted_at FROM reports WHERE report_id = $1', [id]);
    return rows[0];
  });
}

// Review/confirmation view of the reporter's own report (draft or submitted).
async function getOwn(reporter, id) {
  return withUser(reporter.id, async (db) => {
    const { rows } = await db.query(`SELECT ${REPORT_COLS} ${REPORT_FROM} WHERE r.report_id = $1 AND r.reporter_id = $2`, [id, reporter.id]);
    if (rows.length === 0) throw new HttpError(404, 'not_found');
    return { report: rows[0], evidence: await evidenceOf(db, id) };
  });
}

module.exports = { meta, saveDraft, listDrafts, getDraft, deleteDraft, addEvidence, removeEvidence, submit, getOwn };
