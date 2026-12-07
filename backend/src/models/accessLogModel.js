// Model: Access Log (audit trail of a report). SQL only.
const { withUser } = require('../config/db');
const { BLOCKED, findReport, guardOwnCity } = require('./accessGuard');

const KIND = {
  evidence_opened: 'opened', access_blocked: 'blocked', access_changed: 'changes',
  link_confirmed: 'changes', suggestion_dismissed: 'changes', suggestion_restored: 'changes',
};
const FILTER_ACTIONS = {
  opened: ['evidence_opened'], blocked: ['access_blocked'],
  changes: ['access_changed', 'link_confirmed', 'suggestion_dismissed', 'suggestion_restored'],
};

// Plain-language line for each audit row. Pure, so it is easy to test.
function logLine(row) {
  const who = row.actor_name || 'Someone';
  switch (row.action) {
    case 'evidence_opened':
      return { message: `${who} opened ${row.file_name || 'evidence'}`, subtitle: row.actor_city || '' };
    case 'access_blocked': {
      const kind = row.actor_role === 'reporting_user' ? 'Reporting User (not the owner)'
        : row.actor_role === 'authorized_officer' ? `officer from ${row.actor_city || 'another city'}`
        : 'account';
      return { message: `Access blocked: ${kind}`, subtitle: 'attempt recorded' };
    }
    case 'access_changed':
      return { message: 'Evidence access settings saved', subtitle: who, detail: row.details };
    case 'link_confirmed':
      return { message: 'Link confirmed', subtitle: who, detail: row.details };
    case 'suggestion_dismissed':
      return { message: 'Suggestion dismissed', subtitle: who, detail: row.details };
    case 'suggestion_restored':
      return { message: 'Suggestion restored', subtitle: who, detail: row.details };
    default:
      return { message: row.action, subtitle: who };
  }
}

function list(officer, reference, filter) {
  return withUser(officer.id, async (db) => {
    const rep = await findReport(db, reference);
    if (!(await guardOwnCity(db, officer, rep, 'Access Log refused'))) return BLOCKED;
    const actions = filter === 'all' ? Object.keys(KIND) : FILTER_ACTIONS[filter];
    const { rows } = await db.query(
      `SELECT l.log_id, l.action, l.details, l.created_at, n.display_name AS actor_name, u.role AS actor_role,
              ci.name AS actor_city, e.file_name
         FROM audit_logs l
         LEFT JOIN users u ON u.user_id = l.actor_id
         LEFT JOIN v_user_display_names n ON n.user_id = l.actor_id
         LEFT JOIN cities ci ON ci.city_id = u.city_id
         LEFT JOIN evidence_files e ON e.evidence_id = l.evidence_id
        WHERE l.report_id = $1 AND l.action = ANY($2::text[])
        ORDER BY l.created_at DESC, l.log_id DESC LIMIT 200`,
      [rep.report_id, actions]
    );
    return {
      report: { reference_no: rep.reference_no, title: rep.title, category: rep.category },
      entries: rows.map((r) => ({
        log_id: Number(r.log_id), kind: KIND[r.action], action: r.action, created_at: r.created_at,
        ...logLine(r),
      })),
    };
  });
}

module.exports = { FILTER_ACTIONS, logLine, list };
