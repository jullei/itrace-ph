-- Three Verified reports about the same fictional seller (contact number
-- 09170000000, "Sample Seller"), so Related Incidents has suggestions:
-- open ITP-2026-0008 as J. Reyes (Quezon City) and tap Related Incidents.
-- Two are from Quezon City (full details) and one from Makati City (the
-- Limited Report View). Fictional people and values only.
--
-- Already run on the team's Supabase project (Dec 8): ITP-2026-0017 to 0019,
-- INC-00011 to 00013. Running it again changes nothing.
DO $$
DECLARE
  shop smallint := (SELECT category_id FROM incident_categories WHERE name = 'Online shopping scam');
  qc smallint := (SELECT city_id FROM cities WHERE name = 'Quezon City');
  makati smallint := (SELECT city_id FROM cities WHERE name = 'Makati City');
  r record;
BEGIN
  IF (SELECT count(*) FROM reports
       WHERE suspect_contact_number = '09170000000' AND status = 'verified') >= 3 THEN
    RETURN;
  END IF;
  FOR r IN SELECT * FROM (VALUES
    ('00000000-0000-0000-0000-0000000000a4'::uuid, qc, '00000000-0000-0000-0000-0000000000f1'::uuid, TIMESTAMPTZ '2026-11-20 15:10+08',
     'Paid 2,800 pesos via GCash for a camera lens on Facebook Marketplace; the seller stopped replying after the payment.', 2800.00),
    ('00000000-0000-0000-0000-0000000000a3'::uuid, qc, '00000000-0000-0000-0000-0000000000f2'::uuid, TIMESTAMPTZ '2026-11-26 19:45+08',
     'Ordered a phone and case bundle from the same seller; the parcel never arrived and the GCash number stopped answering.', 4500.00),
    ('00000000-0000-0000-0000-0000000000a5'::uuid, makati, '00000000-0000-0000-0000-0000000000f3'::uuid, TIMESTAMPTZ '2026-11-18 11:20+08',
     'Paid a 1,000 peso reservation fee for a second-hand laptop; the seller blocked me right after the payment.', 1000.00)
  ) AS v(reporter, city, officer, at, descr, amount)
  LOOP
    DECLARE rid uuid := gen_random_uuid();
    BEGIN
      -- Through the real workflow, so history, records and notifications are filled.
      PERFORM set_config('app.user_id', r.reporter::text, true);
      INSERT INTO reports (report_id, reporter_id, category_id, incident_at, description, city_id,
                           incident_platform, suspect_name, suspect_contact_number, ewallet_provider, amount_lost)
      VALUES (rid, r.reporter, shop, r.at, r.descr, r.city, 'Facebook Marketplace', 'Sample Seller', '09170000000', 'GCash', r.amount);
      UPDATE reports SET status = 'submitted' WHERE report_id = rid;
      PERFORM set_config('app.user_id', r.officer::text, true);
      UPDATE reports SET status = 'under_review' WHERE report_id = rid;
      INSERT INTO first_screenings (report_id, officer_id, chk_information_reviewed, chk_evidence_examined,
                                    chk_details_complete, chk_incident_legitimate, chk_report_relevant)
      VALUES (rid, r.officer, TRUE, TRUE, TRUE, TRUE, TRUE);
      PERFORM set_config('app.user_id', '00000000-0000-0000-0000-00000000ad01', true);
      INSERT INTO second_screenings (screening_id, admin_id, decision)
      SELECT screening_id, '00000000-0000-0000-0000-00000000ad01', 'approved' FROM first_screenings WHERE report_id = rid;
    END;
  END LOOP;
END $$;
