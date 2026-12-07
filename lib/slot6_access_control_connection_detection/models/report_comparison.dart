import 'comparison_field.dart';
import 'match_confidence.dart';

/// A report compared with one suggested match, field by field.
class ReportComparison {
  const ReportComparison({
    required this.thisReference,
    required this.matchReference,
    required this.confidence,
    required this.fields,
    this.caseNumber,
    this.isLinkable = false,
  });

  /// The case the suggested match is already in, if any. Confirming the
  /// link adds this report to it.
  final String? caseNumber;

  /// True when the backend says the link can be confirmed: into the match's
  /// existing case, or by starting a new case.
  final bool isLinkable;

  /// The report being checked, for example "ITP-2026-0131".
  final String thisReference;

  /// The suggested match, for example "ITP-2026-0098".
  final String matchReference;
  final MatchConfidence confidence;
  final List<ComparisonField> fields;

  int get matchCount => fields.where((field) => field.verdict.isMatch).length;

  /// For example "3 of 6 fields match".
  String get matchSummary => '$matchCount of ${fields.length} fields match';
}
