/// One file attached to a report. It describes a file; it contains none.
class EvidenceFile {
  const EvidenceFile({
    required this.name,
    required this.type,
    required this.uploadedLabel,
  });

  final String name;

  /// For example "PNG".
  final String type;

  /// Upload date as text, for example "Nov 21, 2026".
  final String uploadedLabel;

  String get description => '$type · Uploaded $uploadedLabel';
}
