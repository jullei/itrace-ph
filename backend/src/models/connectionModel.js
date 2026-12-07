// Model: connection detection (Related Incidents, Search, Compare, Link, Dismiss, Undo). SQL only.
// Reports are addressed by reference number (ITP-2026-0131), the key the app screens use.
const { withUser } = require('../config/db');
const { HttpError } = require('../errors');
const { BLOCKED, findReport, visibleTo, guardOwnCity, caseOf } = require('./accessGuard');

async function remainingSuggestions(db, reportId) {
  const { rows } = await db.query(
    'SELECT count(*)::int AS n FROM v_connection_suggestions WHERE source_report_id = $1', [reportId]);
  return rows[0].n;
}

// ---------- Related Incidents (6.9, 6.10) ----------

function related(officer, reference) {
  return withUser(officer.id, async (db) => {
    const src = await findReport(db, reference);
    if (!(await guardOwnCity(db, officer, src, 'Related Incidents refused'))) return BLOCKED;

    let suggestions = [];
    if (src.suspect_contact_number) {
      const r = await db.query(
        `SELECT cs.suggested_reference_no AS reference_no, cs.suggested_status AS status,
                cs.suggested_city AS city, cs.same_city, cs.matched_contact_number,
                CASE WHEN cs.same_city THEN g.title END AS title,   -- other cities never get the title
                g.description, g.incident_at, cat.name AS category
           FROM v_connection_suggestions cs
           JOIN reports g ON g.report_id = cs.suggested_report_id
           JOIN incident_categories cat ON cat.category_id = g.category_id
          WHERE cs.source_report_id = $1
          ORDER BY g.incident_at DESC`,
        [src.report_id]
      );
      suggestions = r.rows;
    }
    return {
      report: {
        reference_no: src.reference_no, title: src.title, category: src.category, status: src.status,
        contact_number: src.suspect_contact_number, city: src.city,
      },
      suggestions,
    };
  });
}

// ---------- Search across cities (6.11, 6.12) ----------

const SEARCH_FIELDS = ['all', 'reference', 'contact', 'suspect', 'category'];

function search(officer, { q, field }) {
  return withUser(officer.id, async (db) => {
    const digits = q.replace(/\D/g, '');
    const like = `%${q.replace(/[\\%_]/g, (m) => '\\' + m)}%`;
    const useContact = (field === 'all' || field === 'contact') && digits.length >= 4;
    const useSuspect = field === 'all' || field === 'suspect';
    const useCategory = field === 'all' || field === 'category';
    const useReference = field === 'all' || field === 'reference';
    const { rows } = await db.query(
      `SELECT l.reference_no AS reference_no, l.status, l.category, l.description, l.incident_date,
              l.handled_by_city AS city, l.suspect_name, l.suspect_contact_number,
              (r.city_id = $1) AS same_city,
              CASE WHEN r.city_id = $1 THEN r.title END AS title,
              CASE WHEN $2::boolean AND l.suspect_contact_number LIKE '%' || $3 || '%' THEN 'contact number'
                   WHEN $4::boolean AND l.suspect_name ILIKE $5 THEN 'suspect name'
                   WHEN $6::boolean AND l.category ILIKE $5 THEN 'category'
                   WHEN $7::boolean AND l.reference_no ILIKE $5 THEN 'reference number' END AS matched
         FROM v_limited_report_view l
         JOIN reports r ON r.report_id = l.report_id
        WHERE ( ($2::boolean AND l.suspect_contact_number LIKE '%' || $3 || '%')
             OR ($4::boolean AND l.suspect_name ILIKE $5)
             OR ($6::boolean AND l.category ILIKE $5)
             OR ($7::boolean AND l.reference_no ILIKE $5) )
        ORDER BY l.incident_date DESC, l.reference_no
        LIMIT 50`,
      [officer.cityId, useContact, digits, useSuspect, like, useCategory, useReference]
    );
    return rows;
  });
}

// ---------- Compare and link (6.13 - 6.17) ----------

// What Link Reports would do for this pair. Pure; used by compare and again by link.
function linkPlan(officer, src, match, srcCase, matchCase) {
  if (match.city_id !== officer.cityId) {
    return { state: 'unavailable', handled_by_city: match.city };
  }
  if (srcCase && matchCase) {
    return srcCase.case_id === matchCase.case_id
      ? { state: 'already_linked', case_no: srcCase.case_no }
      : { state: 'conflict', case_no: matchCase.case_no };
  }
  if (matchCase) return { state: 'existing_case', case_no: matchCase.case_no };
  if (srcCase) return { state: 'existing_case', case_no: srcCase.case_no };
  return { state: 'new_case' };
}

async function loadPair(db, officer, sourceRef, matchRef) {
  if (sourceRef === matchRef) throw new HttpError(400, 'invalid_input', { message: 'Choose two different reports.' });
  const src = await findReport(db, sourceRef);
  const match = await findReport(db, matchRef);
  if (!visibleTo(officer, match)) throw new HttpError(404, 'not_found');
  return { src, match };
}

function person(db, reportId, show) {
  if (!show) return Promise.resolve(null);
  return db.query(
    `SELECT n.display_name FROM reports r JOIN v_user_display_names n ON n.user_id = r.reporter_id
      WHERE r.report_id = $1`, [reportId]).then((r) => (r.rows[0] ? r.rows[0].display_name : null));
}

function side(r, reporter, ownCity) {
  return {
    reference_no: r.reference_no, category: r.category, incident_at: r.incident_at, city: r.city,
    status: r.status, description: r.description,
    reporter,                          // null = hidden (other city)
    reporter_hidden: !ownCity,
  };
}

