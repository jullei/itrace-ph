const router = require('express').Router();
const requireOfficer = require('../middleware/requireOfficer');
const reports = require('../controllers/reportController');
const actions = require('../controllers/actionController');

router.use(requireOfficer);              // every Slot 5 route needs a valid session token
router.get('/me', reports.me);
router.get('/dashboard', reports.dashboard);
router.get('/reports', reports.list);
router.get('/reports/:id', reports.details);

router.post('/reports/:id/start-review', actions.startReview);
router.post('/reports/:id/first-screening', actions.firstScreening);
router.post('/reports/:id/request-info', actions.requestInfo);
router.post('/reports/:id/reject', actions.reject);
router.post('/reports/:id/resolve', actions.resolve);
router.get('/reports/:id/history', actions.history);
router.get('/reports/:id/evidence', actions.evidence);
router.get('/reports/:id/limited', actions.limited);
router.get('/reports/:id/evidence-access', actions.evidenceAccess);
router.put('/reports/:id/evidence-access', actions.saveEvidenceAccess);
router.get('/rejection-reasons', actions.rejectionReasons);
router.get('/notifications', actions.notifications);
router.post('/notifications/read-all', actions.markAllRead);

module.exports = router;
