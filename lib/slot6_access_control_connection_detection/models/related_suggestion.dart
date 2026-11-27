import 'match_confidence.dart';

/// A report that may be related to the one being checked.
class RelatedSuggestion {
  const RelatedSuggestion({
    required this.reference,
    required this.title,
    required this.dateLabel,
    required this.confidence,
    required this.matchReasons,
  });

  /// For example "ITP-2026-0098".
  final String reference;
  final String title;

  /// Short date, for example "Nov 10".
  final String dateLabel;
  final MatchConfidence confidence;

  /// Why it was suggested, for example "Same account".
  final List<String> matchReasons;
}
