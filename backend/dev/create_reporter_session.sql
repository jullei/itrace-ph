-- DEV ONLY (Slot 2). 15-minute session for a seeded Reporting User. Token: dev-reporter-token (Paolo Santos, Quezon City).
-- Run:  psql -p 5433 -d itraceph -f backend/dev/create_reporter_session.sql
\if :{?email} \else \set email '''paolo.santos@example.com''' \endif
\if :{?token} \else \set token '''dev-reporter-token''' \endif
DELETE FROM user_sessions WHERE token_hash = encode(sha256(convert_to(:token, 'UTF8')), 'hex');
INSERT INTO user_sessions (user_id, token_hash, created_at, expires_at)
SELECT u.user_id, encode(sha256(convert_to(:token, 'UTF8')), 'hex'), t.now_ts, t.now_ts + INTERVAL '15 minutes'
  FROM users u, (SELECT now() AS now_ts) t WHERE u.email = :email AND u.role = 'reporting_user';
SELECT u.email, s.expires_at FROM user_sessions s JOIN users u USING (user_id)
 WHERE s.token_hash = encode(sha256(convert_to(:token, 'UTF8')), 'hex');
