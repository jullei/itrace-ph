// Controller: Incident Records.
const records = require('../models/recordModel');
const { HttpError } = require('../errors');
const { wrap, oneOf } = require('./slot6Input');

exports.list = wrap(async (req, res) => {
  const filter = oneOf(req.query.filter, ['all', 'verified', 'resolved'], 'all');
  const q = typeof req.query.q === 'string' ? req.query.q.slice(0, 60) : '';
  res.json({ filter, records: await records.list(req.officer, { filter, q }) });
});

exports.details = wrap(async (req, res) => {
  const no = String(req.params.incidentNo).toUpperCase();
  if (!/^INC-\d{5}$/.test(no)) throw new HttpError(400, 'invalid_input', { field: 'incidentNo' });
  res.json(await records.details(req.officer, no));
});
