import 'information_request.dart';

/// How a row of the Status Timeline is drawn.
enum TimelineRowState {
  /// A step that happened: filled circle with a check.
  done,

  /// The current step is waiting for something (Needs More Information,
  /// Verified): ring.
  awaiting,

  /// The report was rejected: red X.
  rejected,

  /// A step that has not happened yet: dimmed, "Upcoming".
  pending,
}

/// One row of the Status Timeline, ready to draw.
class TimelineRow {
  const TimelineRow({
    required this.title,
    required this.state,
    this.detail,
    this.note,
    this.request,
    this.isCurrent = false,
  });

  /// For example "Needs More Information (request 2)".
  final String title;

  /// For example "Nov 13 · 2:05 PM · Review started", or "Upcoming".
  final String? detail;

  /// An extra line for the current step, for example
  /// "An Authorized Officer is reviewing your report."
  final String? note;

  final TimelineRowState state;

  /// The latest step. The current status is highlighted.
  final bool isCurrent;

  /// The pink request card. Set only for a request that is still waiting
  /// for an answer.
  final InformationRequest? request;
}
