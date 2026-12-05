-- iTracePH database - 09 Inspection and sample screen queries (read-only)
-- psql -d itraceph -f 09_sample_queries.sql

\echo '--- Tables and row counts'
SELECT relname AS table_name, n_live_tup AS approx_rows
  FROM pg_stat_user_tables ORDER BY relname;

\echo '--- Foreign keys (child -> parent)'
SELECT conrelid::regclass AS child_table, confrelid::regclass AS parent_table, conname AS constraint_name
  FROM pg_constraint WHERE contype = 'f' AND connamespace = 'public'::regnamespace
 ORDER BY 1, 2;

\echo '--- Log in: find the account and its role (one Log In page for all roles)'
SELECT user_id, role, account_status, locked_until
  FROM users WHERE email = lower('Paolo.Santos@example.com');

\echo '--- My Reports for Paolo Santos (drafts first, then Action needed, then most recent)'
SELECT status, reference_no, title, category, evidence_count, response_deadline, last_saved_at
  FROM v_my_reports WHERE reporter_id = '00000000-0000-0000-0000-0000000000a1'
 ORDER BY list_group, last_saved_at DESC;

\echo '--- Status Timeline of ITP-2026-0006 (what the reporter sees)'
SELECT t.created_at AT TIME ZONE 'Asia/Manila' AS ph_time, t.event_type, t.status_after, t.message
  FROM v_status_timeline t JOIN reports r USING (report_id)
 WHERE r.reference_no = 'ITP-2026-0006' ORDER BY t.event_id;

\echo '--- Incident Reports for an officer of Quezon City, filter Under Review, search "loan"'
SELECT r.reference_no, c.name AS category, r.title, r.status, r.submitted_at, n.display_name AS reporting_user,
       (SELECT count(*) FROM evidence_files e WHERE e.report_id = r.report_id) AS files
  FROM reports r
  JOIN incident_categories c ON c.category_id = r.category_id
  JOIN v_user_display_names n ON n.user_id = r.reporter_id
 WHERE r.city_id = (SELECT city_id FROM users WHERE user_id = '00000000-0000-0000-0000-0000000000f1')
   AND r.status = 'under_review'
   AND (r.reference_no ILIKE '%loan%' OR r.title ILIKE '%loan%' OR c.name ILIKE '%loan%' OR n.display_name ILIKE '%loan%')
 ORDER BY r.submitted_at DESC;

\echo '--- Personnel Dashboard tiles for Quezon City'
SELECT * FROM v_officer_dashboard_counts WHERE city = 'Quezon City';

\echo '--- Search Verified reports across NCR by contact number'
SELECT reference_no, status, category, incident_date, place, handled_by_city, suspect_name, suspect_account,
       suspect_link, suspect_contact_number, evidence_count FROM v_limited_report_view
 WHERE suspect_contact_number = '09175550198';

\echo '--- Related Incidents for ITP-2026-0003'
SELECT suggested_reference_no, matched_contact_number, suggested_city, same_city
  FROM v_connection_suggestions WHERE source_reference_no = 'ITP-2026-0003';

\echo '--- Case Details CASE-001'
SELECT k.case_no, k.title, r.reference_no, r.title AS report_title, x.is_original, x.added_at
  FROM cases k JOIN case_reports x USING (case_id) JOIN reports r USING (report_id)
 WHERE k.case_no = 'CASE-001' ORDER BY x.is_original DESC, x.added_at;

\echo '--- Admin Dashboard counts and User Management (Suspended tab)'
SELECT * FROM v_admin_dashboard_counts;
SELECT display_name, email, suspension_reason, suspended_at FROM v_user_management WHERE account_status = 'suspended';

\echo '--- Reporting Guide Step 3: recommended offices for E-wallet / payment scam'
SELECT a.name, a.description, (ca.category_id IS NOT NULL) AS recommended
  FROM authorities a
  LEFT JOIN category_authorities ca ON ca.authority_id = a.authority_id
       AND ca.category_id = (SELECT category_id FROM incident_categories WHERE name = 'E-wallet / payment scam')
 ORDER BY recommended DESC, a.sort_order;

\echo '--- Access Log for ITP-2026-0001'
SELECT l.created_at, l.action, l.details FROM audit_logs l JOIN reports r USING (report_id)
 WHERE r.reference_no = 'ITP-2026-0001' ORDER BY l.created_at DESC;
