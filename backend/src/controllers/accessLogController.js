// Controller: Access Log.
const accessLogs = require('../models/accessLogModel');
const { wrap, oneOf, allowed, ref } = require('./slot6Input');

exports.list = wrap(async (req, res) => {
  const filter = oneOf(req.query.filter, ['all', 'opened', 'blocked', 'changes'], 'all');
  res.json({ filter, ...allowed(await accessLogs.list(req.officer, ref(req.params.ref), filter)) });
});
