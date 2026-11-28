import 'access_log_entry.dart';
import 'access_permission.dart';
import 'evidence_record.dart';

/// A report's evidence, who may open it, and its access log (Figma 6.10).
class EvidenceAccess {
  const EvidenceAccess({
    required this.reportReference,
    required this.reportTitle,
    required this.files,
    required this.permissions,
    required this.log,
  });

  /// For example "ITP-2026-0131".
  final String reportReference;

  /// For example "Fake loan app: upfront fee".
  final String reportTitle;
  final List<EvidenceRecord> files;
  final List<AccessPermission> permissions;

  /// Newest first.
  final List<AccessLogEntry> log;
}