function compare(officer, sourceRef, matchRef) {
  return withUser(officer.id, async (db) => {
    const { src, match } = await loadPair(db, officer, sourceRef, matchRef);
    if (!(await guardOwnCity(db, officer, src, 'Compare refused'))) return BLOCKED;
    if (!src.suspect_contact_number || src.suspect_contact_number !== match.suspect_contact_number) {
      throw new HttpError(404, 'no_connection');   // only contact numbers are compared
    }
    const [srcCase, matchCase] = [await caseOf(db, src.report_id), await caseOf(db, match.report_id)];
    const matchOwn = match.city_id === officer.cityId;
    const dismissed = (await db.query(
      'SELECT 1 FROM suggestion_dismissals WHERE source_report_id = $1 AND suggested_report_id = $2',
      [src.report_id, match.report_id])).rowCount > 0;
    return {
      basis: { type: 'contact_number', value: src.suspect_contact_number },
      examined: side(src, await person(db, src.report_id, true), true),
      suggested: side(match, await person(db, match.report_id, matchOwn), matchOwn),
      link: linkPlan(officer, src, match, srcCase, matchCase),
      dismissed,
    };
  });
}

// Confirm and Update Case. New case, or add to the case one of the two is already in.
function link(officer, sourceRef, matchRef) {
  return withUser(officer.id, async (db) => {
    const src = await findReport(db, sourceRef, { lock: true });
    const match = await findReport(db, matchRef, { lock: true });
    if (!visibleTo(officer, match)) throw new HttpError(404, 'not_found');
    if (!(await guardOwnCity(db, officer, src, 'Link refused'))) return BLOCKED;
    if (!src.suspect_contact_number || src.suspect_contact_number !== match.suspect_contact_number) {
      throw new HttpError(404, 'no_connection');
    }
    const srcCase = await caseOf(db, src.report_id);
    const matchCase = await caseOf(db, match.report_id);
    const plan = linkPlan(officer, src, match, srcCase, matchCase);
    if (plan.state === 'unavailable') {
      throw new HttpError(403, 'link_unavailable', {
        message: `Only an officer with access to both reports can confirm a link. ${match.reference_no} is handled by ${match.city}.`,
      });
    }
    if (plan.state === 'already_linked') throw new HttpError(409, 'already_linked', { case_no: plan.case_no });
    if (plan.state === 'conflict') {
      throw new HttpError(409, 'action_not_allowed', { message: `${match.reference_no} is already in ${plan.case_no}.` });
    }

    let caseId, caseNo, created = false;
    const added = [];
    if (plan.state === 'new_case') {
      // The earlier incident is the Original of the case.
      const [first, second] = new Date(src.incident_at) <= new Date(match.incident_at) ? [src, match] : [match, src];
      const c = await db.query(
        'INSERT INTO cases (title, created_by) VALUES ($1, $2) RETURNING case_id, case_no',
        [(first.title || first.category).slice(0, 150), officer.id]);
      caseId = c.rows[0].case_id; caseNo = c.rows[0].case_no; created = true;
      await db.query('INSERT INTO case_assignees (case_id, officer_id) VALUES ($1, $2)', [caseId, officer.id]);
      await db.query(
        'INSERT INTO case_reports (case_id, report_id, is_original, added_by) VALUES ($1, $2, TRUE, $3)',
        [caseId, first.report_id, officer.id]);
      await db.query(
        'INSERT INTO case_reports (case_id, report_id, is_original, added_by) VALUES ($1, $2, FALSE, $3)',
        [caseId, second.report_id, officer.id]);
      added.push(first.reference_no, second.reference_no);
    } else {
      const target = matchCase || srcCase;
      const toAdd = matchCase ? src : match;
      caseId = target.case_id; caseNo = target.case_no;
      await db.query(
        'INSERT INTO case_reports (case_id, report_id, is_original, added_by) VALUES ($1, $2, FALSE, $3)',
        [caseId, toAdd.report_id, officer.id]);
      added.push(toAdd.reference_no);
    }
    const notified = (await db.query(
      `SELECT p.full_name FROM case_assignees a JOIN personnel_profiles p ON p.user_id = a.officer_id
        WHERE a.case_id = $1 AND a.officer_id <> $2 ORDER BY p.full_name`, [caseId, officer.id]
    )).rows.map((r) => r.full_name);
    return { case_no: caseNo, created, added, notified };
  });
}

// ---------- Dismiss and Undo (6.18 - 6.21) ----------

function dismiss(officer, sourceRef, matchRef, reason) {
  return withUser(officer.id, async (db) => {
    const { src, match } = await loadPair(db, officer, sourceRef, matchRef);
    if (!(await guardOwnCity(db, officer, src, 'Dismiss refused'))) return BLOCKED;
    // The trigger writes the audit_logs row (with the reason).
    await db.query(
      `INSERT INTO suggestion_dismissals (source_report_id, suggested_report_id, reason, dismissed_by)
       VALUES ($1, $2, $3, $4)`,
      [src.report_id, match.report_id, reason, officer.id]
    );
    return { remaining: await remainingSuggestions(db, src.report_id) };
  });
}

function undo(officer, sourceRef, matchRef) {
  return withUser(officer.id, async (db) => {
    const { src, match } = await loadPair(db, officer, sourceRef, matchRef);
    if (!(await guardOwnCity(db, officer, src, 'Undo refused'))) return BLOCKED;
    const r = await db.query(
      'DELETE FROM suggestion_dismissals WHERE source_report_id = $1 AND suggested_report_id = $2',
      [src.report_id, match.report_id]
    );
    if (r.rowCount === 0) throw new HttpError(404, 'not_found');
    return { remaining: await remainingSuggestions(db, src.report_id) };
  });
}

module.exports = { SEARCH_FIELDS, linkPlan, related, search, compare, link, dismiss, undo };
