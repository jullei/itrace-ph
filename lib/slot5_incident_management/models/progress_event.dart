/// One entry in an incident's progress timeline.
class ProgressEvent {
  const ProgressEvent({
    required this.title,
    required this.description,
    required this.author,
    required this.dateLabel,
    required this.timeLabel,
  });

  /// For example "Investigation started".
  final String title;
  final String description;

  /// Who did it, for example "Officer J. Reyes".
  final String author;

  /// For example "Nov 21, 2026".
  final String dateLabel;

  /// For example "10:25 AM".
  final String timeLabel;

  /// For example "Officer J. Reyes · Nov 21, 2026 · 10:25 AM".
  String get detailsLabel => '$author · $dateLabel · $timeLabel';
}
