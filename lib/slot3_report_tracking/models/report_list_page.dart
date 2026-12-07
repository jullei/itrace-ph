import 'draft_report.dart';
import 'tracked_report.dart';

class ReportListPage {
  const ReportListPage({
    required this.reports,
    required this.drafts,
    required this.totalCount,
    required this.actionNeededCount,
    required this.hasMore,
  });
  final List<TrackedReport> reports;
  final List<DraftReport> drafts;
  final int totalCount, actionNeededCount;
  final bool hasMore;
}
