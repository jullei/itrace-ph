// Model: Incident Records (Verified and Resolved reports with an INC- number). SQL only.
const { withUser } = require('../config/db');
const { HttpError } = require('../errors');

function list(officer, { filter, q }) {
  return withUser(officer.id, async (db) => {
    const like = `%${(q || '').trim().replace(/[\\%_]/g, (m) => '\\' + m)}%`;
    const { rows } = await db.query(
      `SELECT v.incident_no, v.reference_no AS reference_no, v.category, v.title, v.status, v.reporter_name,
              v.evidence_count, v.recorded_at, r.description, r.incident_at
         FROM v_incident_records v
         JOIN reports r ON r.report_id = v.report_id
        WHERE v.city_id = $1
          AND ($2 = 'all' OR v.status = $2)
          AND ($3 = '%%' OR v.incident_no ILIKE $3 OR v.reference_no ILIKE $3 OR v.title ILIKE $3)
        ORDER BY r.incident_at DESC, v.incident_no DESC`,
      [officer.cityId, filter, like]
    );
    return rows.map((r) => ({ ...r, evidence_count: Number(r.evidence_count) }));
  });
}

function details(officer, incidentNo) {
  return withUser(officer.id, async (db) => {
    const { rows } = await db.query(
      `SELECT v.incident_no, v.recorded_at, v.reference_no AS reference_no, v.category, v.title, v.status,
              v.reporter_name, v.evidence_count, r.description, r.incident_at,
              COALESCE(r.platform_other_text, r.incident_platform) AS place, r.suspect_name,
              r.suspect_contact_number, r.suspect_link, r.ewallet_provider AS suspect_account,
              ci.name AS city, c.case_no
         FROM v_incident_records v
         JOIN reports r ON r.report_id = v.report_id
         JOIN cities ci ON ci.city_id = r.city_id
         LEFT JOIN case_reports cr ON cr.report_id = r.report_id
         LEFT JOIN cases c ON c.case_id = cr.case_id
        WHERE v.incident_no = $1 AND v.city_id = $2`,
      [incidentNo, officer.cityId]
    );
    if (rows.length === 0) throw new HttpError(404, 'not_found');   // other cities: not found, nothing leaks
    return { ...rows[0], evidence_count: Number(rows[0].evidence_count) };
  });
}

module.exports = { list, details };
