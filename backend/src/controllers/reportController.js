// Controller: validates input, calls the model, shapes the JSON (the "view").
const reports = require('../models/reportModel');

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

exports.me = (req, res) => res.json({ officer: req.officer });

exports.dashboard = async (req, res, next) => {
  try { res.json(await reports.dashboard(req.officer)); } catch (e) { next(e); }
};

exports.list = async (req, res, next) => {
  try {
    const status = typeof req.query.status === 'string' ? req.query.status : undefined;
    const q = typeof req.query.q === 'string' ? req.query.q.trim().slice(0, 100) : '';
    res.json({ reports: await reports.list(req.officer, { status, q }) });
  } catch (e) { next(e); }
};

exports.details = async (req, res, next) => {
  try {
    if (!UUID.test(req.params.id)) return res.status(400).json({ error: 'invalid_id' });
    const result = await reports.details(req.officer, req.params.id);
    if (!result) return res.status(404).json({ error: 'not_found' });
    if (result.forbidden) return res.status(403).json({ error: 'access_blocked' });
    res.json(result);
  } catch (e) { next(e); }
};
