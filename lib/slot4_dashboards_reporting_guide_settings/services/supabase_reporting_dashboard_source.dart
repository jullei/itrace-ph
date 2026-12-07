import 'package:supabase_flutter/supabase_flutter.dart';

import '../../shared/models/report_status.dart';
import '../../slot1_public_access/models/account.dart';
import '../models/reporting_dashboard.dart';
import 'reporting_dashboard_source.dart';

/// Reads the dashboard from Supabase, as the signed-in Reporting User.
///
/// The database's access rules return only the user's own profile, reports
/// and notifications (supabase/README.md, section 6), so nothing here
/// filters by user.
class SupabaseReportingDashboardSource implements ReportingDashboardSource {
  SupabaseReportingDashboardSource(
    this._client, {
    this._timeout = const Duration(seconds: 15),
  });

  final SupabaseClient _client;

  /// How long loading may take before the dashboard shows the connection
  /// problem with Retry. Without it, a request lost on the way leaves the
  /// dashboard loading forever.
  final Duration _timeout;

  /// The bell shows "99+" above 99, so counting further is not needed.
  static const int _unreadLimit = 100;

  @override
  Future<ReportingDashboard> load(AccountProfile? profile) async {
    final List<dynamic> results = await Future.wait<dynamic>([
      _client
          .from('reporting_user_profiles')
          .select('first_name, surname')
          .maybeSingle(),
      _client
          .from('v_reporting_user_counts')
          .select('total, needs_more_information, resolved')
          .maybeSingle(),
      _client
          .from('v_my_reports')
          .select('report_id, reference_no, response_deadline')
          .eq('list_group', 1)
          .order('response_deadline', ascending: true),
      _client
          .from('v_my_reports')
          .select('report_id, category, last_saved_at')
          .eq('status', 'draft')
          .order('last_saved_at', ascending: false)
          .limit(1),
      _client
          .from('v_my_reports')
          .select(
            'report_id, title, reference_no, status, category, last_saved_at',
          )
          .neq('status', 'draft')
          .order('last_saved_at', ascending: false)
          .limit(1),
      _client
          .from('notifications')
          .select('notification_id')
          .isFilter('read_at', null)
          .limit(_unreadLimit),
    ]).timeout(_timeout);

    final Map<String, dynamic>? names = results[0] as Map<String, dynamic>?;
    final Map<String, dynamic>? counts = results[1] as Map<String, dynamic>?;
    final List<dynamic> action = results[2] as List<dynamic>;
    final List<dynamic> drafts = results[3] as List<dynamic>;
    final List<dynamic> recent = results[4] as List<dynamic>;
    final List<dynamic> unread = results[5] as List<dynamic>;

    final List<String> fallback = (profile?.name ?? '').trim().split(
      RegExp(r'\s+'),
    );
    return ReportingDashboard(
      firstName: (names?['first_name'] as String?) ?? fallback.first,
      surname:
          (names?['surname'] as String?) ??
          (fallback.length > 1 ? fallback.last : ''),
      total: _int(counts?['total']),
      needsMoreInformation: _int(counts?['needs_more_information']),
      resolved: _int(counts?['resolved']),
      unreadNotifications: unread.length,
      actionNeeded: [
        for (final row in action.cast<Map<String, dynamic>>())
          ActionNeededReport(
            reportId: row['report_id'] as String,
            referenceNo: (row['reference_no'] as String?) ?? '',
            responseDeadline: _time(row['response_deadline']),
          ),
      ],
      draft: drafts.isEmpty
          ? null
          : _draft(drafts.first as Map<String, dynamic>),
      recent: recent.isEmpty
          ? null
          : _recent(recent.first as Map<String, dynamic>),
    );
  }

  static DraftSummary _draft(Map<String, dynamic> row) => DraftSummary(
    reportId: row['report_id'] as String,
    category: row['category'] as String?,
    lastSaved: _time(row['last_saved_at']) ?? DateTime.now(),
  );

  static RecentReport? _recent(Map<String, dynamic> row) {
    final ReportStatus? status = ReportStatus.fromApi(row['status'] as String?);
    if (status == null) return null;
    return RecentReport(
      reportId: row['report_id'] as String,
      title: (row['title'] as String?) ?? '',
      referenceNo: (row['reference_no'] as String?) ?? '',
      updatedAt: _time(row['last_saved_at']) ?? DateTime.now(),
      status: status,
      category: row['category'] as String?,
    );
  }

  static int _int(Object? value) => switch (value) {
    final int number => number,
    final num number => number.toInt(),
    final String text => int.tryParse(text) ?? 0,
    _ => 0,
  };

  static DateTime? _time(Object? value) =>
      value is String ? DateTime.tryParse(value) : null;
}
