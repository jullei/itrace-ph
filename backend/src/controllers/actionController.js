// Controller: validates input, calls the model, shapes the JSON. It says "saved/sent" only after the model returned.
const actions = require('../models/actionModel');
const { HttpError } = require('../errors');

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const wrap = (fn) => (req, res, next) => Promise.resolve(fn(req, res)).catch(next);

function reportId(req) {
  if (!UUID.test(req.params.id)) throw new HttpError(400, 'invalid_id');
  return req.params.id;
}
function text(value, field, max, { required = false } = {}) {
  const v = typeof value === 'string' ? value.trim() : '';
  if (!v) {
    if (required) throw new HttpError(400, 'invalid_input', { field, message: `${field} is required.` });
    return null;
  }
  if (v.length > max) throw new HttpError(400, 'invalid_input', { field, message: `${field} is too long (max ${max}).` });
  return v;
}
const body = (req) => (req.body && typeof req.body === 'object' ? req.body : {});

exports.startReview = wrap(async (req, res) => {
  const r = await actions.startReview(req.officer, reportId(req));
  res.json({ ...r, message: 'Review started.' });
});

const CHECKS = ['information_reviewed', 'evidence_examined', 'details_complete', 'incident_legitimate', 'report_relevant'];
exports.firstScreening = wrap(async (req, res) => {
  const id = reportId(req);
  const checks = body(req).checks || {};
  const missing = CHECKS.filter((k) => checks[k] !== true);
  if (missing.length) throw new HttpError(400, 'checks_incomplete', { message: 'All 5 checks must be confirmed.', missing });
  const r = await actions.firstScreening(req.officer, id, checks);
  res.status(201).json({ ...r, message: 'First screening saved. Waiting for the Admin\'s second screening.' });
});

exports.requestInfo = wrap(async (req, res) => {
  const id = reportId(req);
  const b = body(req);
  const message = text(b.message, 'message', 500, { required: true });
  const reason = text(b.reason, 'reason', 100) || 'Additional information needed';
  const guidance = text(b.guidance, 'guidance', 500);
  const r = await actions.requestInfo(req.officer, id, { message, reason, guidance });
  res.status(201).json({ ...r, message: 'Request recorded. The reporter has 3 days to respond.' });
});

exports.rejectionReasons = wrap(async (_req, res) => res.json({ reasons: await actions.rejectionReasons() }));

exports.reject = wrap(async (req, res) => {
  const id = reportId(req);
  const b = body(req);
  const reasonId = Number(b.reason_id);
  if (!Number.isInteger(reasonId)) throw new HttpError(400, 'invalid_input', { field: 'reason_id', message: 'reason_id is required.' });
  const explanation = text(b.explanation, 'explanation', 1000, { required: true });
  const r = await actions.reject(req.officer, id, { reasonId, explanation });
  res.status(201).json({ ...r, message: 'Report rejected.' });
});

exports.resolve = wrap(async (req, res) => {
  const id = reportId(req);
  const outcome = text(body(req).outcome_message, 'outcome_message', 1000);
  const r = await actions.resolve(req.officer, id, outcome);
  res.status(201).json({ ...r, message: 'Report resolved.' });
});

exports.history = wrap(async (req, res) => res.json({ events: await actions.history(req.officer, reportId(req)) }));

exports.evidence = wrap(async (req, res) => {
  const r = await actions.evidence(req.officer, reportId(req));
  if (r.blocked) throw new HttpError(403, 'access_blocked');
  res.json(r);
});

exports.notifications = wrap(async (req, res) => {
  const list = await actions.notifications(req.officer);
  res.json({ notifications: list, unread_count: list.filter((n) => !n.read_at).length });
});

exports.markAllRead = wrap(async (req, res) => {
  res.json({ marked_read: await actions.markAllRead(req.officer) });
});

exports.limited = wrap(async (req, res) => res.json({ report: await actions.limited(req.officer, reportId(req)) }));

exports.evidenceAccess = wrap(async (req, res) => res.json({ officers: await actions.evidenceAccess(req.officer, reportId(req)) }));

exports.saveEvidenceAccess = wrap(async (req, res) => {
  const id = reportId(req);
  const changes = body(req).changes;
  if (!Array.isArray(changes) || changes.length === 0 || changes.length > 50
      || !changes.every((c) => c && UUID.test(c.officer_id) && typeof c.can_open === 'boolean')) {
    throw new HttpError(400, 'invalid_input', { message: 'changes must be a list of { officer_id, can_open }.' });
  }
  const saved = await actions.saveEvidenceAccess(req.officer, id, changes);
  res.json({ saved, message: 'Access saved.' });
});
