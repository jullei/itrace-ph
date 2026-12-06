import 'package:flutter/foundation.dart';

import '../../slot1_public_access/models/account.dart';

/// Who is signed in as personnel, for as long as the app runs.
///
/// It holds the ID and, after a real log in, the account's [profile] (name,
/// email, role). Permissions and sample screens still come from data
/// sources, so a backend can replace those without changing this class.
/// Nothing here is saved: closing the app ends the session.
class PersonnelSession extends ChangeNotifier {
  String? _personnelId;
  AccountProfile? _profile;

  /// The signed-in person, or null when no one is signed in.
  String? get personnelId => _personnelId;

  /// The signed-in person's own name, email and role, when the log in gave
  /// them. Screens show these instead of the sample officer.
  AccountProfile? get profile => _profile;

  bool get isSignedIn => _personnelId != null;

  /// Starts a session for [personnelId], after a successful sign-in.
  void start(String personnelId, {AccountProfile? profile}) {
    if (_personnelId == personnelId && _profile == profile) return;
    _personnelId = personnelId;
    _profile = profile;
    notifyListeners();
  }

  /// Ends the session. Calling it again does nothing.
  void end() {
    if (_personnelId == null) return;
    _personnelId = null;
    _profile = null;
    notifyListeners();
  }
}
