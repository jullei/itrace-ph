-- Admin screens (Slot 4, Final Paper 2.3.4.4 and 5.3.23; Figma 4.23-4.43).
--
-- The Admin works through these functions only. Each one checks that the
-- signed-in person is the active Admin with an open 15-minute session:
-- 42501 when not, 28000 when the session has ended (the app then shows
-- Session expired, Figma 4.43).
--
-- * admin_account, admin_dashboard: name, email, the four counts and the
--   oldest report waiting for final review (Figma 4.23-4.25, 4.42).
-- * admin_second_screening_queue, admin_screening_details,
--   admin_decide_screening: Second Screening (Figma 4.26-4.33). Approving
--   makes the report Verified; returning keeps it Under Review and sends the
--   reason to the officer. The rules themselves are the existing triggers on
--   second_screenings.
-- * admin_user_list, admin_suspend_account, admin_reactivate_account: User
--   Management (Figma 4.34-4.38). Suspending also ends the account's open
--   sessions, so access is removed right away.
-- * admin_officer_list, admin_add_officer: Officer Accounts (Figma
--   4.39-4.41). The new officer has no password; the app then sends the
--   set-password email through Supabase Auth.
--
-- Evidence files are opened through Supabase Storage, whose rules already
-- let the Admin open every report's evidence (fn_can_open_evidence).

-- ---------------------------------------------------------------------
-- 1. The signed-in Admin, or an error
-- ---------------------------------------------------------------------
CREATE FUNCTION fn_require_admin_session() RETURNS UUID
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = public AS $$
BEGIN
    IF auth.uid() IS NULL OR NOT fn_account_usable() THEN
        RAISE EXCEPTION 'No active account is signed in' USING ERRCODE = 'insufficient_privilege';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM users WHERE user_id = auth.uid() AND role = 'admin') THEN
        RAISE EXCEPTION 'Only the Admin can open the Admin screens' USING ERRCODE = 'insufficient_privilege';
    END IF;
    IF NOT fn_session_active() THEN
        RAISE EXCEPTION 'The session has expired. Log in again'
            USING ERRCODE = 'invalid_authorization_specification';
    END IF;
    RETURN auth.uid();
END $$;

-- One report of the Second Screening list, as JSON.
CREATE FUNCTION fn_admin_queue_item(q v_second_screening_queue) RETURNS JSONB
LANGUAGE sql STABLE SET search_path = public AS $$
    SELECT jsonb_build_object(
        'screening_id', q.screening_id, 'report_id', q.report_id,
        'reference_no', q.reference_no, 'title', q.title, 'category', q.category,
        'city', q.city, 'officer_name', q.officer_name, 'screened_at', q.screened_at)
$$;

-- ---------------------------------------------------------------------
-- 2. Account and Dashboard
-- ---------------------------------------------------------------------
CREATE FUNCTION admin_account() RETURNS JSONB
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = public AS $$
DECLARE v_admin UUID := fn_require_admin_session();
BEGIN
    RETURN (SELECT jsonb_build_object('name', n.display_name, 'email', u.email)
              FROM users u JOIN v_user_display_names n ON n.user_id = u.user_id
             WHERE u.user_id = v_admin);
END $$;
COMMENT ON FUNCTION admin_account() IS
    'Admin Account (Figma 4.42): the signed-in Admin''s name and email.';

CREATE FUNCTION admin_dashboard() RETURNS JSONB
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = public AS $$
DECLARE
    v_result JSONB := admin_account();
BEGIN
    RETURN v_result
        || (SELECT jsonb_build_object(
                'pending_screenings', c.pending_screenings,
                'authorized_officers', c.authorized_officers,
                'active_users', c.active_users,
                'suspended_users', c.suspended_users)
              FROM v_admin_dashboard_counts c)
        || jsonb_build_object('oldest',
               (SELECT fn_admin_queue_item(q) FROM v_second_screening_queue q
                 ORDER BY q.screened_at, q.reference_no LIMIT 1));
