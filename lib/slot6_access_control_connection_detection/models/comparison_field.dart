import 'comparison_verdict.dart';

/// One row of the comparison: the same field in both reports.
class ComparisonField {
  const ComparisonField({
    required this.label,
    required this.verdict,
    required this.thisValue,
    required this.matchValue,
    this.detail,
  });

  /// For example "Account".
  final String label;
  final ComparisonVerdict verdict;

  /// Shown after the verdict, for example "2 days" in "Close · 2 days".
  final String? detail;

  /// The value in the report being checked.
  final String thisValue;

  /// The value in the suggested match.
  final String matchValue;

  String get verdictText =>
      detail == null ? verdict.label : '${verdict.label} · $detail';
}
