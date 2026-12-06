const crypto = require('crypto');
const { query } = require('../config/db');

// Slot 2: same stateless Bearer-token check as Slot 5's requireOfficer, but the
// session must belong to an active Reporting User. (Own file: Slot 5's is untouched.)
module.exports = async function requireReporter(req, res, next) {
  try {
    const header = req.headers.authorization || '';
    const token = header.startsWith('Bearer ') ? header.slice(7).trim() : '';
    if (!token) return res.status(401).json({ error: 'session_missing' });

    const hash = crypto.createHash('sha256').update(token).digest('hex');
    const { rows } = await query(
      `SELECT u.user_id, u.role, u.city_id, u.account_status
         FROM user_sessions s JOIN users u ON u.user_id = s.user_id
        WHERE s.token_hash = $1 AND s.ended_at IS NULL AND s.expires_at > now()`,
      [hash]
    );
    if (rows.length === 0) return res.status(401).json({ error: 'session_expired' });
    const u = rows[0];
    if (u.account_status !== 'active') return res.status(403).json({ error: 'account_inactive' });
    if (u.role !== 'reporting_user') return res.status(403).json({ error: 'not_a_reporting_user' });
    req.reporter = { id: u.user_id, cityId: u.city_id };
    next();
  } catch (err) {
    next(err);
  }
};
