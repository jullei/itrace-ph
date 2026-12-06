-- DEV ONLY: adds two Submitted reports in Quezon City so Start Review can be demonstrated.
-- Follows the same steps as Database/07_seed_sample.sql (draft -> evidence -> submitted).
-- Run once after a fresh DB build:  PGPORT=5433 psql -d itraceph -f backend/dev/add_submitted_reports.sql
BEGIN;

-- Report A: Mark Dizon, online shopping scam
SELECT set_config('app.user_id', '00000000-0000-0000-0000-0000000000a2', FALSE);
INSERT INTO reports (report_id, reporter_id, category_id, incident_at, description, city_id,
                     incident_platform, suspect_name, suspect_contact_number, ewallet_provider, amount_lost)
SELECT '00000000-0000-0000-0000-0000000000b9', '00000000-0000-0000-0000-0000000000a2',
       (SELECT category_id FROM incident_categories WHERE name = 'Online shopping scam'),
       TIMESTAMPTZ '2026-12-04 20:15+08',
       'Paid for a pre-loved camera on Facebook Marketplace. The seller blocked me right after payment.',
       (SELECT city_id FROM cities WHERE name = 'Quezon City'),
       'Facebook Marketplace', 'Sample Seller', '09170000000', 'GCash', 4800.00;
INSERT INTO evidence_files (report_id, file_name, file_type, file_size_bytes, storage_key, uploaded_by) VALUES
 ('00000000-0000-0000-0000-0000000000b9', 'chat-screenshot.png',  'PNG', 904321, 'evidence/b9/chat-screenshot.png',  '00000000-0000-0000-0000-0000000000a2'),
 ('00000000-0000-0000-0000-0000000000b9', 'payment-receipt.jpg',  'JPG', 412880, 'evidence/b9/payment-receipt.jpg',  '00000000-0000-0000-0000-0000000000a2');
UPDATE reports SET status = 'submitted' WHERE report_id = '00000000-0000-0000-0000-0000000000b9';

-- Report B: Liza Tan, phishing / smishing
SELECT set_config('app.user_id', '00000000-0000-0000-0000-0000000000a4', FALSE);
INSERT INTO reports (report_id, reporter_id, category_id, incident_at, description, city_id,
                     incident_platform, suspect_contact_number)
SELECT '00000000-0000-0000-0000-0000000000ba', '00000000-0000-0000-0000-0000000000a4',
       (SELECT category_id FROM incident_categories WHERE name = 'Phishing / smishing'),
       TIMESTAMPTZ '2026-12-05 09:30+08',
       'An SMS said my bank account was locked and asked me to log in through a link.',
       (SELECT city_id FROM cities WHERE name = 'Quezon City'),
       'SMS', '09171234567';
INSERT INTO evidence_files (report_id, file_name, file_type, file_size_bytes, storage_key, uploaded_by) VALUES
 ('00000000-0000-0000-0000-0000000000ba', 'sms-screenshot.png', 'PNG', 512004, 'evidence/ba/sms-screenshot.png', '00000000-0000-0000-0000-0000000000a4');
UPDATE reports SET status = 'submitted' WHERE report_id = '00000000-0000-0000-0000-0000000000ba';

COMMIT;
SELECT reference_no, status, title FROM reports WHERE report_id IN
  ('00000000-0000-0000-0000-0000000000b9', '00000000-0000-0000-0000-0000000000ba');
