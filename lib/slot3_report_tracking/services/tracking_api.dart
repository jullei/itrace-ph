import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../shared/services/backend_session.dart';
import 'tracking_exception.dart';

class TrackingApi {
  TrackingApi._();
  static String baseUrl = const String.fromEnvironment(
    'SLOT5_API_URL',
    defaultValue: 'http://localhost:3000',
  );
  /// True when the app was started with --dart-define-from-file=env/supabase.json
  /// (it carries SLOT5_API_URL). Then Slot 3 reads and writes live data;
  /// otherwise the Sample sources keep the screens working offline.
  static const bool isLive = bool.hasEnvironment('SLOT5_API_URL');
  static http.Client client = http.Client();
  static Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? query,
  }) => _send('GET', path, query: query);
  static Future<Map<String, dynamic>> post(
    String path, [
    Map<String, dynamic>? body,
  ]) => _send('POST', path, body: body ?? const {});
  static Future<Map<String, dynamic>> delete(String path) =>
      _send('DELETE', path);
  static Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
  }) async {
    final token = BackendSession.token;
    if (token == null) {
      throw const TrackingException(
        TrackingFailure.sessionExpired,
        'Your session has ended. Please sign in again.',
      );
    }
    final uri = Uri.parse(
      '$baseUrl/api/reporter$path',
    ).replace(queryParameters: query);
    try {
      final request = http.Request(method, uri)
        ..headers.addAll({
          'Authorization': 'Bearer $token',
          if (body != null) 'Content-Type': 'application/json',
        });
      if (body != null) request.body = jsonEncode(body);
      final response = await http.Response.fromStream(
        await client.send(request).timeout(const Duration(seconds: 20)),
      );
      Map<String, dynamic> json = {};
      try {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        if (decoded is Map<String, dynamic>) json = decoded;
      } catch (_) {}
      if (response.statusCode >= 200 && response.statusCode < 300) return json;
      final message =
          (json['message'] ??
                  json['error'] ??
                  'Something went wrong. Please try again.')
              .toString();
      final failure = switch (response.statusCode) {
        401 => TrackingFailure.sessionExpired,
        403 when json['error'] == 'access_blocked' =>
          TrackingFailure.accessBlocked,
        403 when json['error'] == 'account_inactive' =>
          TrackingFailure.accountSuspended,
        409 when json['error'] == 'deadline_passed' =>
          TrackingFailure.deadlinePassed,
        409 when json['error'] == 'no_longer_needed' =>
          TrackingFailure.noLongerNeeded,
        409 when json['error'] == 'cannot_withdraw' =>
          TrackingFailure.cannotWithdraw,
        400 || 404 => TrackingFailure.other,
        _ => TrackingFailure.connection,
      };
      throw TrackingException(failure, message);
    } on TrackingException {
      rethrow;
    } on TimeoutException {
      throw const TrackingException(
        TrackingFailure.connection,
        'The request timed out.',
      );
    } catch (_) {
      throw const TrackingException(
        TrackingFailure.connection,
        'Cannot reach the server. Check your connection and try again.',
      );
    }
  }
}
