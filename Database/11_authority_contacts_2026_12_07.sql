-- iTracePH: official contact details for the four reporting authorities (Dec 7, 2026).
-- For a database built before this date. A database built from today's 06_seed_reference.sql already has them.
-- Safe to run more than once: it only sets the four values.
--   psql -U postgres -d itraceph -v ON_ERROR_STOP=1 -f 11_authority_contacts_2026_12_07.sql
-- Sources (checked Dec 7, 2026): PNP telephone directory (pnp.gov.ph), BSP consumer protection guide (bsp.gov.ph),
-- NBI contact page (nbi.gov.ph), CICC contact page (cicc.gov.ph).

BEGIN;

UPDATE authorities a SET contact_details = v.contact
  FROM (VALUES
    ('PNP-ACG', '0998-598-8116 · acg.pnp.gov.ph'),
    ('BSP',     '(02) 8708-7087 · consumeraffairs@bsp.gov.ph'),
    ('NBI',     '(02) 8523-8231 · nbi.gov.ph/report-to-nbi'),
    ('CICC',    'Call 1326 · report@cicc.gov.ph')
  ) AS v(short_name, contact)
 WHERE a.short_name = v.short_name;

COMMENT ON COLUMN authorities.contact_details IS 'Official contact details shown in the app (phone, email or website), taken from each agency''s official website.';

COMMIT;
