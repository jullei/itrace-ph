import '../models/evidence_file.dart';
import '../models/evidence_request_context.dart';
import '../models/evidence_sent.dart';
import '../models/information_request.dart';
import '../models/staged_evidence.dart';
import 'evidence_storage.dart';
import 'tracking_api.dart';

abstract interface class EvidenceResponseSource {
  Future<EvidenceRequestContext> loadRequest(String id);
  Future<StagedEvidence> stageFile(
    EvidenceFile file, {
    String? reportId,
    required void Function(double) onProgress,
  });
  Future<EvidenceSent> submit({
    required String reportId,
    required String requestId,
    required List<StagedEvidence> files,
    required String note,
  });
}

class SampleEvidenceResponseSource implements EvidenceResponseSource {
  @override
  Future<EvidenceRequestContext> loadRequest(String id) async {
    await Future<void>.delayed(const Duration(milliseconds: 180));
    return EvidenceRequestContext(
      reference: 'ITP-2026-0118',
      request: InformationRequest(
        id: 'sample-request-1',
        reason: 'Missing payment proof',
        infoNeeded: 'Please provide a screenshot of the transaction receipt.',
        guidanceMessage: 'Keep the transaction reference visible.',
        requestedAt: DateTime(2026, 12, 7),
        dueAt: DateTime(2026, 12, 10),
      ),
    );
  }

  @override
  Future<StagedEvidence> stageFile(
    EvidenceFile file, {
    String? reportId,
    required void Function(double) onProgress,
  }) async {
    onProgress(.25);
    await Future<void>.delayed(const Duration(milliseconds: 150));
    onProgress(.7);
    await Future<void>.delayed(const Duration(milliseconds: 150));
    onProgress(1);
    return StagedEvidence(
      name: file.name,
      extension: file.extension,
      sizeBytes: file.sizeBytes,
      uploadToken: 'sample-${file.name}',
    );
  }

  @override
  Future<EvidenceSent> submit({
    required String reportId,
    required String requestId,
    required List<StagedEvidence> files,
    required String note,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    return EvidenceSent(
      reference: 'ITP-2026-0118',
      fileCount: files.length,
      newStatus: null,
    );
  }
}

class HttpEvidenceResponseSource implements EvidenceResponseSource {
  @override
  Future<EvidenceRequestContext> loadRequest(String id) async {
    final j = await TrackingApi.get('/reports/$id/evidence-request');
    final r = (j['report'] as Map).cast<String, dynamic>();
    return EvidenceRequestContext(
      reference: '${r['reference_no'] ?? ''}',
      request: InformationRequest.fromJson(
        (j['request'] as Map).cast<String, dynamic>(),
      ),
    );
  }

  @override
  Future<StagedEvidence> stageFile(
    EvidenceFile file, {
    String? reportId,
    required void Function(double) onProgress,
  }) async {
    // The file goes to Supabase Storage now; the API gets its storage path
    // as upload_token when the user presses Submit.
    onProgress(.1);
    final String path = await EvidenceStorage.upload(
      file,
      reportId ?? 'unassigned',
    );
    onProgress(1);
    return StagedEvidence(
      name: file.name,
      extension: file.extension,
      sizeBytes: file.sizeBytes,
      uploadToken: path,
    );
  }

  @override
  Future<EvidenceSent> submit({
    required String reportId,
    required String requestId,
    required List<StagedEvidence> files,
    required String note,
  }) async {
    final j = await TrackingApi.post('/reports/$reportId/evidence-response', {
      'request_id': requestId,
      'note': note,
      'files': [for (final f in files) f.toJson()],
    });
    return EvidenceSent(
      reference: '${j['reference_no'] ?? ''}',
      fileCount: (j['file_count'] as num?)?.toInt() ?? files.length,
      newStatus: null,
    );
  }
}

final EvidenceResponseSource evidenceResponseSource = TrackingApi.isLive
    ? HttpEvidenceResponseSource()
    : SampleEvidenceResponseSource();
