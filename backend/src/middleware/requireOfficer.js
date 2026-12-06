const crypto = require('crypto');
const { query } = require('../config/db');

// Stateless check: every request carries "Authorization: Bearer <token>".
// The server keeps no memory; it looks the token's hash up in user_sessions
// (created at login by Slot 1, valid 15 minutes) and loads the officer.
// NOTE: SHA-256 hex is assumed for token_hash. Match whatever Slot 1 uses at login.
module.exports = async function requireOfficer(req, res, next) {
  try {
    const header = req.headers.authorization || '';
    const token = header.startsWith('Bearer ') ? header.slice(7).trim() : '';
    if (!token) return res.status(401).json({ error: 'session_missing' });

    const hash = crypto.createHash('sha256').update(token).digest('hex');
    const { rows } = await query(
      `SELECT u.user_id, u.role, u.city_id, u.account_status, p.full_name
         FROM user_sessions s
         JOIN users u ON u.user_id = s.user_id
         LEFT JOIN personnel_profiles p ON p.user_id = u.user_id
        WHERE s.token_hash = $1 AND s.ended_at IS NULL AND s.expires_at > now()`,
      [hash]
    );
    if (rows.length === 0) return res.status(401).json({ error: 'session_expired' });

    const u = rows[0];
    if (u.account_status !== 'active') return res.status(403).json({ error: 'account_inactive' });
    if (u.role !== 'authorized_officer') return res.status(403).json({ error: 'not_an_officer' });

    req.officer = { id: u.user_id, cityId: u.city_id, name: u.full_name };
    next();
  } catch (err) {
    next(err);
  }
};
