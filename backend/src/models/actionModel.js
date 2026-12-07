// Model: Slot 5 actions. The database triggers enforce the status rules (and the officer's city);
// this file only runs the statements and reports what really happened.
const { withUser } = require('../config/db');
const { HttpError } = require('../errors');

const STANDARD_OUTCOME = 'Your report was reviewed and handled by iTracePH.';

// Loads the report (optionally locking it) and checks the officer's city.
async function loadReport(db, officer, reportId, { lock = false } = {}) {
  const { rows } = await db.query(
    `SELECT report_id, city_id, status, reference_no FROM reports
      WHERE report_id = $1 AND status <> 'draft' ${lock ? 'FOR UPDATE' : ''}`,
    [reportId]
  );
  if (rows.length === 0) throw new HttpError(404, 'not_found');
  if (rows[0].city_id !== officer.cityId) throw new HttpError(403, 'access_blocked');
  return rows[0];
}

async function statusOf(db, reportId) {
  const { rows } = await db.query('SELECT status FROM reports WHERE report_id = $1', [reportId]);
  return rows[0].status;
}

// submitted -> under_review. The database also allows needs_more_information -> under_review
// (that belongs to the reporter's reply), so only the submitted state is accepted here.
function startReview(officer, reportId) {
  return withUser(officer.id, async (db) => {
    const r = await loadReport(db, officer, reportId, { lock: true });
    if (r.status !== 'submitted') {
      throw new HttpError(409, 'action_not_allowed', { message: 'Only a Submitted report can be started.' });
    }
    await db.query("UPDATE reports SET status = 'under_review' WHERE report_id = $1", [reportId]);
    return { status: await statusOf(db, reportId) };
  });
}

function firstScreening(officer, reportId, c) {
  return withUser(officer.id, async (db) => {
    await loadReport(db, officer, reportId, { lock: true });
    await db.query(
      `INSERT INTO first_screenings (report_id, officer_id, chk_information_reviewed, chk_evidence_examined,
                                     chk_details_complete, chk_incident_legitimate, chk_report_relevant)
       VALUES ($1, $2, $3, $4, $5, $6, $7)`,
      [reportId, officer.id, c.information_reviewed, c.evidence_examined, c.details_complete,
        c.incident_legitimate, c.report_relevant]
    );
    return { status: await statusOf(db, reportId), second_screening: 'pending' };
  });
}

function requestInfo(officer, reportId, { message, reason, guidance }) {
  return withUser(officer.id, async (db) => {
    await loadReport(db, officer, reportId, { lock: true });
    const { rows } = await db.query(
      `INSERT INTO information_requests (report_id, requested_by, reason, info_needed, guidance_message, due_at)
       VALUES ($1, $2, $3, $4, $5, now() + INTERVAL '3 days')
       RETURNING request_id, due_at`,
      [reportId, officer.id, reason, message, guidance || null]
    );
    return { status: await statusOf(db, reportId), request_id: rows[0].request_id, due_at: rows[0].due_at };
  });
}

async function rejectionReasons() {
  const { rows } = await require('../config/db').query(
    'SELECT reason_id, name, description FROM rejection_reasons ORDER BY sort_order');
  return rows;
}

function reject(officer, reportId, { reasonId, explanation }) {
  return withUser(officer.id, async (db) => {
    await loadReport(db, officer, reportId, { lock: true });
    await db.query(
      'INSERT INTO report_rejections (report_id, reason_id, explanation, rejected_by) VALUES ($1, $2, $3, $4)',
      [reportId, reasonId, explanation, officer.id]
    );
    return { status: await statusOf(db, reportId) };
  });
}

function resolve(officer, reportId, outcome) {
  return withUser(officer.id, async (db) => {
    await loadReport(db, officer, reportId, { lock: true });
    await db.query(
      'INSERT INTO report_resolutions (report_id, outcome_message, resolved_by) VALUES ($1, $2, $3)',
      [reportId, outcome, officer.id]
    );
    return {
      status: await statusOf(db, reportId),
      outcome_message: outcome || STANDARD_OUTCOME,
      used_standard_message: !outcome,
    };
  });
}

function history(officer, reportId) {
  return withUser(officer.id, async (db) => {
    await loadReport(db, officer, reportId);
    const { rows } = await db.query(
      'SELECT event_id, event_type, status_after, message, created_at FROM v_status_timeline WHERE report_id = $1 ORDER BY event_id',
      [reportId]
    );
    return rows;
  });
}

