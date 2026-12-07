// Slot 2 controller: thin. Reads the request, calls the model, sends JSON.
const model = require('../models/slot2Model');
const wrap = (fn) => async (req, res, next) => { try { res.json(await fn(req, res)); } catch (e) { next(e); } };

exports.meta = wrap(() => model.meta());
exports.listDrafts = wrap(async (req) => ({ drafts: await model.listDrafts(req.reporter) }));
exports.getDraft = wrap((req) => model.getDraft(req.reporter, req.params.id));
exports.createDraft = wrap((req, res) => { res.status(201); return model.saveDraft(req.reporter, null, req.body || {}); });
exports.updateDraft = wrap((req) => model.saveDraft(req.reporter, req.params.id, req.body || {}));
exports.deleteDraft = wrap(async (req) => { await model.deleteDraft(req.reporter, req.params.id); return { ok: true }; });
// Raw file bytes in the body; the original name comes in the X-File-Name header (URL-encoded).
exports.addEvidence = wrap(async (req, res) => {
  const name = req.headers['x-file-name'] ? decodeURIComponent(String(req.headers['x-file-name'])) : 'file';
  res.status(201);
  return { evidence: await model.addEvidence(req.reporter, req.params.id, name, req.body) };
});
exports.removeEvidence = wrap(async (req) => { await model.removeEvidence(req.reporter, req.params.id, req.params.evidenceId); return { ok: true }; });
exports.submit = wrap((req) => model.submit(req.reporter, req.params.id));
exports.getReport = wrap((req) => model.getOwn(req.reporter, req.params.id));
