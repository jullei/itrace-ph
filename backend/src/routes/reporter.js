// Slot 2 (Reporting User) routes, kept apart from the Slot 5 officer routes.
const router = require('express').Router();
const requireReporter = require('../middleware/requireReporter');
const submit = require('../controllers/submitController');

router.use(requireReporter);          // Bearer token of a Reporting User
router.get('/options', submit.options);   // categories and cities for the form's dropdowns
router.post('/reports', submit.submit);   // file a report; it appears for the city's officers right away

module.exports = router;
