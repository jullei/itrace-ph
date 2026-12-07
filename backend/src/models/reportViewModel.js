// Model: Report Access (Figma 6.7 and 6.8). One report by reference number, as this officer may see it.
// Own city: the full view with the reporter's name and number. Another city: the limited view
// (Verified and Resolved only, never the reporter). SQL only.
const { withUser } = require('../config/db');
const { HttpError } = require('../errors');
const { findReport, visibleTo } = require('./accessGuard');

function view(officer, reference) {
  return withUser(officer.id, async (db) => {
    const rep = await findReport(db, reference);
    if (!visibleTo(officer, rep)) throw new HttpError(404, 'not_found');

    if (rep.city_id !== officer.cityId) {
      const { rows } = await db.query('SELECT * FROM v_limited_report_view WHERE report_id = $1', [rep.report_id]);
      if (rows.length === 0) throw new HttpError(404, 'not_found');
      const r = rows[0];
      return {
        scope: 'limited',
        report: {
          reference_no: r.reference_no, title: r.category, status: r.status, description: r.description,
          date: r.incident_date, account: r.suspect_link || r.suspect_account || r.suspect_contact_number || '',
          file_count: Number(r.evidence_count),
        },
        evidence: [],
      };
    }

    const { rows } = await db.query(
      `SELECT r.reference_no, r.title, r.status, r.description, r.incident_at, r.suspect_link,
              r.ewallet_provider, r.suspect_contact_number, n.display_name AS reporter_name,
              ru.contact_number AS reporter_phone
         FROM reports r
         LEFT JOIN users ru ON ru.user_id = r.reporter_id
         LEFT JOIN v_user_display_names n ON n.user_id = r.reporter_id
        WHERE r.report_id = $1`,
      [rep.report_id]
    );
    const r = rows[0];
    const files = (await db.query(
      `SELECT file_name, file_type, storage_key FROM evidence_files WHERE report_id = $1 ORDER BY uploaded_at, file_name`,
      [rep.report_id]
    )).rows;
    // The evidence switch decides whether this officer may list the files.
    const mayList = (await db.query('SELECT fn_can_open_evidence($1, $2) AS ok', [officer.id, rep.report_id])).rows[0].ok;
    return {
      scope: 'full',
      report: {
        reference_no: r.reference_no, title: r.title || rep.category, status: r.status, description: r.description,
        date: r.incident_at, account: r.suspect_link || r.ewallet_provider || r.suspect_contact_number || '',
        reporter_name: r.reporter_name || '', reporter_phone: r.reporter_phone || '',
        file_count: files.length,
      },
      evidence: mayList ? files : [],
    };
  });
}

module.exports = { view };
