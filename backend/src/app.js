const express = require('express');
const routes = require('./routes');
const reporterRoutes = require('./routes/reporter');
const slot6Routes = require('./routes/slot6Routes');
const slot2Routes = require('./routes/slot2Routes');
const { HttpError, mapDbError } = require('./errors');

const app = express();

// CORS for the Flutter web app (flutter run -d chrome). Only local development
// origins (localhost / 127.0.0.1 on any port) are allowed, plus any origins listed
// in CORS_ORIGINS (comma separated). The browser's preflight (OPTIONS) is answered
// here, before the session check, because browsers send it without a token.
const extraOrigins = (process.env.CORS_ORIGINS || '').split(',').map((o) => o.trim()).filter(Boolean);
app.use((req, res, next) => {
  const origin = req.headers.origin;
  if (origin && (/^http:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/.test(origin) || extraOrigins.includes(origin))) {
    res.setHeader('Access-Control-Allow-Origin', origin);
    res.setHeader('Vary', 'Origin');
    res.setHeader('Access-Control-Allow-Headers', 'Authorization, Content-Type, X-File-Name');
    res.setHeader('Access-Control-Allow-Methods', 'GET, POST, PUT, DELETE, OPTIONS');
  }
  
  if (req.method === 'OPTIONS') return res.sendStatus(204);
  next();
});
app.use(express.json());
app.get('/health', (_req, res) => res.json({ ok: true }));
app.use('/api/slot5', routes);
app.use('/api/reporter', reporterRoutes);
app.use('/api/slot6', slot6Routes);
app.use('/api/slot2', slot2Routes);
app.use((err, _req, res, _next) => {
  if (err instanceof HttpError) return res.status(err.status).json({ error: err.code, ...err.extra });
  if (err && err.type === 'entity.parse.failed') return res.status(400).json({ error: 'invalid_json' });
  const mapped = mapDbError(err);
  if (mapped) return res.status(mapped.status).json(mapped.body);
  // Never leak database errors to the app; they are logged only.
  console.error(err);
  res.status(500).json({ error: 'server_error' });
});

module.exports = app;
