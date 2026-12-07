// Controller: Report Access (Figma 6.7 and 6.8).
const reportViews = require('../models/reportViewModel');
const { wrap, ref } = require('./slot6Input');

exports.view = wrap(async (req, res) => {
  res.json(await reportViews.view(req.officer, ref(req.params.ref)));
});
