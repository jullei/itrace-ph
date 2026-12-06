// Model: cases (Case Details, Add report). SQL only.
const { withUser } = require('../config/db');
const { HttpError } = require('../errors');
const { CASE_NO, BLOCKED, findReport, caseOf } = require('./accessGuard');

async function loadCase(db, officer, caseNo) {
  if (!CASE_NO.test(caseNo)) throw new HttpError(400, 'invalid_case');
  const c = (await db.query('SELECT case_id, case_no, title, created_at FROM cases WHERE case_no = $1', [caseNo])).rows[0];
  if (!c) throw new HttpError(404, 'not_found');
  const reports = (await db.query(
    `SELECT r.report_id, r.reference_no, r.title, r.status, r.city_id, ci.name AS city, r.incident_at,
            r.suspect_contact_number, r.suspect_name, cat.name AS category, cr.is_original, cr.added_at,
            ab.display_name AS added_by_name, rn.display_name AS reporter_name
       FROM case_reports cr
       JOIN reports r ON r.report_id = cr.report_id
       JOIN cities ci ON ci.city_id = r.city_id
       JOIN incident_categories cat ON cat.category_id = r.category_id
       LEFT JOIN v_user_display_names rn ON rn.user_id = r.reporter_id
       LEFT JOIN v_user_display_names ab ON ab.user_id = cr.added_by
      WHERE cr.case_id = $1 ORDER BY r.incident_at DESC`, [c.case_id])).rows;
  const assignees = (await db.query(
    `SELECT a.officer_id, p.full_name FROM case_assignees a
       LEFT JOIN personnel_profiles p ON p.user_id = a.officer_id
      WHERE a.case_id = $1 ORDER BY p.full_name`, [c.case_id])).rows;
  const allowed = assignees.some((a) => a.officer_id === officer.id) || reports.some((r) => r.city_id === officer.cityId);
  return { c, reports, assignees, allowed };
}

function shared(reports, key) {
  const first = reports[0] && reports[0][key];
  return first && reports.every((r) => r[key] === first) ? first : null;
}

function shapeCase({ c, reports, assignees }, officer) {
  const dates = reports.map((r) => new Date(r.incident_at).getTime());
  return {
    case_no: c.case_no,
    title: c.title,
    status: reports.length && reports.every((r) => r.status === 'resolved') ? 'Resolved' : 'Under Review',
    assignees: assignees.map((a) => a.full_name),
    report_count: reports.length,
    date_from: dates.length ? new Date(Math.min(...dates)).toISOString() : null,
    date_to: dates.length ? new Date(Math.max(...dates)).toISOString() : null,
    reports: reports.map((r) => {
      const own = r.city_id === officer.cityId;
      return {
        reference_no: r.reference_no, category: r.category, incident_at: r.incident_at, city: r.city,
        status: r.status, is_original: r.is_original,
        title: own ? r.title : null,                       // other cities: no title,
        reporter: own ? r.reporter_name : null,            // no reporter,
        limited: !own,                                     // Limited View only
      };
    }),
    shared: {
      contact_number: shared(reports, 'suspect_contact_number'),
      suspect_name: shared(reports, 'suspect_name'),
    },
    activity: reports
      .slice().sort((a, b) => new Date(b.added_at) - new Date(a.added_at))
      .map((r) => ({ type: 'link_confirmed', reference_no: r.reference_no, by: r.added_by_name, at: r.added_at })),
  };
}

function details(officer, caseNo) {
  return withUser(officer.id, async (db) => {
    const loaded = await loadCase(db, officer, caseNo);
    if (!loaded.allowed) return BLOCKED;
    return shapeCase(loaded, officer);
  });
}

// Add report: Verified reports the officer can open, with their state in this case.
function eligible(officer, caseNo, q) {
  return withUser(officer.id, async (db) => {
    const loaded = await loadCase(db, officer, caseNo);
    if (!loaded.allowed) return BLOCKED;
    const like = `%${(q || '').trim().replace(/[\\%_]/g, (m) => '\\' + m)}%`;
    const { rows } = await db.query(
      `SELECT r.reference_no AS reference_no, r.title, r.status, ci.name AS city, r.city_id, r.incident_at,
              c.case_no AS in_case_no, c.case_id AS in_case_id
         FROM reports r
         JOIN cities ci ON ci.city_id = r.city_id
         LEFT JOIN case_reports cr ON cr.report_id = r.report_id
         LEFT JOIN cases c ON c.case_id = cr.case_id
        WHERE r.status = 'verified' AND r.reference_no ILIKE $1
        ORDER BY r.incident_at DESC LIMIT 30`,
      [like]
    );
    return rows.map((r) => {
      const own = r.city_id === officer.cityId;
      let state = 'add';
      if (r.in_case_id === loaded.c.case_id) state = 'in_case';
      else if (!own || r.in_case_no) state = 'unavailable';
      return {
        reference_no: r.reference_no, status: r.status, city: r.city, incident_at: r.incident_at,
        title: own ? r.title : null, limited: !own, state,
        ...(state === 'unavailable' && r.in_case_no ? { case_no: r.in_case_no } : {}),
      };
    });
  });
}

function add(officer, caseNo, reference) {
  return withUser(officer.id, async (db) => {
    const loaded = await loadCase(db, officer, caseNo);
    if (!loaded.allowed) return BLOCKED;
    const r = await findReport(db, reference, { lock: true });
    if (r.city_id !== officer.cityId) {
      throw new HttpError(403, 'link_unavailable', {
        message: `Only an officer with access to the report can add it. ${r.reference_no} is handled by ${r.city}.`,
      });
    }
    if (r.status !== 'verified') {
      throw new HttpError(409, 'action_not_allowed', { message: 'Only Verified reports can be added to a case.' });
    }
    const existing = await caseOf(db, r.report_id);
    if (existing) {
      throw new HttpError(409, 'action_not_allowed', { message: `${r.reference_no} is already in ${existing.case_no}.` });
    }
    await db.query(
      'INSERT INTO case_reports (case_id, report_id, is_original, added_by) VALUES ($1, $2, FALSE, $3)',
      [loaded.c.case_id, r.report_id, officer.id]);
    const after = await loadCase(db, officer, caseNo);
    return { ...shapeCase(after, officer), added: r.reference_no,
             notified: after.assignees.filter((a) => a.officer_id !== officer.id).map((a) => a.full_name) };
  });
}

module.exports = { details, eligible, add };
