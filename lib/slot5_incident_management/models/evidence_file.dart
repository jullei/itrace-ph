/// One file attached to a report. It describes a file; it contains none.
class EvidenceFile {
  const EvidenceFile({
    required this.name,
    required this.type,
    required this.uploadedLabel,
    this.addedAfterRequest = false,
  });

  final String name;

  /// For example "PNG".
  final String type;

  /// Upload date as text, for example "Nov 21, 2026".
  final String uploadedLabel;

  /// True when the reporter sent this file in answer to an information request.
  final bool addedAfterRequest;

  String get description => '$type · Uploaded $uploadedLabel';
}
