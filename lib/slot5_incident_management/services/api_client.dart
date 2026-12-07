import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../shared/utils/app_exception.dart';

/// Calls the Slot 5 backend (backend/, see its README).
///
/// Stateless: every request carries an `Authorization: Bearer` header. The
/// token comes from login (Slot 1). Nothing is stored here but the token
/// the app was given, and no credentials are written in the code.
///
/// For development, pass them when running the app:
///   flutter run --dart-define=SLOT5_API_URL=http://localhost:3000 \
///               --dart-define=SLOT5_TOKEN=dev-officer-token
/// (Android emulator: use http://10.0.2.2:3000.)
class Slot5Api {
  const Slot5Api._();

  static String baseUrl = const String.fromEnvironment(
    'SLOT5_API_URL',
    defaultValue: 'http://localhost:3000',
  );

  static String? _token = const String.fromEnvironment('SLOT5_TOKEN').isEmpty
      ? null
      : const String.fromEnvironment('SLOT5_TOKEN');

  /// The login code sends the session token here after sign-in, and null
  /// after sign-out.
  static void setToken(String? token) => _token = token;

  /// Replaceable in tests.
  static http.Client client = http.Client();

  static const Duration _timeout = Duration(seconds: 15);

  static Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? query,
  }) => _send('GET', path, query: query);

  static Future<Map<String, dynamic>> post(
    String path, [
    Map<String, dynamic>? body,
  ]) => _send('POST', path, body: body ?? const {});

  static Future<Map<String, dynamic>> put(
    String path,
    Map<String, dynamic> body,
  ) => _send('PUT', path, body: body);

  static Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
  }) async {
    final String? token = _token;
    if (token == null) {
      throw const AppException('Please sign in again.');
    }
    // A path that starts with /api/ is a full route, for data that Slot 6's
    // API serves (Incident Records). Any other path is a Slot 5 route.
    final String route = path.startsWith('/api/') ? path : '/api/slot5$path';
    final Uri uri = Uri.parse(
      '$baseUrl$route',
    ).replace(queryParameters: query == null || query.isEmpty ? null : query);
    final Map<String, String> headers = {
      'Authorization': 'Bearer $token',
      if (body != null) 'Content-Type': 'application/json',
    };

    final http.Response response;
    try {
      final http.Request request = http.Request(method, uri)
        ..headers.addAll(headers);
      if (body != null) request.body = jsonEncode(body);
      response = await http.Response.fromStream(
        await client.send(request).timeout(_timeout),
      );
    } on AppException {
      rethrow;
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
      // Not JSON; handled by the status code below.
    }
    if (response.statusCode >= 200 && response.statusCode < 300) return json;
    if (response.statusCode == 403 && json['error'] == 'access_blocked') {
      throw AccessBlockedException(_messageFor(response.statusCode, json));
    }
    throw AppException(_messageFor(response.statusCode, json));
  }

  static String _messageFor(int status, Map<String, dynamic> json) {
    final Object? error = json['error'];
    final Object? message = json['message'];
    return switch (status) {
      401 => 'Your session has ended. Please sign in again.',
      403 when error == 'access_blocked' =>
        'Access blocked. This report belongs to another city.',
      403 => 'You do not have access to this.',
      404 => 'That report was not found.',
      400 || 409 when message is String => message,
      400 => 'Some of the information is not valid.',
      409 => 'That action is not allowed right now.',
      _ => 'Something went wrong. Please try again.',
    };
  }
}
