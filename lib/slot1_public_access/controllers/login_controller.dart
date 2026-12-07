import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/services/personnel_auth_service.dart';
import '../../shared/session/personnel_session.dart';
import '../../shared/utils/page_opener.dart';
import '../models/account.dart';
import '../models/banner_message.dart';
import '../services/account_service.dart';
import '../utils/form_rules.dart';

/// Handles the one Log In page for every role (Figma 1.2).
/// Accounts come from [AccountService]: the real Supabase service, or the
/// demo service when the app runs without a backend.
class LoginController extends ChangeNotifier {
  LoginController(
    this._navigator, {
    bool sessionExpired = false,
    AccountService? accounts,
    this._personnelAuth = personnelAuthService,
    PersonnelSession? Function()? session,
  }) : _pages = PageOpener(_navigator),
       _accounts = accounts ?? accountService,
       _session = session ?? _noSession,
       _banner = sessionExpired
           ? const BannerMessage.warning(
               'Your session has expired. Please log in again.',
             )
           : null;

  final NavigatorState _navigator;
  final PageOpener _pages;
  final AccountService _accounts;
  final PersonnelAuthService _personnelAuth;

  /// The app's personnel session, when there is one.
  final PersonnelSession? Function() _session;

  static PersonnelSession? _noSession() => null;

  final TextEditingController email = TextEditingController();
  final TextEditingController password = TextEditingController();
  final FocusNode passwordFocus = FocusNode();

  BannerMessage? _banner;
  String? _emailError;
  String? _passwordError;
  bool _emailHighlighted = false;
  bool _passwordHighlighted = false;
  bool _isPasswordVisible = false;
  bool _isBusy = false;
  bool _isLeaving = false;
  bool _isDisposed = false;

  BannerMessage? get banner => _banner;
  String? get emailError => _emailError;
  String? get passwordError => _passwordError;
  bool get emailHighlighted => _emailHighlighted;
  bool get passwordHighlighted => _passwordHighlighted;
  bool get isPasswordVisible => _isPasswordVisible;

  /// True while the email and password are being checked.
  bool get isBusy => _isBusy;

  void togglePassword() {
    _isPasswordVisible = !_isPasswordVisible;
    notifyListeners();
  }

  void goBack() => _navigator.maybePop();

  Future<void> forgotPassword() => _pages.open(AppRoutes.forgotPassword);

  /// Replaces this page, so Back from Create Account returns to Welcome.
  void register() {
    if (_isLeaving) return;
    _isLeaving = true;
    _navigator.pushReplacementNamed(AppRoutes.register);
  }

  /// Checks the form, then the account (Final Paper 2.3.1 and 3.3.1).
  Future<void> logIn() async {
    if (_isBusy) return;

    final String typedEmail = email.text.trim();
    final String typedPassword = password.text;
    _clearMessages();

    if (typedEmail.isEmpty || typedPassword.isEmpty) {
      _banner = const BannerMessage.danger(
        'All fields are required. Enter your email address and password.',
      );
      if (typedEmail.isEmpty) _emailError = 'Enter your email address.';
      if (typedPassword.isEmpty) _passwordError = 'Enter your password.';
      _notify();
      return;
    }
    if (!FormRules.isEmail(typedEmail)) {
      _banner = const BannerMessage.danger(
        'Some details are in the wrong format. Check them and try again.',
      );
      _emailError = 'Enter a valid email address.';
      _notify();
      return;
    }

    // Busy only while the account is checked, so the button shows a
    // spinner then, and again normally when the user comes back.
    _isBusy = true;
    _notify();
    final LogInResult result;
    try {
      result = await _accounts.logIn(typedEmail, typedPassword);
    } on AccountServiceOffline {
      // Not counted as a failed attempt (QA 1.5.17).
      _showProblem(connectionProblemMessage);
      return;
    } on AccountServiceFailure catch (failure) {
      _showProblem(failure.message);
      return;
    } finally {
      _isBusy = false;
      _notify();
    }
    if (_isDisposed) return;

    switch (result) {
      case LogInSucceeded(:final role, :final profile):
        password.clear();
        await _openHome(role, profile);
      case LogInSuspended():
        password.clear();
        await _pages.open(AppRoutes.accountSuspended);
      case LogInIncorrect(:final attemptsLeft):
        _banner = BannerMessage.danger(
          'Incorrect email or password. You have $attemptsLeft '
          '${attemptsLeft == 1 ? 'attempt' : 'attempts'} left before a '
          '15-minute lockout.',
        );
        _emailHighlighted = true;
        _passwordHighlighted = true;
        _passwordError = 'Enter the correct email and password.';
        _notify();
      case LogInLocked(:final until):
        password.clear();
        await _pages.open(AppRoutes.loginLocked, arguments: until);
    }
  }

  void _showProblem(String message) {
    _banner = BannerMessage.danger(message);
  }

  // The page may be closed while a page opened from it is still open.
  void _notify() {
    if (!_isDisposed) notifyListeners();
  }

  /// Opens the dashboard of the account's role (Final Paper 2.3.1). The
  /// role comes from the account itself, never from the email's text.
  Future<void> _openHome(AccountRole role, AccountProfile? profile) async {
    switch (role) {
      case AccountRole.reportingUser:
        await _pages.open(AppRoutes.reportingUserDashboard, arguments: profile);
      case AccountRole.admin:
        await _pages.open(AppRoutes.adminDashboard);
      case AccountRole.authorizedOfficer:
        final String? personnelId = await _personnelAuth.signIn();
        if (personnelId == null) {
          // Do not leave a half-open session behind with no message.
          await _accounts.logOut();
          _showProblem(
            'We could not start your officer session. Please try again.',
          );
          _notify();
          return;
        }
        _session()?.start(personnelId, profile: profile);
        await _pages.open(AppRoutes.personnelDashboard);
    }
  }

  void _clearMessages() {
    _banner = null;
    _emailError = null;
    _passwordError = null;
    _emailHighlighted = false;
    _passwordHighlighted = false;
  }

  @override
  void dispose() {
    _isDisposed = true;
    email.dispose();
    password.dispose();
    passwordFocus.dispose();
    super.dispose();
  }
}
