import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../shared/services/backend_session.dart';
import '../../shared/utils/app_exception.dart';
import '../../slot5_incident_management/services/api_client.dart';

/// Calls the Slot 6 backend (backend/, routes under /api/slot6).
///
/// Same rules as [Slot5Api]: stateless, every request carries the
/// `Authorization: Bearer` token that Log In gave to [BackendSession]. The
/// server address is shared with Slot 5 (SLOT5_API_URL), so one
/// `--dart-define` covers both. Failures become [AppException]s with a message
/// that is safe to show.
class Slot6Api {
  const Slot6Api._();

  static const Duration _timeout = Duration(seconds: 15);

  static Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? query,
  }) => _send('GET', path, query: query);

  static Future<Map<String, dynamic>> post(
    String path, [
    Map<String, dynamic>? body,
  ]) => _send('POST', path, body: body ?? const {});

  static Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
  }) async {
    final String? token = BackendSession.token;
    if (token == null) {
      throw const AppException('Please sign in again.');
    }
    final Uri uri = Uri.parse(
      '${Slot5Api.baseUrl}/api/slot6$path',
    ).replace(queryParameters: query == null || query.isEmpty ? null : query);

    final http.Response response;
    try {
      final http.Request request = http.Request(method, uri)
        ..headers['Authorization'] = 'Bearer $token';
      if (body != null) {
        request.headers['Content-Type'] = 'application/json';
        request.body = jsonEncode(body);
      }
      response = await http.Response.fromStream(
        await Slot5Api.client.send(request).timeout(_timeout),
      );
    } catch (_) {
      throw const AppException(
        'Cannot reach the server. Check your connection and try again.',
      );
    }

    Map<String, dynamic> json = const {};
    try {
      final Object? decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic>) json = decoded;
    } catch (_) {
      // Not JSON; the status code below decides.
    }
    if (response.statusCode >= 200 && response.statusCode < 300) return json;
    throw Slot6ApiException(
      _messageFor(response.statusCode, json),
      status: response.statusCode,
      code: json['error'] as String?,
    );
  }

  static String _messageFor(int status, Map<String, dynamic> json) {
    final Object? message = json['message'];
    return switch (status) {
      401 => 'Your session has ended. Please sign in again.',
      403 when json['error'] == 'access_blocked' =>
        'Access blocked. Your account is not authorized to view this.',
      403 when message is String => message,
      403 => 'You do not have access to this.',
      404 => 'That was not found.',
      400 || 409 when message is String => message,
      400 => 'Some of the information is not valid.',
      409 => 'That action is not allowed right now.',
      _ => 'Something went wrong. Please try again.',
    };
  }
}

/// An [AppException] that also tells the screen what kind of refusal it was,
/// so 403 access_blocked can open the Access Blocked page (6.3) instead of
/// showing a plain error.
class Slot6ApiException extends AppException {
  const Slot6ApiException(super.message, {required this.status, this.code});

  final int status;

  /// The server's error code, e.g. `access_blocked`, `link_unavailable`.
  final String? code;

  bool get isAccessBlocked => status == 403 && code == 'access_blocked';
}
