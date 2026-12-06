-- DEV ONLY. Creates a 15-minute login session for a seeded officer so you can call the API with curl.
-- Token (what the app would send):  dev-officer-token        Officer: j.reyes@example.com (Quezon City)
-- Run:  psql -p 5433 -d itraceph -f backend/dev/create_test_session.sql
-- Pick another officer or token:  psql ... -v email="'t.mendoza@example.com'" -v token="'other-token'" -f ...
\if :{?email} \else \set email '''j.reyes@example.com''' \endif
\if :{?token} \else \set token '''dev-officer-token''' \endif

DELETE FROM user_sessions WHERE token_hash = encode(sha256(convert_to(:token, 'UTF8')), 'hex');

INSERT INTO user_sessions (user_id, token_hash, created_at, expires_at)
SELECT u.user_id, encode(sha256(convert_to(:token, 'UTF8')), 'hex'), t.now_ts, t.now_ts + INTERVAL '15 minutes'
  FROM users u, (SELECT now() AS now_ts) t
 WHERE u.email = :email AND u.role = 'authorized_officer';

SELECT u.email, c.name AS city, s.expires_at
  FROM user_sessions s JOIN users u USING (user_id) JOIN cities c ON c.city_id = u.city_id
 WHERE s.token_hash = encode(sha256(convert_to(:token, 'UTF8')), 'hex');
