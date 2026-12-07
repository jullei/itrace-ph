
// Slot 2 (Reporting User) and Slot 3 (Report Tracking) routes.
const router = require('express').Router();
const requireReporter = require('../middleware/requireReporter');
const submit = require('../controllers/submitController');
const tracking = require('../controllers/reporterTrackingController');

router.use(requireReporter);

// Slot 2: Report submission and form options.
router.get('/options', submit.options);
router.post('/reports', submit.submit);

// Slot 3: Report tracking, evidence responses, and reporter notifications.
router.get('/reports', tracking.list);
router.delete('/reports/:id/draft', tracking.deleteDraft);
router.get('/reports/:id/timeline', tracking.timeline);
router.get('/reports/:id/evidence', tracking.evidence);
router.get('/reports/:id/outcome', tracking.outcome);
router.post('/reports/:id/withdraw', tracking.withdraw);
router.get('/reports/:id/evidence-request', tracking.evidenceRequest);
router.post('/reports/:id/evidence-response', tracking.evidenceResponse);
router.get('/notifications', tracking.notifications);
router.post('/notifications/read-all', tracking.markAllRead);
router.post('/notifications/:id/read', tracking.markRead);
router.get('/notifications/:id', tracking.notificationDetail);

module.exports = router;
