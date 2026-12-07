import 'evidence_item.dart';

/// One evidence file of a report, as listed in Figma 6.10. It describes a
/// file; it contains none.
class EvidenceRecord {
  const EvidenceRecord({
    required this.fileName,
    required this.kind,
    required this.sizeBytes,
    this.storageKey,
  });

  /// For example "screenshot-1.png".
  final String fileName;
  final EvidenceKind kind;
  final int sizeBytes;

  /// Where the real file is kept in Storage. Null for sample files.
  final String? storageKey;

  /// For example "1.2 MB" or "980 KB", in decimal units as Figma shows.
  String get sizeLabel {
    if (sizeBytes >= 1000000) {
      final String megabytes = (sizeBytes / 1000000).toStringAsFixed(1);
      return '${megabytes.endsWith('.0') ? megabytes.substring(0, megabytes.length - 2) : megabytes} MB';
    }
    return '${(sizeBytes / 1000).round()} KB';
  }

  /// For example "1.2 MB · PNG".
  String get details => '$sizeLabel · ${kind.typeLabel}';
}
