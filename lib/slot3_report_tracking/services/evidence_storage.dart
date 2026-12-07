import 'dart:async';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/evidence_file.dart';
import 'tracking_exception.dart';

/// Uploads evidence files to the private Supabase Storage bucket `evidence`
/// with the signed-in user's own session (supabase/README.md, section 6).
///
/// Path: `<user id>/<timestamp>.<ext>`. The path is what the API receives as
/// `storage_key`.
class EvidenceStorage {
  EvidenceStorage._();

  static const String bucket = 'evidence';

  /// Tests can swap in a fake client; the app uses Supabase.instance.client.
  static SupabaseClient? clientOverride;
  static SupabaseClient get _db => clientOverride ?? Supabase.instance.client;

  /// `<user id>/<timestamp>.<ext>` (ext is png, jpg, jpeg or pdf).
  static String objectPath(String userId, String extension) =>
      '$userId/${DateTime.now().microsecondsSinceEpoch}.'
      '${extension.toLowerCase()}';

  static String contentType(String extension) =>
      switch (extension.toLowerCase()) {
        'png' => 'image/png',
        'jpg' || 'jpeg' => 'image/jpeg',
        'pdf' => 'application/pdf',
        _ => 'application/octet-stream',
      };

  /// Uploads [file] and returns its path inside [bucket].
  static Future<String> upload(EvidenceFile file) async {
    final String? userId = _db.auth.currentUser?.id;
    if (userId == null) {
      throw const TrackingException(
        TrackingFailure.sessionExpired,
        'Your session has ended. Please sign in again.',
      );
    }
    final List<int>? bytes = file.bytes;
    if (bytes == null) {
      throw const TrackingException(
        TrackingFailure.other,
        'The file could not be read. Choose it again.',
      );
    }
    final String path = objectPath(userId, file.extension);
    try {
      await _db.storage
          .from(bucket)
          .uploadBinary(
            path,
            Uint8List.fromList(bytes),
            fileOptions: FileOptions(contentType: contentType(file.extension)),
          )
          .timeout(const Duration(seconds: 60));
      return path;
    } on StorageException catch (e) {
      // 401/403: not signed in, or the account is suspended or locked.
      if (e.statusCode == '401' || e.statusCode == '403') {
        throw const TrackingException(
          TrackingFailure.sessionExpired,
          'Your session has ended. Please sign in again.',
        );
      }
      throw const TrackingException(
        TrackingFailure.connection,
        'Unable to upload the file.',
      );
    } on TimeoutException {
      throw const TrackingException(
        TrackingFailure.connection,
        'The upload timed out.',
      );
    } catch (_) {
      throw const TrackingException(
        TrackingFailure.connection,
        'Cannot reach the server. Check your connection and try again.',
      );
    }
  }
}
