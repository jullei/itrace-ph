import 'dart:async';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../shared/services/backend_session.dart';
import '../models/evidence_file.dart';
import 'tracking_exception.dart';

/// Uploads evidence files to Supabase Storage (same bucket as Slot 2's
/// report evidence), using the signed-in user's token.
///
/// Needs the keys from env/supabase.json (SUPABASE_URL, SUPABASE_ANON_KEY).
/// If Slot 2 uses a different bucket name or path rule, change [bucket] and
/// [objectPath] below to match it.
class EvidenceStorage {
  EvidenceStorage._();

  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  /// Bucket that Slot 2 already uses for report evidence.
  static const String bucket = String.fromEnvironment(
    'EVIDENCE_BUCKET',
    defaultValue: 'report-evidence',
  );

  static http.Client client = http.Client();

  /// `<reportId>/<timestamp>_<safe file name>`; letters, digits . _ - only,
  /// so the path is always valid in a URL.
  static String objectPath(String reportId, String fileName) {
    final String safe = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    return '$reportId/${DateTime.now().millisecondsSinceEpoch}_$safe';
  }

  static String contentType(String extension) => switch (extension) {
    'png' => 'image/png',
    'jpg' || 'jpeg' => 'image/jpeg',
    'pdf' => 'application/pdf',
    _ => 'application/octet-stream',
  };

  /// Uploads [file] and returns the object path inside [bucket]. That path is
  /// what the API receives as `upload_token`.
  static Future<String> upload(EvidenceFile file, String reportId) async {
    final String? token = BackendSession.token;
    if (token == null) {
      throw const TrackingException(
        TrackingFailure.sessionExpired,
        'Your session has ended. Please sign in again.',
      );
    }
    if (supabaseUrl.isEmpty || anonKey.isEmpty) {
      throw const TrackingException(
        TrackingFailure.other,
        'File storage is not configured. Run with '
        '--dart-define-from-file=env/supabase.json.',
      );
    }
    final List<int>? bytes = file.bytes;
    if (bytes == null) {
      throw const TrackingException(
        TrackingFailure.other,
        'The file could not be read. Choose it again.',
      );
    }
    final String path = objectPath(reportId, file.name);
    final Uri uri = Uri.parse('$supabaseUrl/storage/v1/object/$bucket/$path');
    try {
      final http.Response response = await client
          .post(
            uri,
            headers: {
              'Authorization': 'Bearer $token',
              'apikey': anonKey,
              'Content-Type': contentType(file.extension),
              'x-upsert': 'false',
            },
            body: Uint8List.fromList(bytes),
          )
          .timeout(const Duration(seconds: 60));
      if (response.statusCode >= 200 && response.statusCode < 300) return path;
      if (response.statusCode == 401) {
        throw const TrackingException(
          TrackingFailure.sessionExpired,
          'Your session has ended. Please sign in again.',
        );
      }
      throw const TrackingException(
        TrackingFailure.connection,
        'Unable to upload the file.',
      );
    } on TrackingException {
      rethrow;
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
