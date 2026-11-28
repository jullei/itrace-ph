import 'access_log_entry.dart';
import 'access_permission.dart';
import 'evidence_access.dart';
import 'evidence_item.dart';
import 'evidence_record.dart';

// STATIC SAMPLE DATA copied from Figma 6.10, for frontend demonstration only.
// The files, people and log entries are fictional. Nothing is logged.
//
// It is the evidence of ITP-2026-0131, the anonymous report: the reporter
// appears only as "Reporter", with no name or contact.

/// The report whose evidence 6.10 shows when none is given, as from the
/// Access tab.
const String defaultEvidenceReference = 'ITP-2026-0131';

/// SAMPLE evidence and access for ITP-2026-0131.
///
/// Figma's newest entry is "Today, 10:40", so it is placed at 10:40 on the
/// day of [now]. The others keep their November 20 dates.
EvidenceAccess sampleEvidenceAccess(DateTime now) => EvidenceAccess(
  reportReference: defaultEvidenceReference,
  reportTitle: 'Fake loan app: upfront fee',
  files: const [
    EvidenceRecord(
      fileName: 'screenshot-1.png',
      kind: EvidenceKind.image,
      sizeBytes: 1200000,
    ),
    EvidenceRecord(
      fileName: 'screenshot-2.png',
      kind: EvidenceKind.image,
      sizeBytes: 980000,
    ),
    EvidenceRecord(
      fileName: 'payment-receipt.pdf',
      kind: EvidenceKind.document,
      sizeBytes: 340000,
    ),
  ],
  permissions: const [
    AccessPermission(
      id: 'reporter',
      role: AccessRole.reporter,
      name: 'Reporter',
      scope: 'Own report only',
      canOpen: true,
      isFixed: true,
    ),
    AccessPermission(
      id: 'officer-j-reyes',
      role: AccessRole.officer,
      name: 'J. Reyes',
      scope: 'Officer · assigned',
      canOpen: true,
      isFixed: false,
    ),
    AccessPermission(
      id: 'officer-l-cruz',
      role: AccessRole.officer,
      name: 'L. Cruz',
      scope: 'Officer · assigned',
      canOpen: true,
      isFixed: false,
    ),
    AccessPermission(
      id: 'admins',
      role: AccessRole.admin,
      name: 'Admins',
      scope: 'All reports',
      canOpen: true,
      isFixed: true,
    ),
  ],
  log: [
    AccessLogEntry(
      actor: 'J. Reyes',
      action: AccessAction.openedFile,
      fileName: 'screenshot-1.png',
      at: DateTime(now.year, now.month, now.day, 10, 40),
    ),
    AccessLogEntry(
      actor: 'L. Cruz',
      action: AccessAction.viewedReport,
      at: DateTime(2026, 11, 20, 16, 12),
    ),
    AccessLogEntry(
      actor: 'J. Tan',
      action: AccessAction.blocked,
      at: DateTime(2026, 11, 20, 9, 3),
    ),
  ],
);
