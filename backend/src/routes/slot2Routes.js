const express = require('express');
const requireReporter = require('../middleware/requireReporter');
const c = require('../controllers/slot2Controller');
const { HttpError } = require('../errors');

const router = express.Router();
router.use(requireReporter);

router.get('/meta', c.meta);
router.get('/drafts', c.listDrafts);
router.post('/drafts', c.createDraft);
router.get('/drafts/:id', c.getDraft);
router.put('/drafts/:id', c.updateDraft);
router.delete('/drafts/:id', c.deleteDraft);
router.post('/drafts/:id/evidence', express.raw({ type: () => true, limit: '10mb' }), c.addEvidence);
router.delete('/drafts/:id/evidence/:evidenceId', c.removeEvidence);
router.post('/drafts/:id/submit', c.submit);
router.get('/reports/:id', c.getReport);

// A body over the limit becomes a clean 413 instead of a server error.
router.use((err, _req, _res, next) => {
  if (err && err.type === 'entity.too.large') return next(new HttpError(413, 'file_too_large', { message: 'The file is over the 10 MB limit.' }));
  next(err);
});
module.exports = router;
