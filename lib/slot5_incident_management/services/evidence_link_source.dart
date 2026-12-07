import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/evidence_file.dart';

/// Gives a short-lived link to a real evidence file.
///
/// Live mode uses the officer's own signed-in Supabase session, so Storage
/// decides who may open the file (fn_can_open_evidence_object). Sample files
/// have no storage key and no link.
abstract class EvidenceLinkSource {
  /// Null when the file has no real copy. Throws [EvidenceLinkFailure] when
  /// it cannot be opened.
  Future<Uri?> link(EvidenceFile file);
}

class EvidenceLinkFailure implements Exception {
  const EvidenceLinkFailure();
  @override
  String toString() => "This file can't be opened.";
}

class SampleEvidenceLinkSource implements EvidenceLinkSource {
  const SampleEvidenceLinkSource();
  @override
  Future<Uri?> link(EvidenceFile file) async => null;
}

class SupabaseEvidenceLinkSource implements EvidenceLinkSource {
  const SupabaseEvidenceLinkSource();

  static const int _seconds = 300;

  @override
  Future<Uri?> link(EvidenceFile file) async {
    final String? key = file.storageKey;
    if (key == null) return null;
    try {
      final String url = await Supabase.instance.client.storage
          .from('evidence')
          .createSignedUrl(key, _seconds)
          .timeout(const Duration(seconds: 20));
      return Uri.parse(url);
    } catch (_) {
      throw const EvidenceLinkFailure();
    }
  }
}

/// Tests replace this.
EvidenceLinkSource evidenceLinkSource = const bool.hasEnvironment('SLOT5_API_URL')
    ? SupabaseEvidenceLinkSource()
    : SampleEvidenceLinkSource();
