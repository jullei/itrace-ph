import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../slot1_public_access/services/account_service.dart';
import '../../slot1_public_access/utils/form_rules.dart';
import '../models/admin_models.dart';
import '../services/admin_source.dart';

/// The Admin's tabs (Final Paper 5.2.1): Home, Screening, Users, Officers
/// and Account.
enum AdminTab {
  home('Home'),
  screening('Screening'),
  users('Users'),
  officers('Officers'),
  account('Account');

  const AdminTab(this.label);

  final String label;
}

/// Switches between the Admin's tabs. The Admin Dashboard always stays
/// underneath, so Back from a tab returns to it and tabs never pile up.
class AdminTabs {
  AdminTabs(this._navigator);

  final NavigatorState _navigator;

  /// Completes when the opened tab closes again (another tab or Home
  /// replaced it), so the screen that opened it can read fresh data.
  Future<void> open(AdminTab tab) async {
    final String? route = switch (tab) {
      AdminTab.home => null,
      AdminTab.screening => AppRoutes.adminScreening,
      AdminTab.users => AppRoutes.adminUsers,
      AdminTab.officers => AppRoutes.adminOfficers,
      AdminTab.account => AppRoutes.adminAccount,
    };
    if (route == null) {
      _navigator.popUntil(_isDashboard);
    } else {
      await _navigator.pushNamedAndRemoveUntil(route, _isDashboard);
    }
  }

  static bool _isDashboard(Route<dynamic> page) =>
      page.settings.name == AppRoutes.adminDashboard || page.isFirst;
}

/// Ends the Admin's session: Log out (Figma 4.42) and an expired session
/// (Figma 4.43). Either way the Admin screens close, so Back cannot
/// reopen them.
///
/// Every Admin screen has its own [AdminSessionEnd], but a session ends only
/// once. Log out closes the Admin Dashboard underneath too, and the
/// Dashboard reloads as the tab above it closes; signed out by then, it was
/// told "not signed in" and opened Session expired over the Log In page.
class AdminSessionEnd {
  AdminSessionEnd(this._navigator, {this._accounts}) : _session = _ended;

  final NavigatorState _navigator;
  final AccountService? _accounts;

  /// How many Admin sessions have ended in this app run.
  static int _ended = 0;

  /// The value of [_ended] when this screen opened: when it has changed,
  /// this screen's session has already ended.
  final int _session;

  /// Confirm Logout: ends the session and opens the Log In Page.
  Future<void> logOut() async {
    if (!await _end()) return;
    _navigator
      ..pushNamedAndRemoveUntil(AppRoutes.welcome, (_) => false)
      ..pushNamed(AppRoutes.login);
  }

  /// The session ended: Session expired shows, with Log in again.
  Future<void> sessionExpired() async {
    if (!await _end()) return;
    _navigator
      ..pushNamedAndRemoveUntil(AppRoutes.welcome, (_) => false)
      ..pushNamed(AppRoutes.sessionExpired);
  }

  /// Signs out. False when this session has already ended (a second tap,
  /// or another Admin screen ended it).
  Future<bool> _end() async {
    if (_session != _ended) return false;
    _ended++;
    try {
      await (_accounts ?? accountService).logOut();
    } catch (_) {
      // The session ends on this device even if the server is not reached.
    }
    return true;
  }
}

/// Counts every saved Admin change (a decision, a suspension, a new
/// officer...). The Admin Dashboard, which stays underneath the other
/// screens, reads its numbers again when it changes.
final ValueNotifier<int> adminChanges = ValueNotifier<int>(0);

/// Call after a change was saved.
void adminDataChanged() => adminChanges.value++;

enum AdminLoad { loading, loaded, failed }

/// Loads one thing for an Admin screen: shows loading, then the data, or
/// the connection problem with Retry. An ended session goes to Session
/// expired instead.
class AdminLoader<T> extends ChangeNotifier {
  AdminLoader(this._read, {required this.onSessionExpired});

  final Future<T> Function() _read;
  final VoidCallback onSessionExpired;

  AdminLoad _state = AdminLoad.loading;
  T? _data;
  int _loads = 0;
  bool _isDisposed = false;

  AdminLoad get state => _state;
  T? get data => _data;

