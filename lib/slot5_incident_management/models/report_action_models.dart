/// One of the 6 rejection reasons (backend GET /rejection-reasons).
class RejectionReason {
  const RejectionReason({
    required this.id,
    required this.name,
    required this.description,
  });

  final int id;
  final String name;
  final String description;
}

/// What the server answered after an action really succeeded.
class ActionOutcome {
  const ActionOutcome({this.dueAt, this.outcomeMessage});

  /// Request Information: the end of the reporter's 3-day response window.
  final DateTime? dueAt;

  /// Resolve: the message the reporter sees (the standard one if none was
  /// written).
  final String? outcomeMessage;
}

/// One step of a report's history (backend GET /reports/:id/history).
class HistoryEntry {
  const HistoryEntry({
    required this.message,
    required this.dateLabel,
    required this.timeLabel,
  });

  final String message;
  final String dateLabel;
  final String timeLabel;
}
