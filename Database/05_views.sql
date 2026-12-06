-- iTracePH database - 05 Views
-- Read-only views for screens whose numbers or lists are computed, so no derived data is stored twice.

CREATE VIEW v_user_display_names AS
SELECT u.user_id,
       COALESCE(p.full_name, rp.first_name || ' ' || rp.surname) AS display_name
  FROM users u
  LEFT JOIN personnel_profiles p ON p.user_id = u.user_id
  LEFT JOIN reporting_user_profiles rp ON rp.user_id = u.user_id;
COMMENT ON VIEW v_user_display_names IS 'Name shown for any account (Reporting User: first name and surname; personnel: full name).';

-- Reporting User Dashboard: Total counts every submitted report including Rejected; drafts and withdrawn reports are not counted.
CREATE VIEW v_reporting_user_counts AS
SELECT u.user_id,
       count(r.report_id) FILTER (WHERE r.status NOT IN ('draft', 'withdrawn'))      AS total,
       count(r.report_id) FILTER (WHERE r.status = 'needs_more_information')         AS needs_more_information,
       count(r.report_id) FILTER (WHERE r.status = 'resolved')                       AS resolved
  FROM users u
  LEFT JOIN reports r ON r.reporter_id = u.user_id
 WHERE u.role = 'reporting_user'
 GROUP BY u.user_id;
COMMENT ON VIEW v_reporting_user_counts IS 'Report summary counts on the Reporting User Dashboard.';

-- My Reports cards (drafts first, then Action needed, then most recently updated). Withdrawn reports are hidden.
CREATE VIEW v_my_reports AS
SELECT r.report_id, r.reporter_id, r.status, r.reference_no, r.title,
       c.name AS category, r.category_other_text,
       r.submitted_at, r.updated_at AS last_saved_at,
       (SELECT count(*) FROM evidence_files e WHERE e.report_id = r.report_id) AS evidence_count,
       ir.due_at AS response_deadline,
       CASE WHEN r.status = 'draft' THEN 0 WHEN r.status = 'needs_more_information' THEN 1 ELSE 2 END AS list_group
  FROM reports r
  LEFT JOIN incident_categories c ON c.category_id = r.category_id
  LEFT JOIN information_requests ir ON ir.report_id = r.report_id AND ir.responded_at IS NULL
 WHERE r.status <> 'withdrawn';
COMMENT ON VIEW v_my_reports IS 'Cards for My Reports: order by list_group, then last_saved_at DESC.';

CREATE VIEW v_status_timeline AS
SELECT e.report_id, e.event_id, e.event_type, e.status_after, e.message, e.created_at
  FROM report_events e
 WHERE e.visible_to_reporter;
COMMENT ON VIEW v_status_timeline IS 'Reporter''s Status Timeline: visible entries only, no officer names, no second-layer steps.';

CREATE VIEW v_officer_dashboard_counts AS
SELECT c.city_id, c.name AS city,
       count(r.report_id) FILTER (WHERE r.status = 'submitted')               AS submitted,
       count(r.report_id) FILTER (WHERE r.status = 'under_review')            AS under_review,
       count(r.report_id) FILTER (WHERE r.status = 'needs_more_information')  AS needs_more_information,
       count(r.report_id) FILTER (WHERE r.status = 'verified')                AS verified,
       count(r.report_id) FILTER (WHERE r.status = 'resolved')                AS resolved,
       count(r.report_id) FILTER (WHERE r.status = 'rejected')                AS rejected
  FROM cities c
  LEFT JOIN reports r ON r.city_id = c.city_id
 GROUP BY c.city_id, c.name;
COMMENT ON VIEW v_officer_dashboard_counts IS 'Six status tiles on the Personnel Dashboard, per assigned city.';

CREATE VIEW v_second_screening_queue AS
SELECT f.screening_id, r.report_id, r.reference_no, r.title, cat.name AS category,
       ci.name AS city, f.officer_id, n.display_name AS officer_name, f.screened_at
  FROM first_screenings f
  JOIN reports r ON r.report_id = f.report_id AND r.status = 'under_review'
  JOIN incident_categories cat ON cat.category_id = r.category_id
  JOIN cities ci ON ci.city_id = r.city_id
  JOIN v_user_display_names n ON n.user_id = f.officer_id
 WHERE NOT EXISTS (SELECT 1 FROM second_screenings s WHERE s.screening_id = f.screening_id);
COMMENT ON VIEW v_second_screening_queue IS 'Admin Second Screening list: reports that passed the officer''s 5 checks, all NCR cities. Order by screened_at (oldest first).';

