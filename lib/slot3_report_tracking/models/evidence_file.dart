class EvidenceFile {
  const EvidenceFile({
    required this.name,
    required this.extension,
    required this.sizeBytes,
    this.path,
    this.bytes,
  });
  final String name, extension;
  final int sizeBytes;
  final String? path;
  final List<int>? bytes;
}