END $$;
COMMENT ON FUNCTION admin_dashboard() IS
    'Admin Dashboard (Figma 4.23): name, email, the four counts and the oldest report waiting for final review (null when none).';

-- ---------------------------------------------------------------------
-- 3. Second Screening
-- ---------------------------------------------------------------------
CREATE FUNCTION admin_second_screening_queue() RETURNS JSONB
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = public AS $$
BEGIN
    PERFORM fn_require_admin_session();
    RETURN COALESCE(
        (SELECT jsonb_agg(fn_admin_queue_item(q) ORDER BY q.screened_at, q.reference_no)
           FROM v_second_screening_queue q),
        '[]'::jsonb);
END $$;
COMMENT ON FUNCTION admin_second_screening_queue() IS
    'Second Screening (Figma 4.26): reports that passed the officer''s five checks, all NCR cities, oldest first.';

CREATE FUNCTION admin_screening_details(p_screening_id UUID) RETURNS JSONB
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = public AS $$
DECLARE v_result JSONB;
BEGIN
    PERFORM fn_require_admin_session();
    SELECT jsonb_build_object(
               'screening_id', q.screening_id, 'report_id', r.report_id,
               'reference_no', r.reference_no, 'status', r.status,
               'category', q.category, 'title', r.title, 'description', r.description,
               'incident_at', r.incident_at, 'city', q.city,
               'officer_name', q.officer_name, 'screened_at', q.screened_at,
               'checks', jsonb_build_array(
                   f.chk_information_reviewed, f.chk_evidence_examined, f.chk_details_complete,
                   f.chk_incident_legitimate, f.chk_report_relevant),
               -- Name and city only: the Reporting User's contact details
               -- are not shown (Final Paper 2.3.4.4.2).
               'reporter_name', n.display_name, 'reporter_city', rc.name,
               'evidence', COALESCE(
                   (SELECT jsonb_agg(jsonb_build_object(
                               'evidence_id', e.evidence_id, 'file_name', e.file_name,
                               'file_type', e.file_type, 'file_size_bytes', e.file_size_bytes,
                               'storage_key', e.storage_key, 'uploaded_at', e.uploaded_at)
                           ORDER BY e.uploaded_at, e.file_name)
                      FROM evidence_files e WHERE e.report_id = r.report_id),
                   '[]'::jsonb))
      INTO v_result
      FROM v_second_screening_queue q
      JOIN first_screenings f ON f.screening_id = q.screening_id
      JOIN reports r ON r.report_id = q.report_id
      JOIN users ru ON ru.user_id = r.reporter_id
      JOIN v_user_display_names n ON n.user_id = r.reporter_id
      LEFT JOIN cities rc ON rc.city_id = ru.city_id
     WHERE q.screening_id = p_screening_id;
    IF v_result IS NULL THEN
        RAISE EXCEPTION 'This report is no longer waiting for second screening'
            USING ERRCODE = 'no_data_found';
    END IF;
    RETURN v_result;
END $$;
COMMENT ON FUNCTION admin_screening_details(UUID) IS
    'Screening Details (Figma 4.28): the report, the first screening with its five checks, the evidence files and the Reporting User''s name and city.';

CREATE FUNCTION admin_decide_screening(
    p_screening_id UUID,
    p_decision TEXT,
    p_reason TEXT DEFAULT NULL,
    p_note TEXT DEFAULT NULL)
RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
    v_admin  UUID := fn_require_admin_session();
    v_reason TEXT := NULLIF(btrim(p_reason), '');
    v_note   TEXT := NULLIF(btrim(p_note), '');
    v_item   JSONB;
    v_report UUID;