CREATE VIEW v_admin_dashboard_counts AS
SELECT (SELECT count(*) FROM v_second_screening_queue)                                                AS pending_screenings,
       (SELECT count(*) FROM users WHERE role = 'authorized_officer')                                AS authorized_officers,
       (SELECT count(*) FROM users WHERE role IN ('reporting_user', 'authorized_officer') AND account_status = 'active')    AS active_users,
       (SELECT count(*) FROM users WHERE role IN ('reporting_user', 'authorized_officer') AND account_status = 'suspended') AS suspended_users;
COMMENT ON VIEW v_admin_dashboard_counts IS 'Admin Dashboard counts.';

CREATE VIEW v_user_management AS
SELECT u.user_id, u.role, n.display_name, u.email, u.contact_number, ci.name AS city,
       u.account_status, u.created_at AS joined_at,
       (SELECT count(*) FROM reports r WHERE r.reporter_id = u.user_id AND r.status NOT IN ('draft', 'withdrawn')) AS reports_filed,
       s.reason AS suspension_reason, s.changed_at AS suspended_at
  FROM users u
  JOIN v_user_display_names n ON n.user_id = u.user_id
  LEFT JOIN cities ci ON ci.city_id = u.city_id
  LEFT JOIN LATERAL (SELECT a.reason, a.changed_at FROM account_status_changes a
                      WHERE a.user_id = u.user_id AND a.new_status = 'suspended'
                      ORDER BY a.changed_at DESC LIMIT 1) s ON u.account_status = 'suspended'
 WHERE u.role IN ('reporting_user', 'authorized_officer');
COMMENT ON VIEW v_user_management IS 'User Management (Active and Suspended tabs) and User Details. Admin accounts are not listed.';

-- Related Incidents: verified reports that share the scammer contact number, minus dismissed pairs and reports already in the same case.
CREATE VIEW v_connection_suggestions AS
SELECT s.report_id AS source_report_id, s.reference_no AS source_reference_no,
       g.report_id AS suggested_report_id, g.reference_no AS suggested_reference_no,
       g.suspect_contact_number AS matched_contact_number,
       g.status AS suggested_status, gc.name AS suggested_city,
       (g.city_id = s.city_id) AS same_city
  FROM reports s
  JOIN reports g ON g.suspect_contact_number = s.suspect_contact_number
                AND g.report_id <> s.report_id
                AND g.status IN ('verified', 'resolved')
  JOIN cities gc ON gc.city_id = g.city_id
 WHERE s.status NOT IN ('draft', 'withdrawn', 'rejected')
   AND s.suspect_contact_number IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM suggestion_dismissals d
                    WHERE d.source_report_id = s.report_id AND d.suggested_report_id = g.report_id)
   AND NOT EXISTS (SELECT 1 FROM case_reports a JOIN case_reports b ON a.case_id = b.case_id
                    WHERE a.report_id = s.report_id AND b.report_id = g.report_id);
COMMENT ON VIEW v_connection_suggestions IS 'Possible connections by matching contact number. A suggestion never links or changes a report. same_city = FALSE opens the Limited Report View.';

-- Other-city view of a verified report (5.11), per the team decision of Dec 6. Never includes the Reporting User's
-- name, email or mobile number, and no title, time or amount lost.
CREATE VIEW v_limited_report_view AS
SELECT r.report_id, r.reference_no, r.status, cat.name AS category, r.description,
       (r.incident_at AT TIME ZONE 'Asia/Manila')::date AS incident_date,
       COALESCE(r.platform_other_text, r.incident_platform) AS place,
       ci.name AS handled_by_city,
       r.suspect_name, r.ewallet_provider AS suspect_account, r.suspect_link, r.suspect_contact_number,
       (SELECT count(*) FROM evidence_files e WHERE e.report_id = r.report_id) AS evidence_count
  FROM reports r
  JOIN incident_categories cat ON cat.category_id = r.category_id
  JOIN cities ci ON ci.city_id = r.city_id
 WHERE r.status IN ('verified', 'resolved');
COMMENT ON VIEW v_limited_report_view IS 'Limited Report View (5.11) for officers of other cities, per the team decision of Dec 6: reference number, category, description, incident date, place, handling city, suspect details (name, account, link, contact number) and the evidence preview. Verified and Resolved reports only. Never the reporter''s name, email or mobile number.';

CREATE VIEW v_incident_records AS
SELECT i.incident_no, i.created_at AS recorded_at, r.report_id, r.reference_no, cat.name AS category,
       r.title, r.status, r.submitted_at, r.city_id, n.display_name AS reporter_name, r.priority,
       (SELECT count(*) FROM evidence_files e WHERE e.report_id = r.report_id) AS evidence_count
  FROM incident_records i
  JOIN reports r ON r.report_id = i.report_id
  JOIN incident_categories cat ON cat.category_id = r.category_id
  JOIN v_user_display_names n ON n.user_id = r.reporter_id;
COMMENT ON VIEW v_incident_records IS 'Incident Records page (Verified and Resolved reports with an INC- number). Show reporter_name only for the officer''s own city.';