// Evidence list. A blocked attempt is written to audit_logs and committed (we return, not throw).
function evidence(officer, reportId) {
  return withUser(officer.id, async (db) => {
    const r = await loadReport(db, officer, reportId).catch((e) => {
      if (e instanceof HttpError && e.status === 403) return { blocked: true };
      throw e;
    });
    let allowed = false;
    if (!r.blocked) {
      allowed = (await db.query('SELECT fn_can_open_evidence($1, $2) AS ok', [officer.id, reportId])).rows[0].ok;
    }
    if (!allowed) {
      await db.query(
        `INSERT INTO audit_logs (actor_id, action, report_id, details) VALUES ($1, 'access_blocked', $2, $3)`,
        [officer.id, reportId, 'Evidence list refused']
      );
      return { blocked: true };
    }
    const { rows } = await db.query(
      `SELECT evidence_id, file_name, file_type, file_size_bytes, storage_key, uploaded_at
         FROM evidence_files WHERE report_id = $1 ORDER BY uploaded_at, file_name`,
      [reportId]
    );
    return { files: rows };
  });
}

function notifications(officer) {
  return withUser(officer.id, async (db) => {
    const { rows } = await db.query(
      `SELECT n.notification_id, n.type, n.title, n.body, n.report_id, r.reference_no, n.read_at, n.created_at
         FROM notifications n LEFT JOIN reports r ON r.report_id = n.report_id
        WHERE n.recipient_id = $1 ORDER BY n.created_at DESC LIMIT 100`,
      [officer.id]
    );
    return rows;
  });
}

function markAllRead(officer) {
  return withUser(officer.id, async (db) => {
    const r = await db.query(
      'UPDATE notifications SET read_at = now() WHERE recipient_id = $1 AND read_at IS NULL', [officer.id]);
    return r.rowCount;
  });
}

// Limited Report View: only for Verified/Resolved reports of OTHER cities.
// Missing, not-yet-verified and rejected reports all answer "not found" so nothing leaks.
function limited(officer, reportId) {
  return withUser(officer.id, async (db) => {
    const own = await db.query('SELECT city_id FROM reports WHERE report_id = $1', [reportId]);
    if (own.rows.length && own.rows[0].city_id === officer.cityId) throw new HttpError(409, 'use_full_view');
    const { rows } = await db.query('SELECT * FROM v_limited_report_view WHERE report_id = $1', [reportId]);
    if (rows.length === 0) throw new HttpError(404, 'not_found');
    return rows[0];
  });
}

// Per-officer evidence switches for a report of the officer's own city. No row means "can open".
function evidenceAccess(officer, reportId) {
  return withUser(officer.id, async (db) => {
    await loadReport(db, officer, reportId);
    const { rows } = await db.query(
      `SELECT u.user_id AS officer_id, p.full_name AS name, COALESCE(a.can_open, TRUE) AS can_open
         FROM users u
         LEFT JOIN personnel_profiles p ON p.user_id = u.user_id
         LEFT JOIN evidence_access a ON a.officer_id = u.user_id AND a.report_id = $1
        WHERE u.role = 'authorized_officer' AND u.account_status = 'active' AND u.city_id = $2
        ORDER BY p.full_name`,
      [reportId, officer.cityId]
    );
    return rows;
  });
}

// Saves switches; the database trigger writes the audit_logs row for each one.
function saveEvidenceAccess(officer, reportId, changes) {
  return withUser(officer.id, async (db) => {
    await loadReport(db, officer, reportId, { lock: true });
    for (const c of changes) {
      await db.query(
        `INSERT INTO evidence_access (report_id, officer_id, can_open, updated_by) VALUES ($1, $2, $3, $4)
         ON CONFLICT (report_id, officer_id) DO UPDATE SET can_open = EXCLUDED.can_open, updated_by = EXCLUDED.updated_by`,
        [reportId, c.officer_id, c.can_open, officer.id]
      );
    }
    return changes.length;
  });
}

module.exports = {
  STANDARD_OUTCOME, startReview, firstScreening, requestInfo, rejectionReasons, reject, resolve,
  history, evidence, notifications, markAllRead, limited, evidenceAccess, saveEvidenceAccess,
};
