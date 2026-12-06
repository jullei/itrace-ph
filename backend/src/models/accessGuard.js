// Model helpers shared by the Slot 6 models: finding a report by reference number, the city check,
// and the case a report is in. SQL only. The database triggers still decide what is allowed.
const { HttpError } = require('../errors');

const REF = /^ITP-\d{4}-\d{4}$/;
const CASE_NO = /^CASE-\d{3,5}$/;
const BLOCKED = Symbol('blocked');

async function findReport(db, reference, { lock = false } = {}) {
  if (!REF.test(reference)) throw new HttpError(400, 'invalid_reference');
  const { rows } = await db.query(
    `SELECT r.report_id, r.reference_no, r.city_id, r.status, r.title, r.description, r.incident_at,
            r.suspect_contact_number, r.suspect_name, cat.name AS category, ci.name AS city
       FROM reports r
       JOIN incident_categories cat ON cat.category_id = r.category_id
       JOIN cities ci ON ci.city_id = r.city_id
      WHERE r.reference_no = $1 AND r.status <> 'draft' ${lock ? 'FOR UPDATE OF r' : ''}`,
    [reference]
  );
  if (rows.length === 0) throw new HttpError(404, 'not_found');
  return rows[0];
}

// Other cities may only see Verified and Resolved reports. Anything else answers "not found".
function visibleTo(officer, report) {
  if (report.city_id === officer.cityId) return true;
  return report.status === 'verified' || report.status === 'resolved';
}

// Same city as the officer? If not, the attempt is written to the audit trail and COMMITTED
// (we return instead of throwing, because a throw would roll the log row back).
async function guardOwnCity(db, officer, report, what) {
  if (report.city_id === officer.cityId) return true;
  await db.query(
    `INSERT INTO audit_logs (actor_id, action, report_id, details)
     VALUES ($1, 'access_blocked', $2, 'Blocked: officer from ' || (SELECT name FROM cities WHERE city_id = $4) || '. ' || $3)`,
    [officer.id, report.report_id, what, officer.cityId]
  );
  return false;
}

async function caseOf(db, reportId) {
  const { rows } = await db.query(
    `SELECT c.case_id, c.case_no FROM case_reports cr JOIN cases c ON c.case_id = cr.case_id
      WHERE cr.report_id = $1`,
    [reportId]
  );
  return rows[0] || null;
}


module.exports = { REF, CASE_NO, BLOCKED, findReport, visibleTo, guardOwnCity, caseOf };
