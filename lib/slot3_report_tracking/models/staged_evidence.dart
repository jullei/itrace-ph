class StagedEvidence {
  const StagedEvidence({
    required this.name,
    required this.extension,
    required this.sizeBytes,
    this.storageKey,
  });
  final String name, extension;
  final int sizeBytes;
  final String? storageKey;
  Map<String, dynamic> toJson() => {
    'file_name': name,
    'file_type': extension.toUpperCase() == 'JPEG'
        ? 'JPG'
        : extension.toUpperCase(),
    'file_size_bytes': sizeBytes,
    'storage_key': storageKey,
  };
}
