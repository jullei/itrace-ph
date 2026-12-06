import '../../shared/models/report_status.dart';
import '../models/dashboard_summary.dart';
import '../models/evidence_file.dart';
import '../models/incident_report.dart';
import '../models/personnel_notification.dart';
import '../models/report_action_models.dart';
import '../models/report_details.dart';

/// Turns the backend's JSON into this app's models. Pure functions.
class Slot5Json {
  const Slot5Json._();

  static const List<String> _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec', //
  ];

  /// Philippine time is UTC+8 all year.
  static DateTime? _manila(Object? iso) {
    if (iso is! String) return null;
    final DateTime? parsed = DateTime.tryParse(iso);
    return parsed?.toUtc().add(const Duration(hours: 8));
  }

  /// "Nov 21, 2026", or an empty text if there is no date.
  static String dateLabel(Object? iso) {
    final DateTime? d = _manila(iso);
    return d == null ? '' : '${_months[d.month - 1]} ${d.day}, ${d.year}';
  }

  /// "Nov 21, 2026, 8:15 PM".
  static String dateTimeLabel(Object? iso) {
    final DateTime? d = _manila(iso);
    if (d == null) return '';
    final int hour12 = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final String minute = d.minute.toString().padLeft(2, '0');
    final String period = d.hour < 12 ? 'AM' : 'PM';
    return '${dateLabel(iso)}, $hour12:$minute $period';
  }

  /// "J. Reyes" -> "JR".
  static String initials(String name) {
    final List<String> words = name
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return '';
    final String first = words.first[0];
    return words.length == 1 ? first : '$first${words.last[0]}';
  }

  /// One row of GET /reports, or null for a status personnel do not see.
  static IncidentReport? report(Map<String, dynamic> j) {
    final ReportStatus? status = ReportStatus.fromApi(j['status'] as String?);
    if (status == null) return null;
    final Object? priority = j['priority'];
    return IncidentReport(
      reference: (j['reference_no'] as String?) ?? '',
      status: status,
      title: (j['title'] as String?) ?? '',
      category: (j['category'] as String?) ?? '',
      dateLabel: dateLabel(j['submitted_at']),
      reporterName: (j['reporter_name'] as String?) ?? '',
      description: (j['description'] as String?) ?? '',
      fileCount: (j['file_count'] as num?)?.toInt() ?? 0,
      priority: priority is String && priority.isNotEmpty ? priority : null,
    );
  }

  /// GET /reports/:id -> details.
  static ReportDetails details(Map<String, dynamic> j) {
    final Map<String, dynamic> r = (j['report'] as Map).cast<String, dynamic>();
    final List<EvidenceFile> files = [
      for (final Object? e in (j['evidence'] as List? ?? const []))
        if (e is Map<String, dynamic>)
          EvidenceFile(
            name: (e['file_name'] as String?) ?? '',
            type: (e['file_type'] as String?) ?? '',
            uploadedLabel: dateLabel(e['uploaded_at']),
            addedAfterRequest: e['added_after_request'] == true,
          ),
    ];
    final String platform =
        (r['platform_other_text'] as String?) ??
        (r['incident_platform'] as String?) ??
        '';
    final String city = (r['city'] as String?) ?? '';
    return ReportDetails(
      reference: (r['reference_no'] as String?) ?? '',
      incidentTime: dateTimeLabel(r['incident_at']),
      incidentPlace: [platform, city].where((s) => s.isNotEmpty).join(', '),
      reporterEmail: (r['reporter_email'] as String?) ?? '',
      reporterPhone: (r['reporter_phone'] as String?) ?? '',
      reporterNote: 'Reporting User',
      evidenceLabels: [
        for (final EvidenceFile f in files)
          f.name.replaceFirst(RegExp(r'\.[^.]+$'), ''),
      ],
      evidenceFiles: files,
    );
  }

  /// GET /dashboard counts, in the paper's status order.
  static List<StatusCount> statusCounts(Map<String, dynamic>? counts) => [
    for (final ReportStatus s in ReportStatus.values)
      StatusCount(
        status: s,
        label: s.label,
        // Postgres counts arrive as text.
        count: int.tryParse('${counts?[s.apiValue] ?? 0}') ?? 0,
      ),
  ];

  /// "10:25 AM".
  static String timeLabel(Object? iso) {
    final DateTime? d = _manila(iso);
    if (d == null) return '';
    final int hour12 = d.hour % 12 == 0 ? 12 : d.hour % 12;
    return '$hour12:${d.minute.toString().padLeft(2, '0')} '
        '${d.hour < 12 ? 'AM' : 'PM'}';
  }

  static HistoryEntry historyEntry(Map<String, dynamic> j) => HistoryEntry(
    message: (j['message'] as String?) ?? '',
    dateLabel: dateLabel(j['created_at']),
    timeLabel: timeLabel(j['created_at']),
  );

  static DateTime? dateTime(Object? iso) =>
      iso is String ? DateTime.tryParse(iso)?.toLocal() : null;

  static PersonnelNotification notification(Map<String, dynamic> j) {
    final String type = (j['type'] as String?) ?? '';
    return PersonnelNotification(
      id: (j['notification_id'] as String?) ?? '',
      kind: type == 'possible_connection'
          ? NotificationKind.relatedIncidents
          : NotificationKind.newReport,
      title: (j['title'] as String?) ?? '',
      message: (j['body'] as String?) ?? '',
      receivedAt:
          DateTime.tryParse((j['created_at'] as String?) ?? '')?.toLocal() ??
          DateTime.now(),
      reportReference: (j['reference_no'] as String?) ?? '',
      isUnread: j['read_at'] == null,
    );
  }
}
