const router = require('express').Router();
const requireOfficer = require('../middleware/requireOfficer');
const connections = require('../controllers/connectionController');
const cases = require('../controllers/caseController');
const accessLogs = require('../controllers/accessLogController');
const records = require('../controllers/recordController');
const reportViews = require('../controllers/reportViewController');

router.use(requireOfficer);                      // every Slot 6 route needs a valid session token

// Connection detection
router.get('/reports/:ref/related', connections.related);
router.get('/reports/:ref/compare/:matchRef', connections.compare);
router.get('/search', connections.search);
router.post('/links', connections.link);
router.post('/dismissals', connections.dismiss);
router.post('/dismissals/undo', connections.undo);   // POST (not DELETE): simpler for the app and proxies

// Cases
router.get('/cases/:caseNo', cases.details);
router.get('/cases/:caseNo/eligible', cases.eligible);
router.post('/cases/:caseNo/reports', cases.add);

// Report Access, Access Log and Incident Records
router.get('/reports/:ref/view', reportViews.view);
router.get('/reports/:ref/access-log', accessLogs.list);
router.get('/incident-records', records.list);
router.get('/incident-records/:incidentNo', records.details);

module.exports = router;