BEGIN
    IF p_decision NOT IN ('approved', 'returned') OR p_decision IS NULL THEN
        RAISE EXCEPTION 'The decision must be approved or returned' USING ERRCODE = 'check_violation';
    END IF;
    IF p_decision = 'returned' THEN
        IF v_reason IS NULL THEN
            RAISE EXCEPTION 'Choose a reason' USING ERRCODE = 'check_violation';
        END IF;
        IF v_note IS NULL THEN
            RAISE EXCEPTION 'Write a note to the officer' USING ERRCODE = 'check_violation';
        END IF;
        IF char_length(v_reason) > 100 OR char_length(v_note) > 500 THEN
            RAISE EXCEPTION 'The reason can have up to 100 characters and the note up to 500'
                USING ERRCODE = 'check_violation';
        END IF;
    ELSE
        v_reason := NULL;
        v_note := NULL;
    END IF;

    SELECT fn_admin_queue_item(q), q.report_id INTO v_item, v_report
      FROM v_second_screening_queue q WHERE q.screening_id = p_screening_id;
    IF v_item IS NULL THEN
        RAISE EXCEPTION 'This report is no longer waiting for second screening'
            USING ERRCODE = 'no_data_found';
    END IF;

    BEGIN
        INSERT INTO second_screenings (screening_id, admin_id, decision, return_reason, return_note)
        VALUES (p_screening_id, v_admin, p_decision, v_reason, v_note);
    EXCEPTION WHEN unique_violation THEN
        -- Decided at the same moment from another device.
        RAISE EXCEPTION 'This report is no longer waiting for second screening'
            USING ERRCODE = 'no_data_found';
    END;

    RETURN v_item || jsonb_build_object(
        'decision', p_decision,
        'status', (SELECT status FROM reports WHERE report_id = v_report),
        'reporter_name', (SELECT n.display_name FROM reports r
                            JOIN v_user_display_names n ON n.user_id = r.reporter_id
                           WHERE r.report_id = v_report));
END $$;
COMMENT ON FUNCTION admin_decide_screening(UUID, TEXT, TEXT, TEXT) IS
    'Approve as Verified (Figma 4.31) or Return to Officer with a reason and a note (Figma 4.32). Approving notifies the Reporting User and the officer; returning notifies the officer.';

-- ---------------------------------------------------------------------
-- 4. User Management
-- ---------------------------------------------------------------------
CREATE FUNCTION fn_admin_user(p_user UUID) RETURNS JSONB
LANGUAGE sql STABLE SET search_path = public AS $$
    SELECT jsonb_build_object(
        'user_id', m.user_id, 'role', m.role, 'name', m.display_name, 'email', m.email,
        'contact_number', m.contact_number, 'city', m.city, 'status', m.account_status,
        'joined_at', m.joined_at, 'reports_filed', m.reports_filed,
        'suspension_reason', m.suspension_reason, 'suspended_at', m.suspended_at)
      FROM v_user_management m WHERE m.user_id = p_user
$$;

CREATE FUNCTION admin_user_list() RETURNS JSONB
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = public AS $$
BEGIN
    PERFORM fn_require_admin_session();
    RETURN COALESCE(
        (SELECT jsonb_agg(fn_admin_user(m.user_id)
                ORDER BY m.account_status, m.suspended_at DESC NULLS LAST, lower(m.display_name), m.email)
           FROM v_user_management m),
        '[]'::jsonb);
END $$;
COMMENT ON FUNCTION admin_user_list() IS
    'User Management (Figma 4.34-4.36): every Reporting User and Authorized Officer, active and suspended. Admin accounts are not listed.';

CREATE FUNCTION admin_suspend_account(p_user_id UUID, p_reason TEXT, p_details TEXT DEFAULT NULL)
RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
    v_admin   UUID := fn_require_admin_session();
    v_reason  TEXT := NULLIF(btrim(p_reason), '');
    v_details TEXT := NULLIF(btrim(p_details), '');
