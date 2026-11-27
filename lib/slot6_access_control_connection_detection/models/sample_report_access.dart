import '../../shared/models/report_status.dart';
import 'evidence_item.dart';
import 'report_access.dart';
import 'reporter_view.dart';

// STATIC SAMPLE DATA copied from Figma 6.7 and 6.8, for frontend
// demonstration only. The people, phone number and files are fictional.
//
// ITP-2026-0131 is the same sample report as Incident Records' INC-00131.
// As it is anonymous, it has no reporter details at all.

/// The officer viewing reports in this demo, as in Figma 6.7.
const String sampleViewingOfficer = 'J. Reyes';

/// SAMPLE reports, by reference.
final Map<String, ReportAccess> sampleReportAccess = {
  'ITP-2026-0098': ReportAccess(
    reference: 'ITP-2026-0098',
    title: 'Instant loan fee scam',
    date: DateTime.utc(2026, 11, 10),
    status: ReportStatus.verified,
    account: '@fastloan.ph',
    description: 'Asked for a ₱2,000 “insurance fee” before release.',
    reporter: const VisibleReporter(
      name: 'Ana R.',
      // Figma's fictional number, already partly masked.
      phone: '+63 917 ••• 4821',
    ),
    fileCount: 3,
    evidence: const [
      EvidenceItem(
        fileName: 'screenshot-1.png',
        shortLabel: 'screenshot-1',
        kind: EvidenceKind.image,
      ),
      EvidenceItem(
        fileName: 'screenshot-2.png',
        shortLabel: 'screenshot-2',
        kind: EvidenceKind.image,
      ),
      EvidenceItem(
        fileName: 'receipt.pdf',
        shortLabel: 'receipt.pdf',
        kind: EvidenceKind.document,
      ),
    ],
  ),
  'ITP-2026-0131': ReportAccess(
    reference: 'ITP-2026-0131',
    title: 'Fake loan app: upfront fee',
    date: DateTime.utc(2026, 11, 12),
    status: ReportStatus.verified,
    account: '@fastloan.ph',
    description:
        'Offered an instant loan, then asked for a ₱1,500 processing fee '
        'before release.',
    reporter: const HiddenReporter(),
    fileCount: 3,
  ),
};
