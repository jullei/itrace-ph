import '../../shared/models/report_status.dart';
import 'information_request.dart';

enum TimelineKind {
  submitted,
  underReview,
  needsMoreInformation,
  verified,
  resolved,
  rejected,
  other;

  String get label => switch (this) {
    TimelineKind.submitted => 'Submitted',
    TimelineKind.underReview => 'Under Review',
    TimelineKind.needsMoreInformation => 'Needs More Information',
    TimelineKind.verified => 'Verified',
    TimelineKind.resolved => 'Resolved',
    TimelineKind.rejected => 'Rejected',
    TimelineKind.other => 'Update',
  };

  static TimelineKind fromApi(String? s) => switch (s) {
    'submitted' => TimelineKind.submitted,
    'review_started' => TimelineKind.underReview,
    'under_review' => TimelineKind.underReview,
    'info_requested' => TimelineKind.needsMoreInformation,
    'needs_more_information' => TimelineKind.needsMoreInformation,
    'verified' => TimelineKind.verified,
    'resolved' => TimelineKind.resolved,
    'rejected' => TimelineKind.rejected,
    _ => TimelineKind.other,
  };
}

class TimelineEntry {
  const TimelineEntry({
    required this.kind,
    required this.at,
    this.message,
    this.request,
  });

  final TimelineKind kind;
  final DateTime at;
  final String? message;
  final InformationRequest? request;
}

class ReportRejection {
  const ReportRejection({required this.reason, required this.explanation});

  final String reason;
  final String explanation;
}

class ReportTimeline {
  const ReportTimeline({
    required this.id,
    required this.reference,
    required this.title,
    required this.status,
    required this.entries,
    required this.details,
    required this.evidenceCount,
    this.openRequest,
    this.rejection,
  });

  final String id;
  final String reference;
  final String title;
  final ReportStatus status;
  final List<TimelineEntry> entries;
  final TimelineDetails details;
  final int evidenceCount;
  final InformationRequest? openRequest;
  final ReportRejection? rejection;
}

class TimelineDetails {
  const TimelineDetails({
    required this.type,
    required this.occurredAt,
    this.where,
    this.evidenceSummary,
  });

  final String type;
  final DateTime occurredAt;
  final String? where;
  final String? evidenceSummary;
}
