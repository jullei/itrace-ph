import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../models/banner_message.dart';
import '../services/account_service.dart';
import '../utils/form_rules.dart';
import 'forgot_password_controller.dart';

/// Step 3 of Forgot Password: the new password (Figma 1.5.8–1.5.11).
class ResetPasswordController extends ChangeNotifier {
  ResetPasswordController(
    this._navigator, {
    required this.email,
    AccountService? accounts,
  }) : _accounts = accounts ?? accountService;

  final NavigatorState _navigator;
  final AccountService _accounts;

  /// The account whose password changes.
  final String email;

  final TextEditingController newPassword = TextEditingController();
  final TextEditingController confirmPassword = TextEditingController();
  final FocusNode newPasswordFocus = FocusNode();
  final FocusNode confirmPasswordFocus = FocusNode();

  BannerMessage? _banner;
  String? _newError;
  String? _confirmError;
  bool _isNewVisible = false;
  bool _isConfirmVisible = false;
  bool _isDone = false;

  BannerMessage? get banner => _banner;
  String? get newError => _newError;
  String? get confirmError => _confirmError;
  bool get isNewVisible => _isNewVisible;
  bool get isConfirmVisible => _isConfirmVisible;

  void toggleNew() {
    _isNewVisible = !_isNewVisible;
    notifyListeners();
  }

  void toggleConfirm() {
    _isConfirmVisible = !_isConfirmVisible;
    notifyListeners();
  }

  bool _isBusy = false;
  bool _isDisposed = false;

  /// True while the new password is saved.
  bool get isBusy => _isBusy;

  void goBack() => _navigator.maybePop();

  void logIn() => openLogIn(_navigator);

  Future<void> resetPassword() async {
    if (_isDone) return;
    final String first = newPassword.text;
    final String second = confirmPassword.text;
    _banner = null;
    _newError = null;
    _confirmError = null;

    if (first.isEmpty || second.isEmpty) {
      _banner = const BannerMessage.danger('All fields are required.');
      if (first.isEmpty) _newError = 'Enter a new password.';
      if (second.isEmpty) _confirmError = 'Confirm your new password.';
    } else if (!FormRules.meetsPasswordRules(first)) {
      _newError = 'This password does not meet all the criteria.';
    } else if (first != second) {
      _confirmError = "Passwords don't match. Re-enter the same password.";
    }
    notifyListeners();
    if (_banner != null || _newError != null || _confirmError != null) return;

    _isDone = true;
    _isBusy = true;
    notifyListeners();
    try {
      await _accounts.updatePassword(email, first);
    } on AccountServiceOffline {
      _isDone = false;
      _banner = const BannerMessage.danger(connectionProblemMessage);
      return;
    } on AccountServiceFailure catch (failure) {
      _isDone = false;
      _banner = BannerMessage.danger(failure.message);
      return;
    } finally {
      _isBusy = false;
      if (!_isDisposed) notifyListeners();
    }
    if (_isDisposed) return;
    // The reset steps close; Back from "Password updated" goes to Welcome.
    _navigator.pushNamedAndRemoveUntil(
      AppRoutes.passwordUpdated,
      (route) => route.settings.name == AppRoutes.welcome || route.isFirst,
    );
  }

  @override
  void dispose() {
    _isDisposed = true;
    newPassword.dispose();
    confirmPassword.dispose();
    newPasswordFocus.dispose();
    confirmPasswordFocus.dispose();
    super.dispose();
  }
}
