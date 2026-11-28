import 'package:flutter/foundation.dart';

/// Who is signed in as personnel, for as long as the app runs.
///
/// It holds only an ID. Account details and permissions come from a data
/// source, so a backend can replace those without changing this class.
/// Nothing here is saved: closing the app ends the session.
class PersonnelSession extends ChangeNotifier {
  String? _personnelId;

  /// The signed-in person, or null when no one is signed in.
  String? get personnelId => _personnelId;

  bool get isSignedIn => _personnelId != null;

  /// Starts a session for [personnelId], after a successful sign-in.
  void start(String personnelId) {
    if (_personnelId == personnelId) return;
    _personnelId = personnelId;
    notifyListeners();
  }

  /// Ends the session. Calling it again does nothing.
  void end() {
    if (_personnelId == null) return;
    _personnelId = null;
    notifyListeners();
  }
}
