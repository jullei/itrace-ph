-- Official contact details for the four reporting authorities (Dec 7, 2026), for a
-- project set up before Database/06_seed_reference.sql had them. Safe to run again.
-- Sources (checked Dec 7, 2026): PNP telephone directory (pnp.gov.ph), BSP consumer
-- protection guide (bsp.gov.ph), NBI contact page (nbi.gov.ph), CICC contact page (cicc.gov.ph).
UPDATE authorities a SET contact_details = v.contact
  FROM (VALUES
    ('PNP-ACG', '0998-598-8116 · acg.pnp.gov.ph'),
    ('BSP',     '(02) 8708-7087 · consumeraffairs@bsp.gov.ph'),
    ('NBI',     '(02) 8523-8231 · nbi.gov.ph/report-to-nbi'),
    ('CICC',    'Call 1326 · report@cicc.gov.ph')
  ) AS v(short_name, contact)
 WHERE a.short_name = v.short_name;
