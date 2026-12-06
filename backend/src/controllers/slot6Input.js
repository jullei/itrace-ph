// Small input helpers shared by the Slot 6 controllers.
const { HttpError } = require('../errors');
const { REF, BLOCKED } = require('../models/accessGuard');

exports.wrap = (fn) => (req, res, next) => Promise.resolve(fn(req, res)).catch(next);
exports.body = (req) => (req.body && typeof req.body === 'object' ? req.body : {});
exports.oneOf = (value, list, fallback) => (list.includes(value) ? value : fallback);

// A model returns BLOCKED when it refused (and already wrote the audit row, committed).
exports.allowed = (result) => {
  if (result === BLOCKED) throw new HttpError(403, 'access_blocked');
  return result;
};

exports.ref = (value, field = 'reference_no') => {
  const v = typeof value === 'string' ? value.trim().toUpperCase() : '';
  if (!REF.test(v)) throw new HttpError(400, 'invalid_input', { field, message: `${field} must look like ITP-2026-0131.` });
  return v;
};

exports.reason = (value) => {
  const v = typeof value === 'string' ? value.trim() : '';
  if (!v) throw new HttpError(400, 'invalid_input', { field: 'reason', message: 'A reason is required. Spaces alone are not accepted.' });
  if (v.length > 500) throw new HttpError(400, 'invalid_input', { field: 'reason', message: 'The reason is too long (max 500).' });
  return v;
};
