/// One incident type from the database (`incident_categories`).
class IncidentCategory {
  const IncidentCategory({
    required this.id,
    required this.name,
    required this.requiresSpecification,
  });

  factory IncidentCategory.fromJson(Map<String, dynamic> json) =>
      IncidentCategory(
        id: json['category_id'] as int,
        name: json['name'] as String,
        requiresSpecification: json['requires_specification'] == true,
      );

  final int id;
  final String name;

  /// True only for "Other (Specify)".
  final bool requiresSpecification;
}

class CityOption {
  const CityOption({required this.id, required this.name});

  factory CityOption.fromJson(Map<String, dynamic> json) =>
      CityOption(id: json['city_id'] as int, name: json['name'] as String);

  final int id;
  final String name;
}

/// What the form needs from the server: choices and limits.
class ReportFormMeta {
  const ReportFormMeta({
    required this.categories,
    required this.cities,
    required this.platforms,
    required this.ewallets,
  });

  factory ReportFormMeta.fromJson(Map<String, dynamic> json) => ReportFormMeta(
    categories: [
      for (final Object? c in json['categories'] as List<dynamic>)
        IncidentCategory.fromJson(c! as Map<String, dynamic>),
    ],
    cities: [
      for (final Object? c in json['cities'] as List<dynamic>)
        CityOption.fromJson(c! as Map<String, dynamic>),
    ],
    platforms: List<String>.from(json['platforms'] as List<dynamic>),
    ewallets: List<String>.from(json['ewallets'] as List<dynamic>),
  );

  final List<IncidentCategory> categories;
  final List<CityOption> cities;
  final List<String> platforms;
  final List<String> ewallets;
}

enum EvidenceState { uploading, uploaded, failed }

/// A file on the Add Evidence list.
class EvidenceItem {
  EvidenceItem({
    required this.localId,
    required this.name,
    required this.type,
    required this.sizeBytes,
    this.state = EvidenceState.uploading,
    this.progress = 0,
    this.serverId,
  });

  final int localId;
  final String name;

  /// PNG, JPG or PDF.
  final String type;
  final int sizeBytes;
  EvidenceState state;

  /// 0 to 1 while uploading.
  double progress;
  String? serverId;

  bool cancelled = false;

  /// "1.2 MB" or "640 KB".
  String get sizeLabel => sizeBytes >= 1024 * 1024
      ? '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB'
      : '${(sizeBytes / 1024).ceil()} KB';
}

/// A file chosen on the phone, before it is checked or uploaded.
class PickedEvidence {
  const PickedEvidence({required this.name, required this.bytes});

  final String name;
  final List<int> bytes;
}

/// What the server answered to Submit.
class SubmissionResult {
  const SubmissionResult({
    required this.reportId,
    required this.referenceNo,
    required this.submittedAt,
  });

  factory SubmissionResult.fromJson(Map<String, dynamic> json) =>
      SubmissionResult(
        reportId: json['report_id'] as String,
        referenceNo: json['reference_no'] as String,
        submittedAt: DateTime.parse(json['submitted_at'] as String).toLocal(),
      );

  final String reportId;
  final String referenceNo;
  final DateTime submittedAt;
}

/// Month and time text used on the form, the review and the receipt.
abstract final class ReportDates {
  static const List<String> _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  /// "Nov" for month 11.
  static String monthName(int month) => _months[month - 1];

  /// "Nov 21, 2026".
  static String date(DateTime d) => '${_months[d.month - 1]} ${d.day}, ${d.year}';

  /// "8:15 PM".
  static String time(DateTime d) {
    final int h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final String m = d.minute.toString().padLeft(2, '0');
    return '$h:$m ${d.hour < 12 ? 'AM' : 'PM'}';
  }

  /// "Nov 21, 2026 · 8:15 PM".
  static String dateTime(DateTime d) => '${date(d)} · ${time(d)}';
}
