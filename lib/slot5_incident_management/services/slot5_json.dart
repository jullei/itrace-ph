import '../../shared/models/report_status.dart';
import '../models/dashboard_summary.dart';
import '../models/evidence_file.dart';
import '../models/incident_details.dart';
import '../models/incident_record.dart';
import '../models/incident_report.dart';
import '../models/personnel_notification.dart';
import '../models/progress_event.dart';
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

  /// The value as text, or null if it is missing or blank.
  static String? _text(Object? v) {
    if (v is! String) return null;
    final String t = v.trim();
    return t.isEmpty ? null : t;
  }

  /// "4800.00" -> "4,800", "4800.5" -> "4,800.50". Null if there is no amount.
  static String? _amount(Object? v) {
    final num? n = v is num ? v : num.tryParse('${v ?? ''}');
    if (n == null) return null;
    final bool whole = n == n.truncate();
    final String fixed = n.toStringAsFixed(whole ? 0 : 2);
    final List<String> parts = fixed.split('.');
    final String grouped = parts.first.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (m) => ',',
    );
    return parts.length > 1 ? '$grouped.${parts[1]}' : grouped;
  }

  /// The category name. For "Other (Specify)" the officer sees what the
  /// Reporting User typed.
  static String _category(Map<String, dynamic> j) {
    final String name = (j['category'] as String?) ?? '';
    final String? typed = _text(j['category_other_text']);
    return name.startsWith('Other') && typed != null ? typed : name;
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
      category: _category(j),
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
            storageKey: e['storage_key'] is String &&
                    (e['storage_key'] as String).isNotEmpty
                ? e['storage_key'] as String
                : null,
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
      city: city.isEmpty ? null : city,
      platform: platform.isEmpty ? null : platform,
      scammerContact: _text(r['suspect_contact_number']),
      ewallet: _text(r['ewallet_provider']),
      suspectName: _text(r['suspect_name']),
      suspectLink: _text(r['suspect_link']),
      amountLost: _amount(r['amount_lost']),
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

  /// One row of GET /api/slot6/incident-records, or null for a row without an
  /// INC- number or with a status personnel do not see.
  static IncidentRecord? incidentRecord(Map<String, dynamic> j) {
    final ReportStatus? status = ReportStatus.fromApi(j['status'] as String?);
    final String number = (j['incident_no'] as String?) ?? '';
    if (status == null || number.isEmpty) return null;
    return IncidentRecord(
      incidentNumber: number,
      report: IncidentReport(
        reference: (j['reference_no'] as String?) ?? '',
        status: status,
        title: (j['title'] as String?) ?? '',
        category: _category(j),
        dateLabel: dateLabel(j['recorded_at']),
        reporterName: (j['reporter_name'] as String?) ?? '',
        description: (j['description'] as String?) ?? '',
        fileCount: (j['evidence_count'] as num?)?.toInt() ?? 0,
      ),
    );
  }

  /// The Incident Management details of a live record. The database keeps no
  /// subcategory, tags or assignee for an incident yet, so the screen says so.
  static IncidentDetails incidentDetails(String incidentNumber) =>
      IncidentDetails(
        incidentNumber: incidentNumber,
        subcategory: 'Not recorded',
        tags: 'None',
        assigneeName: 'Not assigned yet',
        assigneeUnit: '',
        assignedLabel: '',
        assignmentStatus: '',
      );

  /// One row of GET /reports/:id/history as a progress event. The history
  /// does not say who acted, so the author is the role.
  static ProgressEvent progressEvent(Map<String, dynamic> j) {
    final ReportStatus? after = ReportStatus.fromApi(
      j['status_after'] as String?,
    );
    final String type = ((j['event_type'] as String?) ?? '')
        .replaceAll('_', ' ')
        .trim();
    final String title =
        after?.label ??
        (type.isEmpty ? 'Update' : '${type[0].toUpperCase()}${type.substring(1)}');
    return ProgressEvent(
      title: title,
      description: (j['message'] as String?) ?? '',
      author: 'Authorized personnel',
      dateLabel: dateLabel(j['created_at']),
      timeLabel: timeLabel(j['created_at']),
    );
  }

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
