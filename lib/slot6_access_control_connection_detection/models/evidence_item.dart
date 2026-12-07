/// What kind of file a piece of evidence is.
enum EvidenceKind {
  image('PNG'),
  document('PDF');

  const EvidenceKind(this.typeLabel);

  /// For example "PNG".
  final String typeLabel;
}

/// One evidence file of a report. It describes a file; it contains none.
class EvidenceItem {
  const EvidenceItem({
    required this.fileName,
    required this.shortLabel,
    required this.kind,
    this.storageKey,
  });

  /// For example "screenshot-1.png".
  final String fileName;

  /// Shown on its chip, for example "screenshot-1".
  final String shortLabel;
  final EvidenceKind kind;

  /// Where the real file is kept in Storage. Null for sample files.
  final String? storageKey;
}
