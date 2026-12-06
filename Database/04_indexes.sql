-- iTracePH database - 04 Indexes
-- Primary keys and UNIQUE constraints already have indexes. These cover the joins, lists and searches the screens use.

-- Partial UNIQUE indexes that carry business rules
CREATE UNIQUE INDEX uq_verification_codes_one_active
    ON verification_codes (subject_email, purpose)
    WHERE consumed_at IS NULL AND invalidated_at IS NULL;          -- only the most recent code is valid
CREATE UNIQUE INDEX uq_information_requests_one_open
    ON information_requests (report_id)
    WHERE responded_at IS NULL;                                      -- one open request per report at a time
CREATE UNIQUE INDEX uq_case_reports_one_original
    ON case_reports (case_id)
    WHERE is_original;                                               -- one Original report per case

-- Accounts
CREATE INDEX ix_users_role_status        ON users (role, account_status);          -- User Management tabs, dashboard counts
CREATE INDEX ix_users_city               ON users (city_id);                       -- officers of a city
CREATE INDEX ix_users_contact_number     ON users (contact_number);                -- registration restriction check
CREATE INDEX ix_asc_user_time            ON account_status_changes (user_id, changed_at DESC);
CREATE INDEX ix_verification_codes_user  ON verification_codes (user_id);
CREATE INDEX ix_password_history_user    ON password_history (user_id);
CREATE INDEX ix_user_sessions_user       ON user_sessions (user_id, expires_at DESC);

-- Reports
CREATE INDEX ix_reports_reporter_status  ON reports (reporter_id, status);         -- My Reports, dashboard counts
CREATE INDEX ix_reports_city_status      ON reports (city_id, status, submitted_at DESC); -- Incident Reports list, officer counts
CREATE INDEX ix_reports_category         ON reports (category_id);
CREATE INDEX ix_reports_suspect_contact  ON reports (suspect_contact_number)
    WHERE suspect_contact_number IS NOT NULL;                        -- connection detection and cross-city search
CREATE INDEX ix_reports_suspect_name     ON reports (lower(suspect_name))
    WHERE suspect_name IS NOT NULL;                                  -- cross-city search by suspect name
CREATE INDEX ix_evidence_files_report    ON evidence_files (report_id);
CREATE INDEX ix_evidence_files_request   ON evidence_files (request_id) WHERE request_id IS NOT NULL;
CREATE INDEX ix_information_requests_rep ON information_requests (report_id, requested_at DESC);
CREATE INDEX ix_information_requests_due ON information_requests (due_at) WHERE responded_at IS NULL; -- deadline job
CREATE INDEX ix_first_screenings_report  ON first_screenings (report_id, screened_at DESC);
CREATE INDEX ix_first_screenings_officer ON first_screenings (officer_id);
CREATE INDEX ix_second_screenings_admin  ON second_screenings (admin_id);
CREATE INDEX ix_report_rejections_reason ON report_rejections (reason_id);
CREATE INDEX ix_report_events_report     ON report_events (report_id, created_at);  -- Status Timeline, Incident History

-- Cases and suggestions
CREATE INDEX ix_case_assignees_officer   ON case_assignees (officer_id);
CREATE INDEX ix_sd_suggested             ON suggestion_dismissals (suggested_report_id);

-- Access, audit, notifications, public content
CREATE INDEX ix_evidence_access_officer  ON evidence_access (officer_id);
CREATE INDEX ix_audit_logs_report_time   ON audit_logs (report_id, created_at DESC);   -- Access Log
CREATE INDEX ix_audit_logs_actor         ON audit_logs (actor_id);
CREATE INDEX ix_notifications_recipient  ON notifications (recipient_id, created_at DESC);
CREATE INDEX ix_notifications_unread     ON notifications (recipient_id) WHERE read_at IS NULL; -- bell count
CREATE INDEX ix_scam_alerts_published    ON scam_alerts (category_id, updated_at DESC) WHERE is_published;
