// Model: all SQL for Slot 5 reads. Status rules live in the database triggers.
const { withUser } = require('../config/db');

const STATUSES = ['submitted', 'under_review', 'needs_more_information', 'verified', 'resolved', 'rejected'];

async function dashboard(officer) {
  return withUser(officer.id, async (db) => {
    const counts = await db.query('SELECT * FROM v_officer_dashboard_counts WHERE city_id = $1', [officer.cityId]);
    const latest = await db.query(
      `SELECT report_id, reference_no, title, status, submitted_at
         FROM reports
        WHERE city_id = $1 AND status = 'submitted'
        ORDER BY submitted_at DESC LIMIT 5`,
      [officer.cityId]
    );
    return { counts: counts.rows[0] || null, latestSubmitted: latest.rows };
  });
}

async function list(officer, { status, q }) {
  const where = ['r.city_id = $1', "r.status = ANY($2)"];
  const params = [officer.cityId, status && STATUSES.includes(status) ? [status] : STATUSES];
  if (q) {
    params.push(`%${q}%`);
    where.push(`(r.reference_no ILIKE $${params.length} OR r.title ILIKE $${params.length})`);
  }
  return withUser(officer.id, async (db) => {
    const { rows } = await db.query(
      `SELECT r.report_id, r.reference_no, r.title, r.status, r.priority, r.submitted_at,
              cat.name AS category, r.category_other_text, r.description, n.display_name AS reporter_name,
              (SELECT count(*)::int FROM evidence_files e WHERE e.report_id = r.report_id) AS file_count
         FROM reports r
         LEFT JOIN incident_categories cat ON cat.category_id = r.category_id
         LEFT JOIN v_user_display_names n ON n.user_id = r.reporter_id
        WHERE ${where.join(' AND ')}
        ORDER BY r.submitted_at DESC NULLS LAST`,
      params
    );
    return rows;
  });
}

// Returns { report } or { forbidden: true } when the report belongs to another city
// (the app shows Access Blocked) or null when it does not exist.
async function details(officer, reportId) {
  return withUser(officer.id, async (db) => {
    const { rows } = await db.query(
      `SELECT r.*, cat.name AS category, ci.name AS city,
              n.display_name AS reporter_name, ru.email AS reporter_email, ru.contact_number AS reporter_phone
         FROM reports r
         LEFT JOIN incident_categories cat ON cat.category_id = r.category_id
         LEFT JOIN cities ci ON ci.city_id = r.city_id
         LEFT JOIN users ru ON ru.user_id = r.reporter_id
         LEFT JOIN v_user_display_names n ON n.user_id = r.reporter_id
        WHERE r.report_id = $1 AND r.status <> 'draft'`,
      [reportId]
    );
    if (rows.length === 0) return null;
    if (rows[0].city_id !== officer.cityId) return { forbidden: true };
    // Evidence descriptions with the storage key (the app opens the file with the officer's own session). Empty when this officer's evidence switch is off.
    const ok = (await db.query('SELECT fn_can_open_evidence($1, $2) AS ok', [officer.id, reportId])).rows[0].ok;
    const evidence = ok
      ? (await db.query(
          `SELECT evidence_id, file_name, file_type, uploaded_at, storage_key,
                  (request_id IS NOT NULL) AS added_after_request
             FROM evidence_files
            WHERE report_id = $1 ORDER BY uploaded_at, file_name`, [reportId])).rows
      : [];
    return { report: rows[0], evidence, evidence_blocked: !ok };
  });
}

module.exports = { dashboard, list, details };
