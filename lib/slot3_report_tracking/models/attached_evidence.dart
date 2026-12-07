import 'evidence_file.dart';
import 'staged_evidence.dart';

class AttachedEvidence {
  const AttachedEvidence({
    required this.id,
    required this.file,
    this.progress = 0,
    this.staged,
  });
  final int id;
  final EvidenceFile file;
  final double progress;
  final StagedEvidence? staged;
  bool get isUploading => staged == null;
  AttachedEvidence copyWith({double? progress, StagedEvidence? staged}) =>
      AttachedEvidence(
        id: id,
        file: file,
        progress: progress ?? this.progress,
        staged: staged ?? this.staged,
      );
}
