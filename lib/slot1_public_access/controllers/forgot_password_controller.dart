import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/utils/page_opener.dart';
import '../models/banner_message.dart';
import '../services/account_service.dart';
import '../utils/form_rules.dart';

/// Step 1 of Forgot Password: the registered email (Figma 1.5.1–1.5.4).
class ForgotPasswordController extends ChangeNotifier {
  ForgotPasswordController(this._navigator, {AccountService? accounts})
    : _pages = PageOpener(_navigator),
      _accounts = accounts ?? accountService;

  final NavigatorState _navigator;
  final PageOpener _pages;
  final AccountService _accounts;

  final TextEditingController email = TextEditingController();

  BannerMessage? _banner;
  String? _emailError;
  bool _isBusy = false;
  bool _isDisposed = false;

  BannerMessage? get banner => _banner;
  String? get emailError => _emailError;

  /// True while the email is checked and the code is sent.
  bool get isBusy => _isBusy;

  void goBack() => _navigator.maybePop();

  /// Back to the Log In page, with Welcome below it.
  void logIn() => openLogIn(_navigator);

  Future<void> sendCode() async {
    if (_isBusy) return;
    final String typed = email.text.trim();
    _banner = null;
    _emailError = null;

    if (typed.isEmpty) {
      _emailError = 'Enter your registered email address.';
    } else if (!FormRules.isEmail(typed)) {
      _emailError = 'Enter a valid email address, like name@gmail.com.';
    }
    if (_emailError != null) {
      notifyListeners();
      return;
    }

    _isBusy = true;
    notifyListeners();
    try {
      if (await _accounts.emailStatus(typed) is EmailAvailable) {
        _banner = const BannerMessage.danger(
          'We could not find an account associated with this email. Check '
          'the address or create an account.',
        );
        _emailError = 'No account is registered with this email address.';
        return;
      }
      // A code sent less than a minute ago is still valid, so the code page
      // opens either way.
      await _accounts.sendPasswordResetCode(typed);
    } on AccountServiceOffline {
      _banner = const BannerMessage.danger(connectionProblemMessage);
      return;
    } on AccountServiceFailure catch (failure) {
      _banner = BannerMessage.danger(failure.message);
      return;
    } finally {
      _isBusy = false;
      if (!_isDisposed) notifyListeners();
    }
    if (_isDisposed) return;

    await _pages.open(AppRoutes.forgotPasswordCode, arguments: typed);
  }

  @override
  void dispose() {
    _isDisposed = true;
    email.dispose();
    super.dispose();
  }
}

/// Opens the Log In page with only Welcome below it, as "Back to Log in" and
/// "Log in" do at the end of a flow.
void openLogIn(NavigatorState navigator) {
  navigator.pushNamedAndRemoveUntil(
    AppRoutes.login,
    (route) => route.settings.name == AppRoutes.welcome || route.isFirst,
  );
}