BEGIN
    IF v_reason IS NULL THEN
        RAISE EXCEPTION 'Choose a reason' USING ERRCODE = 'check_violation';
    END IF;
    -- Figma 4.37: details are required when the reason is Other.
    IF v_reason ILIKE 'Other%' AND v_details IS NULL THEN
        RAISE EXCEPTION 'Add details for this reason' USING ERRCODE = 'check_violation';
    END IF;
    IF char_length(v_reason) > 100 OR char_length(COALESCE(v_details, '')) > 500 THEN
        RAISE EXCEPTION 'The reason can have up to 100 characters and the details up to 500'
            USING ERRCODE = 'check_violation';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM v_user_management WHERE user_id = p_user_id) THEN
        RAISE EXCEPTION 'This account cannot be managed here' USING ERRCODE = 'no_data_found';
    END IF;

    INSERT INTO account_status_changes (user_id, new_status, reason, details, changed_by)
    VALUES (p_user_id, 'suspended', v_reason, v_details, v_admin);
    -- Access ends right away (Figma 4.36): open sessions are closed.
    UPDATE user_sessions SET ended_at = now() WHERE user_id = p_user_id AND ended_at IS NULL;
    RETURN fn_admin_user(p_user_id);
END $$;
COMMENT ON FUNCTION admin_suspend_account(UUID, TEXT, TEXT) IS
    'Suspend Account (Figma 4.37): a reason is required; details are optional except for Other. The account''s reports stay in the system.';

CREATE FUNCTION admin_reactivate_account(p_user_id UUID) RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE v_admin UUID := fn_require_admin_session();
BEGIN
    IF NOT EXISTS (SELECT 1 FROM v_user_management WHERE user_id = p_user_id) THEN
        RAISE EXCEPTION 'This account cannot be managed here' USING ERRCODE = 'no_data_found';
    END IF;
    INSERT INTO account_status_changes (user_id, new_status, changed_by)
    VALUES (p_user_id, 'active', v_admin);
    RETURN fn_admin_user(p_user_id);
END $$;
COMMENT ON FUNCTION admin_reactivate_account(UUID) IS
    'Reactivate (Figma 4.38): the account can log in again and moves back to the Active tab.';

-- ---------------------------------------------------------------------
-- 5. Officer Accounts
-- ---------------------------------------------------------------------
CREATE FUNCTION admin_officer_list() RETURNS JSONB
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = public AS $$
BEGIN
    PERFORM fn_require_admin_session();
    RETURN COALESCE(
        (SELECT jsonb_agg(jsonb_build_object(
                    'user_id', u.user_id, 'name', p.full_name, 'email', u.email,
                    'contact_number', u.contact_number, 'city', c.name,
                    'status', u.account_status)
                ORDER BY p.created_at, u.email)
           FROM users u
           JOIN personnel_profiles p ON p.user_id = u.user_id
           JOIN cities c ON c.city_id = u.city_id
          WHERE u.role = 'authorized_officer'),
        '[]'::jsonb);
END $$;
COMMENT ON FUNCTION admin_officer_list() IS
    'Officer Accounts (Figma 4.39): every Authorized Officer with the assigned NCR city.';

CREATE FUNCTION admin_add_officer(
    p_full_name TEXT,
    p_email TEXT,
    p_contact_number TEXT,
    p_city TEXT)
RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
    v_admin  UUID := fn_require_admin_session();
    v_name   TEXT := btrim(p_full_name);
    v_email  TEXT := lower(btrim(p_email));
    v_mobile TEXT := regexp_replace(COALESCE(p_contact_number, ''), '\s', '', 'g');
    v_city   SMALLINT;
    v_id     UUID := gen_random_uuid();
