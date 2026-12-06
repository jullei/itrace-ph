-- iTracePH database - 06 Reference (lookup) data
-- Values come from the Final Paper, the meeting minutes (Nov 30, 2026) and the approved mockups.

-- NCR / Metro Manila demo scope: 16 cities and the municipality of Pateros, each with a police-station placeholder.
INSERT INTO cities (name, lgu_type, police_station_name) VALUES
 ('Caloocan City',    'City',         'Caloocan City Police Station (demo placeholder)'),
 ('Las Piñas City',   'City',         'Las Piñas City Police Station (demo placeholder)'),
 ('Makati City',      'City',         'Makati City Police Station (demo placeholder)'),
 ('Malabon City',     'City',         'Malabon City Police Station (demo placeholder)'),
 ('Mandaluyong City', 'City',         'Mandaluyong City Police Station (demo placeholder)'),
 ('Manila',           'City',         'Manila Police Station (demo placeholder)'),
 ('Marikina City',    'City',         'Marikina City Police Station (demo placeholder)'),
 ('Muntinlupa City',  'City',         'Muntinlupa City Police Station (demo placeholder)'),
 ('Navotas City',     'City',         'Navotas City Police Station (demo placeholder)'),
 ('Parañaque City',   'City',         'Parañaque City Police Station (demo placeholder)'),
 ('Pasay City',       'City',         'Pasay City Police Station (demo placeholder)'),
 ('Pasig City',       'City',         'Pasig City Police Station (demo placeholder)'),
 ('Pateros',          'Municipality', 'Pateros Municipal Police Station (demo placeholder)'),
 ('Quezon City',      'City',         'Quezon City Police Station (demo placeholder)'),
 ('San Juan City',    'City',         'San Juan City Police Station (demo placeholder)'),
 ('Taguig City',      'City',         'Taguig City Police Station (demo placeholder)'),
 ('Valenzuela City',  'City',         'Valenzuela City Police Station (demo placeholder)');

-- The 11 agreed incident categories (Final Paper 2.3.2, meeting minutes section 4).
INSERT INTO incident_categories (name, requires_specification, sort_order) VALUES
 ('Online shopping scam',    FALSE, 1),
 ('E-wallet / payment scam', FALSE, 2),
 ('Phishing / smishing',     FALSE, 3),
 ('Investment scam',         FALSE, 4),
 ('Job / employment scam',   FALSE, 5),
 ('Loan scam',               FALSE, 6),
 ('Romance scam',            FALSE, 7),
 ('Impersonation scam',      FALSE, 8),
 ('Prize / lottery scam',    FALSE, 9),
 ('Identity theft',          FALSE, 10),
 ('Other (Specify)',         TRUE,  11);

-- The 6 agreed rejection reasons (Final Paper 2.3.5 Report Actions).
INSERT INTO rejection_reasons (name, description, sort_order) VALUES
 ('Insufficient or invalid information', 'The information provided is incomplete or not valid.', 1),
 ('No supporting evidence',              'There is not enough supporting evidence.', 2),
 ('Outside platform scope',              'The reported incident is not covered by iTracePH.', 3),
 ('Duplicate report',                    'An existing report covers the same incident.', 4),
 ('Unable to validate incident details', 'The incident details cannot be verified or confirmed.', 5),
 ('Other',                               'Another valid reason, which the explanation must state.', 6);

-- Reporting Guide Step 3 authorities (mockup 4.10). Official contact details are left empty for the team to supply.
-- Contact details from each agency's official website (checked Dec 7, 2026): PNP telephone directory
-- (pnp.gov.ph), BSP consumer protection guide (bsp.gov.ph), NBI contact page (nbi.gov.ph), CICC contact page (cicc.gov.ph).
INSERT INTO authorities (name, short_name, description, contact_details, sort_order) VALUES
 ('PNP Anti-Cybercrime Group',  'PNP-ACG', 'Online scams and cybercrime',         '0998-598-8116 · acg.pnp.gov.ph',              1),
 ('Bangko Sentral ng Pilipinas', 'BSP',    'Complaints about banks and e-wallets', '(02) 8708-7087 · consumeraffairs@bsp.gov.ph', 2),
 ('NBI Cybercrime Division',    'NBI',     'Investigation of online fraud',        '(02) 8523-8231 · nbi.gov.ph/report-to-nbi',   3),
 ('CICC Hotline 1326',          'CICC',    'Scam reports and coordination',        'Call 1326 · report@cicc.gov.ph',              4);

-- Recommended offices by incident type (Slot 4 tab, Final Paper 2.3.4.2 Step 3).
INSERT INTO category_authorities (category_id, authority_id)
SELECT c.category_id, a.authority_id
  FROM (VALUES
    ('Online shopping scam', 'PNP-ACG'), ('Online shopping scam', 'CICC'),
    ('E-wallet / payment scam', 'PNP-ACG'), ('E-wallet / payment scam', 'BSP'),
    ('Phishing / smishing', 'PNP-ACG'), ('Phishing / smishing', 'CICC'),
    ('Investment scam', 'NBI'), ('Investment scam', 'PNP-ACG'),
    ('Job / employment scam', 'PNP-ACG'), ('Job / employment scam', 'CICC'),
    ('Loan scam', 'PNP-ACG'), ('Loan scam', 'CICC'),
    ('Romance scam', 'PNP-ACG'), ('Romance scam', 'NBI'),
    ('Impersonation scam', 'PNP-ACG'), ('Impersonation scam', 'NBI'),
    ('Prize / lottery scam', 'PNP-ACG'), ('Prize / lottery scam', 'CICC'),
    ('Identity theft', 'NBI'), ('Identity theft', 'PNP-ACG'),
    ('Other (Specify)', 'PNP-ACG'), ('Other (Specify)', 'CICC')
  ) AS m(category, authority)
  JOIN incident_categories c ON c.name = m.category
  JOIN authorities a ON a.short_name = m.authority;

-- Safety Tips (mockup 1.6.3 Explore > Safety Tips).
INSERT INTO safety_tips (title, body, sort_order) VALUES
 ('Verify suspicious transactions', 'Confirm the recipient and amount with your bank or e-wallet first.', 1),
 ('Protect your info and OTPs',     'Never share your OTP, PIN, or password with anyone.', 2),
 ('Check links before opening',     'Watch for lookalike links and spoofed numbers before you tap.', 3),
 ('Keep your evidence',             'Save chats, receipts, reference numbers, and profiles.', 4),
 ('Use official channels',          'Call only the hotline on your card or in the official app.', 5);
