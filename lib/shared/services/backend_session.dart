import '../../slot5_incident_management/services/api_client.dart';

/// The session for the iTracePH backend (`backend/`), from log in.
///
/// Right after a successful log in, Slot 1 opens a session in the database's
/// `user_sessions` (15 minutes, as the schema requires) and gives its token
/// here; Log out ends it. Every backend client takes the token from here:
/// Slot 5's [Slot5Api] is given it directly, and the other slots' clients
/// can read [token] for their "Authorization: Bearer" header.
abstract final class BackendSession {
  static String? _token;

  /// The token to send as `Authorization: Bearer <token>`, or null when no
  /// one is signed in.
  static String? get token => _token;

  /// After log in.
  static void start(String token) {
    _token = token;
    Slot5Api.setToken(token);
  }

  /// At Log out.
  static void end() {
    _token = null;
    Slot5Api.setToken(null);
  }
}
