import 'match_confidence.dart';

/// A report grouped in a case.
class CaseReport {
  const CaseReport({
    required this.reference,
    required this.title,
    required this.date,
    required this.reporterName,
    this.isAnonymous = false,
    this.isOriginal = false,
    this.confidence,
  });

  /// For example "ITP-2026-0098".
  final String reference;
  final String title;

  /// Used for the date label and the case's date span.
  final DateTime date;

  /// Who reported it, for example "Ana R.". Not an assigned officer.
  final String reporterName;
  final bool isAnonymous;

  /// The report the case started from.
  final bool isOriginal;

  /// How likely it belongs to the case. Null for the original report.
  final MatchConfidence? confidence;

  /// Short month names, as Figma writes dates.
  static const List<String> months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  /// For example "Nov 12".
  String get dateLabel => '${months[date.month - 1]} ${date.day}';
}
