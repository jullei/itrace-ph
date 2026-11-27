import '../../shared/models/report_status.dart';
import 'case_report.dart';
import 'evidence_item.dart';
import 'reporter_view.dart';

/// A report as an officer sees it, with the reporter shown or hidden by
/// role (Figma 6.7 and 6.8).
class ReportAccess {
  const ReportAccess({
    required this.reference,
    required this.title,
    required this.date,
    required this.status,
    required this.account,
    required this.description,
    required this.reporter,
    required this.fileCount,
    this.evidence = const [],
  });

  /// For example "ITP-2026-0098".
  final String reference;
  final String title;
  final DateTime date;
  final ReportStatus status;

  /// The scammer's account named in the report, for example "@fastloan.ph".
  final String account;
  final String description;
  final ReporterView reporter;

  /// How many files the report has, even when they are not listed here.
  final int fileCount;

  /// The files an officer can preview on this screen. Empty when they are
  /// opened elsewhere, as for anonymous reports.
  final List<EvidenceItem> evidence;

  bool get isAnonymous => reporter is HiddenReporter;

  /// For example "Nov 10".
  String get shortDate => '${CaseReport.months[date.month - 1]} ${date.day}';

  /// For example "Nov 10, 2026".
  String get longDate => '$shortDate, ${date.year}';

  /// For example "3 files".
  String get filesLabel => fileCount == 1 ? '1 file' : '$fileCount files';
}