BEGIN
    IF COALESCE(v_name, '') = '' OR char_length(v_name) > 100
       OR v_name !~ '^[[:alpha:]][[:alpha:] .''-]*$' THEN
        RAISE EXCEPTION 'Enter the full name using letters only (up to 100 characters)'
            USING ERRCODE = 'check_violation';
    END IF;
    IF COALESCE(v_email, '') !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' OR char_length(v_email) > 254 THEN
        RAISE EXCEPTION 'Enter a valid email address' USING ERRCODE = 'check_violation';
    END IF;
    IF v_mobile !~ '^[0-9]{11}$' THEN
        RAISE EXCEPTION 'Mobile number must be exactly 11 digits' USING ERRCODE = 'check_violation';
    END IF;
    SELECT city_id INTO v_city FROM cities WHERE name = p_city;
    IF v_city IS NULL THEN
        RAISE EXCEPTION 'Choose a city within NCR' USING ERRCODE = 'check_violation';
    END IF;
    IF EXISTS (SELECT 1 FROM users WHERE email = v_email)
       OR EXISTS (SELECT 1 FROM auth.users WHERE lower(email) = v_email) THEN
        RAISE EXCEPTION 'This email is already registered. Use another email.'
            USING ERRCODE = 'unique_violation';
    END IF;

    -- The Supabase Auth user, with no password: the officer sets one from
    -- the email (no temporary password, Final Paper 2.3.4.4.4). The role in
    -- the app metadata tells the sign-up rule (trg_auth_user_sync) to leave
    -- this account alone. Empty token fields are what Supabase Auth expects
    -- for a user it did not create.
    INSERT INTO auth.users (
        instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
        raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
        confirmation_token, recovery_token, email_change_token_new, email_change)
    VALUES (
        '00000000-0000-0000-0000-000000000000', v_id, 'authenticated', 'authenticated',
        v_email, '', now(),
        jsonb_build_object('provider', 'email', 'providers', jsonb_build_array('email'),
                           'role', 'authorized_officer'),
        '{}'::jsonb, now(), now(), '', '', '', '');
    INSERT INTO auth.identities (provider_id, user_id, identity_data, provider, created_at, updated_at)
    VALUES (v_id::text, v_id,
            jsonb_build_object('sub', v_id::text, 'email', v_email, 'email_verified', TRUE),
            'email', now(), now());

    INSERT INTO users (user_id, role, email, contact_number, city_id, email_verified_at)
    VALUES (v_id, 'authorized_officer', v_email, v_mobile, v_city, now());
    INSERT INTO personnel_profiles (user_id, full_name, created_by)
    VALUES (v_id, v_name, v_admin);

    RETURN jsonb_build_object('user_id', v_id, 'name', v_name, 'email', v_email,
                              'contact_number', v_mobile, 'city', p_city, 'status', 'active');
END $$;
COMMENT ON FUNCTION admin_add_officer(TEXT, TEXT, TEXT, TEXT) IS
    'Add Officer (Figma 4.40): creates an Authorized Officer with an official email, mobile number and assigned NCR city, and no password.';

-- ---------------------------------------------------------------------
-- 6. Who may call what
-- ---------------------------------------------------------------------
REVOKE EXECUTE ON FUNCTION
    fn_require_admin_session(), fn_admin_queue_item(v_second_screening_queue), fn_admin_user(UUID),
    admin_account(), admin_dashboard(), admin_second_screening_queue(),
    admin_screening_details(UUID), admin_decide_screening(UUID, TEXT, TEXT, TEXT),
    admin_user_list(), admin_suspend_account(UUID, TEXT, TEXT), admin_reactivate_account(UUID),
    admin_officer_list(), admin_add_officer(TEXT, TEXT, TEXT, TEXT)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION
    admin_account(), admin_dashboard(), admin_second_screening_queue(),
    admin_screening_details(UUID), admin_decide_screening(UUID, TEXT, TEXT, TEXT),
    admin_user_list(), admin_suspend_account(UUID, TEXT, TEXT), admin_reactivate_account(UUID),
    admin_officer_list(), admin_add_officer(TEXT, TEXT, TEXT, TEXT)
  TO authenticated;
