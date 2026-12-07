import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../shared/services/backend_session.dart';
import '../../shared/utils/app_exception.dart';
import '../models/report_form_models.dart';

/// An error from the Slot 2 backend, with what the form needs to react.
class Slot2Exception extends AppException {
  const Slot2Exception(
    super.message, {
    this.fields = const {},
    this.isNetwork = false,
  });

  /// Field name -> message, from a 422 `validation_failed` answer.
  final Map<String, String> fields;

  /// True when the server could not be reached (shows the "couldn't submit"
  /// screen on Submit and a retry on uploads).
  final bool isNetwork;
}

/// Calls the Slot 2 backend (`/api/slot2`, see backend/README.md).
///
/// The token is the one Slot 1 gives [BackendSession] at log in. For
/// development you can run with `--dart-define=SLOT2_TOKEN=dev-reporter-token`
/// and `--dart-define=SLOT2_API_URL=http://10.0.2.2:3000` (Android emulator).
class Slot2Api {
  const Slot2Api._();

  /// One server for every slot: the same SLOT5_API_URL that env/supabase.json
  /// gives the officer screens (and Slots 3 and 6). SLOT2_API_URL still wins
  /// if you set it on purpose. Without this fallback the form submitted to
  /// http://localhost:3000 while the officer read a different server, so a
  /// submitted report never showed up on the officer side.
  static String baseUrl = const String.fromEnvironment(
    'SLOT2_API_URL',
    defaultValue: String.fromEnvironment(
      'SLOT5_API_URL',
      defaultValue: 'http://localhost:3000',
    ),
  );
  static const String _devToken = String.fromEnvironment('SLOT2_TOKEN');

  /// Replaceable in tests.
  static http.Client client = http.Client();

  static const Duration _timeout = Duration(seconds: 20);

  static String? get _token {
    final String? t = BackendSession.token;
    if (t != null) return t;
    return _devToken.isEmpty ? null : _devToken;
  }

  static Future<ReportFormMeta> meta() async =>
      ReportFormMeta.fromJson(await _json('GET', '/meta'));

  /// Creates the draft ([id] null) or updates it. Returns the draft's id.
  static Future<String> saveDraft(String? id, Map<String, dynamic> form) async {
    final Map<String, dynamic> json = await _json(
      id == null ? 'POST' : 'PUT',
      id == null ? '/drafts' : '/drafts/$id',
      body: form,
    );
    return (json['report']! as Map<String, dynamic>)['report_id']! as String;
  }

  /// One of the user's own drafts: `report` (the saved fields) and
  /// `evidence` (its files). 404 when it is not theirs; 409 when it was
  /// submitted in the meantime.
  static Future<Map<String, dynamic>> getDraft(String id) =>
      _json('GET', '/drafts/$id');

  static Future<void> deleteDraft(String id) =>
      _json('DELETE', '/drafts/$id');

  static Future<SubmissionResult> submit(String id) async =>
      SubmissionResult.fromJson(await _json('POST', '/drafts/$id/submit'));

  static Future<void> removeEvidence(String id, String evidenceId) =>
      _json('DELETE', '/drafts/$id/evidence/$evidenceId');

  /// Uploads one file, reporting progress 0..1. Returns the evidence id.
  static Future<String> uploadEvidence(
    String draftId,
    String name,
    List<int> bytes, {
    required void Function(double progress) onProgress,
    required bool Function() isCancelled,
  }) async {
    final http.StreamedRequest request = http.StreamedRequest(
      'POST',
      Uri.parse('$baseUrl/api/slot2/drafts/$draftId/evidence'),
    )
      ..headers.addAll(_headers())
      ..headers['Content-Type'] = 'application/octet-stream'
      ..headers['X-File-Name'] = Uri.encodeComponent(name)
      ..contentLength = bytes.length;
    try {
      final Future<http.StreamedResponse> sending = client.send(request);
      const int chunk = 32 * 1024;
      for (int i = 0; i < bytes.length; i += chunk) {
        final int end = i + chunk < bytes.length ? i + chunk : bytes.length;
        request.sink.add(bytes.sublist(i, end));
        onProgress(end / bytes.length);
        await Future<void>.delayed(Duration.zero);
        if (isCancelled()) break;
      }
      await request.sink.close();
      final http.Response response = await http.Response.fromStream(
        await sending.timeout(_timeout),
      );
      final Map<String, dynamic> json = _decode(response);
      final String? evidenceId =
          (json['evidence'] as Map<String, dynamic>?)?['evidence_id'] as String?;
      if (evidenceId == null) throw const Slot2Exception('Upload failed.');
      return evidenceId;
    } on AppException {
      rethrow;
    } catch (_) {
      throw const Slot2Exception(
        'Your connection dropped.',
        isNetwork: true,
      );
    }
  }

  static Map<String, String> _headers() {
    final String? token = _token;
    if (token == null) throw const Slot2Exception('Please sign in again.');
    return {'Authorization': 'Bearer $token'};
  }

  static Future<Map<String, dynamic>> _json(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final http.Request request = http.Request(
      method,
      Uri.parse('$baseUrl/api/slot2$path'),
    )..headers.addAll(_headers());
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    final http.Response response;
    try {
      response = await http.Response.fromStream(
        await client.send(request).timeout(_timeout),
      );
    } on AppException {
      rethrow;
    } catch (_) {
      throw const Slot2Exception(
        'Cannot reach the server. Check your connection and try again.',
        isNetwork: true,
      );
    }
    return _decode(response);
  }

  static Map<String, dynamic> _decode(http.Response response) {
    Map<String, dynamic> json = const {};
    try {
      final Object? decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic>) json = decoded;
    } catch (_) {
      // Not JSON; the status code decides below.
    }
    final int status = response.statusCode;
    if (status >= 200 && status < 300) return json;

    final Object? message = json['message'];
    if (status == 422 && json['fields'] is Map<String, dynamic>) {
      throw Slot2Exception(
        'Some required details are missing.',
        fields: {
          for (final MapEntry<String, dynamic> e
              in (json['fields'] as Map<String, dynamic>).entries)
            e.key: '${e.value}',
        },
      );
    }
    throw Slot2Exception(switch (status) {
      401 => 'Your session has ended. Please sign in again.',
      403 => 'You do not have access to this.',
      404 => 'That report was not found.',
      409 || 413 || 415 || 400 when message is String => message,
      _ => 'Something went wrong. Please try again.',
    });
  }
}
