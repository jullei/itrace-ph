// Clean HTTP errors. The database triggers decide what is allowed; we only translate their errors.
class HttpError extends Error {
  constructor(status, code, extra = {}) {
    super(code);
    this.status = status;
    this.code = code;
    this.extra = extra;
  }
}

// Maps a PostgreSQL error to { status, body } or null (null = real server error).
// Trigger rules raise check_violation (23514) WITHOUT a constraint name; their text is ours and safe to show.
// Table CHECK / FK / unique failures carry a constraint name; we never show those texts.
function mapDbError(err) {
  if (!err || typeof err.code !== 'string') return null;
  if (err.code === '23514' && !err.constraint) return { status: 409, body: { error: 'action_not_allowed', message: err.message } };
  if (err.code === '23000') return { status: 409, body: { error: 'action_not_allowed', message: err.message } };
  if (err.code === '23505') return { status: 409, body: { error: 'conflict', message: 'This was already done or is already open.' } };
  if (err.code === '23514' || err.code === '23502' || err.code === '23503' || err.code === '22001' || err.code === '22P02') {
    return { status: 400, body: { error: 'invalid_input', message: 'Some of the information sent is not valid.' } };
  }
  return null;
}

module.exports = { HttpError, mapDbError };
