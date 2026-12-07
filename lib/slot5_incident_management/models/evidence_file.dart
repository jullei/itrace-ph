/// One file attached to a report. It describes a file; it contains none.
class EvidenceFile {
  const EvidenceFile({
    required this.name,
    required this.type,
    required this.uploadedLabel,
    this.addedAfterRequest = false,
    this.storageKey,
  });

  final String name;

  /// For example "PNG".
  final String type;

  /// Upload date as text, for example "Nov 21, 2026".
  final String uploadedLabel;

  /// True when the reporter sent this file in answer to an information request.
  final bool addedAfterRequest;

  /// Where the real file is kept in Storage. Null for sample files.
  final String? storageKey;

  bool get isImage => type.toUpperCase() == 'PNG' || type.toUpperCase() == 'JPG' || type.toUpperCase() == 'JPEG';

  String get description => '$type · Uploaded $uploadedLabel';
}
