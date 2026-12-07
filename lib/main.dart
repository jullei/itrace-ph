import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/itrace_app.dart';
import 'shared/config/backend_config.dart';
import 'slot1_public_access/services/account_service.dart';
import 'slot1_public_access/services/scam_alert_source.dart';
import 'slot1_public_access/services/supabase_account_service.dart';
import 'slot1_public_access/services/supabase_scam_alert_source.dart';
import 'slot4_dashboards_reporting_guide_settings/services/admin_source.dart';
import 'slot4_dashboards_reporting_guide_settings/services/password_change_service.dart';
import 'slot4_dashboards_reporting_guide_settings/services/reporting_dashboard_source.dart';
import 'slot4_dashboards_reporting_guide_settings/services/reporting_profile_source.dart';
import 'slot4_dashboards_reporting_guide_settings/services/supabase_admin_source.dart';
import 'slot4_dashboards_reporting_guide_settings/services/supabase_password_change_service.dart';
import 'slot4_dashboards_reporting_guide_settings/services/supabase_reporting_dashboard_source.dart';
import 'slot4_dashboards_reporting_guide_settings/services/supabase_reporting_profile_source.dart';

/// Entry point of iTrace PH. Keep this file small.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (BackendConfig.isConfigured) {
    await Supabase.initialize(
      url: BackendConfig.supabaseUrl,
      publishableKey: BackendConfig.supabasePublicKey,
      // Sessions are kept in memory only: closing the app signs out, as the
      // 15-minute session rule expects.
      authOptions: const FlutterAuthClientOptions(
        localStorage: EmptyLocalStorage(),
        // Codes are typed into the app, so no browser redirect flow.
        authFlowType: AuthFlowType.implicit,
      ),
    );
    accountService = SupabaseAccountService(Supabase.instance.client);
    scamAlertSource = SupabaseScamAlertSource(Supabase.instance.client);
    reportingDashboardSource = SupabaseReportingDashboardSource(
      Supabase.instance.client,
    );
    reportingProfileSource = SupabaseReportingProfileSource(
      Supabase.instance.client,
    );
    passwordChangeService = SupabasePasswordChangeService(
      Supabase.instance.client,
    );
    adminSource = SupabaseAdminSource(Supabase.instance.client);
  }
  runApp(const ITraceApp());
}
