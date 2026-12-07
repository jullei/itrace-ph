import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/services/personnel_auth_service.dart';
import '../../shared/session/personnel_session.dart';
import '../../shared/utils/personnel_tabs.dart';
import '../../slot1_public_access/models/account.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../models/personnel_access_profile.dart';
import '../models/role_permission.dart';
import '../models/session_personnel_access.dart';
import '../services/personnel_access_source.dart';

/// Handles Figma 5.12 Personnel Access and its logout confirmation.
///
/// Permissions are read-only here. Logging out ends the session in this app
/// only: the demo auth service contacts nothing.
///
/// NOT PROTECTED: real authentication must guard this page before release.
class PersonnelAccessController extends ChangeNotifier {
  PersonnelAccessController(
    this._navigator, {
    PersonnelSession? Function()? session,
    this._source = personnelAccessSource,
    this._auth = personnelAuthService,
  }) : _tabs = PersonnelTabs(_navigator),
       _session = session ?? _noSession;

  final NavigatorState _navigator;
  final PersonnelTabs _tabs;
  final PersonnelSession? Function() _session;
  final PersonnelAccessSource _source;
  final PersonnelAuthService _auth;

  static PersonnelSession? _noSession() => null;

  /// Set from the Log out tap until the page is left or the sheet is
  /// cancelled, so the sheet opens once and logout runs once.
  bool _isLoggingOut = false;

  PersonnelAccessProfile? _profile;

  /// Set when the app runs with the backend (SLOT5_API_URL): the screen then
  /// shows the person who really signed in, not the sample officer.
  static const bool _isLive = bool.hasEnvironment('SLOT5_API_URL');

  /// The signed-in person's account and permissions, or null when no one
  /// is signed in or the source does not know them.
  ///
  /// Once found it is kept, so the page does not change while it closes
  /// after logout.
  PersonnelAccessProfile? get profile {
    if (_profile != null) return _profile;
    final PersonnelSession? session = _session();
    final String? id = session?.personnelId;
    if (id == null) return _profile = null;
    final AccountProfile? account = session?.profile;
    return _profile = _isLive && account != null
        ? sessionPersonnelAccess(id, account)
        : _source.find(id);
  }

  List<RolePermission> get allowed =>
      profile?.permissions.where((p) => p.isAllowed).toList() ?? const [];

  List<RolePermission> get restricted =>
      profile?.permissions.where((p) => !p.isAllowed).toList() ?? const [];

  void openTab(PersonnelTab tab) => _tabs.open(tab);

  /// Asks with [confirm], then signs out, ends the session and opens the
  /// Log In page. Cancelling changes nothing.
  ///
  /// The Log In page sits above Welcome, so its Back still works. The
  /// personnel pages are all closed.
  Future<void> logOut({required Future<bool> Function() confirm}) async {
    if (_isLoggingOut) return;
    _isLoggingOut = true;

    if (!await confirm()) {
      _isLoggingOut = false;
      return;
    }

    final PersonnelSession? session = _session();
    final String? id = session?.personnelId;
    if (id != null) await _auth.signOut(id);
    session?.end();
    _navigator.pushNamedAndRemoveUntil(AppRoutes.login, _isBeforeLogin);
  }

  static bool _isBeforeLogin(Route<dynamic> route) =>
      route.settings.name == AppRoutes.welcome;
}
