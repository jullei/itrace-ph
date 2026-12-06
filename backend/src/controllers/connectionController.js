// Controller: connection detection. Validates input, calls the model, shapes the JSON.
const connections = require('../models/connectionModel');
const { HttpError } = require('../errors');
const { wrap, body, oneOf, allowed, ref, reason } = require('./slot6Input');

exports.related = wrap(async (req, res) => {
  res.json(allowed(await connections.related(req.officer, ref(req.params.ref))));
});

exports.search = wrap(async (req, res) => {
  const q = typeof req.query.q === 'string' ? req.query.q.trim() : '';
  if (!q) throw new HttpError(400, 'invalid_input', { field: 'q', message: 'Type a contact number, suspect name or category.' });
  if (q.length > 100) throw new HttpError(400, 'invalid_input', { field: 'q', message: 'The search is too long.' });
  const field = oneOf(req.query.field, connections.SEARCH_FIELDS, 'all');
  const results = await connections.search(req.officer, { q, field });
  res.json({ query: q, field, count: results.length, results });
});

exports.compare = wrap(async (req, res) => {
  res.json(allowed(await connections.compare(req.officer, ref(req.params.ref), ref(req.params.matchRef, 'matchRef'))));
});

exports.link = wrap(async (req, res) => {
  const b = body(req);
  const r = allowed(await connections.link(req.officer, ref(b.source, 'source'), ref(b.match, 'match')));
  res.status(201).json({ ...r, message: `Case updated. ${r.added.join(' and ')} ${r.added.length > 1 ? 'were' : 'was'} linked.` });
});

exports.dismiss = wrap(async (req, res) => {
  const b = body(req);
  const r = allowed(await connections.dismiss(req.officer, ref(b.source, 'source'), ref(b.match, 'match'), reason(b.reason)));
  res.status(201).json({ ...r, message: 'Suggestion dismissed. Reason saved.' });
});

exports.undo = wrap(async (req, res) => {
  const b = body(req);
  const r = allowed(await connections.undo(req.officer, ref(b.source, 'source'), ref(b.match, 'match')));
  res.json({ ...r, message: 'Suggestion restored.' });
});