  /// Reads again. The current data stays on screen until the new arrives.
  Future<void> load() async {
    final int ticket = ++_loads;
    if (_data == null) {
      _state = AdminLoad.loading;
      _notify();
    }
    try {
      final T loaded = await _read();
      if (_isDisposed || ticket != _loads) return;
      _data = loaded;
      _state = AdminLoad.loaded;
    } on AdminSessionExpired {
      if (_isDisposed) return;
      onSessionExpired();
      return;
    } catch (_) {
      if (_isDisposed || ticket != _loads) return;
      _data = null;
      _state = AdminLoad.failed;
    }
    _notify();
  }

  /// Shows a changed copy at once, after a successful save.
  void replace(T data) {
    _data = data;
    _state = AdminLoad.loaded;
    _notify();
  }

  void _notify() {
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}

/// The message to show for a failed save, or null for an ended session
/// (the caller then shows Session expired).
String? adminErrorMessage(Object error) => switch (error) {
  AdminSessionExpired() => null,
  AdminOffline() => 'Unable to connect. Check your connection and try again.',
  AdminNotFound(:final message) => message,
  AdminEmailTaken() => AdminEmailTaken.message,
  AdminFailure(:final message) => message,
  _ => 'Something went wrong on our side. Please try again.',
};

/// User Management's tabs (Figma 4.34, 4.35).
enum UserTab { active, suspended }

/// The accounts of [tab] that match [query] (name or email).
List<ManagedUser> usersIn(List<ManagedUser> all, UserTab tab, String query) => [
  for (final ManagedUser user in all)
    if (user.isSuspended == (tab == UserTab.suspended) && user.matches(query))
      user,
];

/// Officers of [city]; every officer when [city] is null.
List<OfficerAccount> officersIn(List<OfficerAccount> all, String? city) => [
  for (final OfficerAccount officer in all)
    if (city == null || officer.city == city) officer,
];

enum OfficerField { fullName, email, contactNumber, city }

/// The Add Officer form (Figma 4.40, 4.41).
class AddOfficerForm extends ChangeNotifier {
  AddOfficerForm({this._source});

  final AdminSource? _source;
  final TextEditingController fullName = TextEditingController();
  final TextEditingController email = TextEditingController();
  final TextEditingController contactNumber = TextEditingController();
  String? _city;
  final Map<OfficerField, String> _errors = {};
  bool _isSaving = false;
  bool _isDisposed = false;

  String? get city => _city;
  bool get isSaving => _isSaving;
  String? errorOf(OfficerField field) => _errors[field];

  void selectCity(String city) {
    _city = city;
    _errors.remove(OfficerField.city);
    _notify();
  }

  /// Checks the fields the same way registration does. True when all pass.
  bool validate() {
    _errors.clear();
    final String name = fullName.text.trim();
    if (name.isEmpty) {
      _errors[OfficerField.fullName] = 'Enter the full name.';
    } else if (!FormRules.isName(name) || name.length > 100) {
      _errors[OfficerField.fullName] = 'Use letters only.';
    }
    if (email.text.trim().isEmpty) {
      _errors[OfficerField.email] = 'Enter the official email.';
    } else if (!FormRules.isEmail(email.text)) {
      _errors[OfficerField.email] =
          'Enter a valid email address, like name@pnp.gov.ph.';
    }
    if (!FormRules.isContactNumber(contactNumber.text)) {
      _errors[OfficerField.contactNumber] =
          'Mobile number must be exactly 11 digits.';
    }
    if (_city == null) {
      _errors[OfficerField.city] = 'Choose a city within NCR.';
    }
    _notify();
    return _errors.isEmpty;
  }

  /// Saves the officer. Returns the result, or null when a field needs
  /// fixing (shown under it). Other problems are thrown for the screen.
  Future<AddedOfficer?> submit() async {
    if (_isSaving || !validate()) return null;
    _isSaving = true;
    _notify();
    try {
      return await (_source ?? adminSource).addOfficer(
        NewOfficer(
          fullName: fullName.text.trim(),
          email: email.text.trim().toLowerCase(),
          contactNumber: contactNumber.text.replaceAll(RegExp(r'\s'), ''),
          city: _city!,
        ),
      );
    } on AdminEmailTaken {
      _errors[OfficerField.email] = AdminEmailTaken.message;
      return null;
    } finally {
      _isSaving = false;
      _notify();
    }
  }

  void _notify() {
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    fullName.dispose();
    email.dispose();
    contactNumber.dispose();
    super.dispose();
  }
}
