import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/utils/page_opener.dart';
import '../../shared/utils/reporting_tabs.dart';
import '../../shared/widgets/reporting_bottom_nav.dart';
import '../../slot1_public_access/models/account_options.dart';
import '../../slot1_public_access/services/account_service.dart';
import '../models/reporting_profile.dart';
import '../services/link_opener.dart';
import '../services/reporting_profile_source.dart';
import '../services/signed_in_reporting_user.dart';
import 'reporting_session_end.dart';

/// Where the profile's data is.
enum ProfileLoad { loading, loaded, failed }

/// Profile & Settings (Final Paper 2.3.4.3, Figma 4.13, 4.17, 4.22): the
/// account, Notification Preferences, help, and Log Out.
class ProfileSettingsController extends ChangeNotifier {
  ProfileSettingsController(
    NavigatorState navigator, {
    ReportingProfileSource? source,
    AccountService? accounts,
    this.onMessage,
  }) : _pages = PageOpener(navigator),
       _tabs = ReportingTabs(navigator),
       _source = source ?? reportingProfileSource,
       _end = ReportingSessionEnd(navigator, accounts: accounts);

  /// Shows a short message at the bottom of the screen.
  final ValueChanged<String>? onMessage;

  final PageOpener _pages;
  final ReportingTabs _tabs;
  final ReportingProfileSource _source;
  final ReportingSessionEnd _end;

  ProfileLoad _state = ProfileLoad.loading;
  ReportingProfile? _profile;
  bool _isSavingPush = false;
  bool _isSavingEmail = false;
  bool _isAsking = false;
  bool _isDisposed = false;

  /// Shown after Personal Information is saved (Figma 4.17).
  static const String savedMessage = 'Your changes were saved.';

  ProfileLoad get state => _state;

  /// The loaded profile, or null until it loads.
  ReportingProfile? get profile => _profile;

  /// True while the session is being ended.
  bool get isLoggingOut => _end.isEnding;

  bool get isSavingPush => _isSavingPush;
  bool get isSavingEmail => _isSavingEmail;

  Future<void> load() async {
    _state = ProfileLoad.loading;
    _notify();
    try {
      _profile = await _source.load(SignedInReportingUser.current);
      _state = ProfileLoad.loaded;
    } on ProfileSessionExpired {
      await _end.sessionExpired();
      return;
    } catch (_) {
      _state = ProfileLoad.failed;
    }
    _notify();
  }

  Future<void> retry() => load();

  /// Personal Information. When it was saved, the new name shows here at
  /// once with "Your changes were saved." (Figma 4.17).
  Future<void> openPersonalInformation() async {
    final ReportingProfile? current = _profile;
    if (current == null) return;
    final Object? result = await _pages.openForResult(
      AppRoutes.personalInformation,
      arguments: current,
    );
    if (_isDisposed || result is! ReportingProfile) return;
    _profile = result;
    _notify();
    onMessage?.call(savedMessage);
  }

  /// Change Password, with the code sent to the registered email.
  Future<void> openChangePassword() async {
    final ReportingProfile? current = _profile;
    if (current == null) return;
    await _pages.open(AppRoutes.changePassword, arguments: current.email);
  }

  /// Push notifications. Saved right away; on failure the switch goes back.
  Future<void> setPushNotifications(bool value) async {
    if (_isSavingPush) return;
    _isSavingPush = true;
    await _saveSwitch(
      shown: (profile) => profile.copyWith(pushNotifications: value),
      save: (profile) => _source.setNotifications(profile, push: value),
      keep: (profile, saved) =>
          profile.copyWith(pushNotifications: saved.pushNotifications),
    );
    _isSavingPush = false;
    _notify();
  }

  /// Email notifications. Saved right away; on failure the switch goes back.
  Future<void> setEmailNotifications(bool value) async {
    if (_isSavingEmail) return;
    _isSavingEmail = true;
    await _saveSwitch(
      shown: (profile) => profile.copyWith(emailNotifications: value),
      save: (profile) => _source.setNotifications(profile, email: value),
      keep: (profile, saved) =>
          profile.copyWith(emailNotifications: saved.emailNotifications),
    );
    _isSavingEmail = false;
    _notify();
  }

  /// Shows the new value at once and saves it. [keep] takes only this
  /// switch from [saved], and on failure only this switch goes back, so the
  /// two switches saved together never undo each other.
  Future<void> _saveSwitch({
    required ReportingProfile Function(ReportingProfile profile) shown,
    required Future<ReportingProfile> Function(ReportingProfile profile) save,
    required ReportingProfile Function(
      ReportingProfile profile,
      ReportingProfile saved,
    )
    keep,
  }) async {
    final ReportingProfile? before = _profile;
    if (before == null) return;
    _profile = shown(before);
    _notify();
    String problem = connectionProblemMessage;
    try {
      final ReportingProfile saved = await save(before);
      _profile = keep(_profile ?? before, saved);
      return;
    } on ProfileSessionExpired {
      await _end.sessionExpired();
      return;
    } on ProfileFailure catch (failure) {
      problem = failure.message;
    } catch (_) {
      // No connection: the message stays as it is.
    }
    // This switch goes back to what was saved before.
    _profile = keep(_profile ?? before, before);
    if (!_isDisposed) onMessage?.call(problem);
  }

  /// The Reporting Guide tab.
  void openGuide() => _tabs.open(ReportingTab.guide);

  /// Contact support: opens the mail app with the support address. When no
  /// mail app opens, the address is shown instead.
  Future<void> contactSupport() async {
    final bool opened = await linkOpener(
      Uri(scheme: 'mailto', path: supportEmail),
    );
    if (!opened && !_isDisposed) {
      onMessage?.call("Couldn't open the link. Contact support: $supportEmail");
    }
  }

  /// Log Out after [confirm] (Figma 4.22). Cancel changes nothing.
  Future<void> logOut({required Future<bool> Function() confirm}) async {
    if (_isAsking || _end.isEnding) return;
    _isAsking = true;
    final bool isConfirmed = await confirm();
    _isAsking = false;
    if (!isConfirmed) return;
    final Future<void> ending = _end.logOut();
    _notify();
    await ending;
  }

  void selectTab(ReportingTab tab) => _tabs.open(tab);

  void _notify() {
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
