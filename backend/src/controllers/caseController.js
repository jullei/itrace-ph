// Controller: cases (Case Details, Add report).
const cases = require('../models/caseModel');
const { wrap, body, allowed, ref } = require('./slot6Input');

const caseNo = (req) => String(req.params.caseNo).toUpperCase();

exports.details = wrap(async (req, res) => {
  res.json(allowed(await cases.details(req.officer, caseNo(req))));
});

exports.eligible = wrap(async (req, res) => {
  const q = typeof req.query.q === 'string' ? req.query.q.slice(0, 30) : '';
  res.json({ reports: allowed(await cases.eligible(req.officer, caseNo(req), q)) });
});

exports.add = wrap(async (req, res) => {
  const r = allowed(await cases.add(req.officer, caseNo(req), ref(body(req).reference_no)));
  res.status(201).json({ ...r, message: `Case updated. ${r.added} was linked.` });
});
