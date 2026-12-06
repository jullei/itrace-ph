import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../slot1_public_access/models/banner_message.dart';
import '../../slot1_public_access/services/account_service.dart';
import '../../slot1_public_access/utils/form_rules.dart';
import '../services/password_change_service.dart';

/// The three screens of Change Password.
enum ChangePasswordStage {
  /// Figma 4.19: the 6-digit code.
  code,

  /// Figma 4.20: the new password.
  newPassword,

  /// Figma 4.21: Password updated.
  done,
}

/// Change Password while logged in (Final Paper 2.3.4.3, Figma 4.19–4.21).
///
/// It is the Forgot Password flow (Final Paper 2.3.1.3): a 6-digit code to
/// the registered email, valid for 5 minutes, with a new code available one
/// minute after the last; then a new password that meets every rule and
/// has not been used for iTracePH before. The user stays logged in.
class ChangePasswordController extends ChangeNotifier {
  ChangePasswordController(
    this._navigator, {
    required this.email,
    PasswordChangeService? service,
  }) : _service = service ?? passwordChangeService {
    code.addListener(_onCodeChanged);
    newPassword.addListener(_notify);
    confirmPassword.addListener(_notify);
  }

  static const int codeLifetimeSeconds = 5 * 60;
  static const int resendWaitSeconds = 60;
  static const int codeLength = 6;

  final NavigatorState _navigator;
  final PasswordChangeService _service;

  /// The registered email the code goes to.
  final String email;

  final TextEditingController code = TextEditingController();
  final TextEditingController newPassword = TextEditingController();
  final TextEditingController confirmPassword = TextEditingController();

  ChangePasswordStage _stage = ChangePasswordStage.code;
  int _secondsSinceSent = 0;
  Timer? _ticker;
  bool _isSending = false;
  bool _isBusy = false;
  bool _isDisposed = false;
  String _lastCode = '';

  String? _codeError;
  BannerMessage? _notice;
  BannerMessage? _banner;
  String? _newError;
  String? _confirmError;
  bool _isNewVisible = false;
  bool _isConfirmVisible = false;

  ChangePasswordStage get stage => _stage;

  /// "ga••••••.lim@gmail.com", as on Forgot Password.
  String get sentTo => FormRules.maskEmail(email);

  bool get isExpired => _secondsSinceSent >= codeLifetimeSeconds;

  /// True during the one-minute wait after a code is sent.
  bool get isWaitingToResend => _secondsSinceSent < resendWaitSeconds;

  /// "00:32".
  String get resendTimeLeft => FormRules.minutesSeconds(
    Duration(seconds: resendWaitSeconds - _secondsSinceSent),
  );

  /// True while a code is being sent.
  bool get isSending => _isSending;

  /// True while the code or the new password is being checked.
  bool get isBusy => _isBusy;

  /// Red text under the code boxes, or null.
  String? get codeError => _codeError;

  /// A banner on the code screen (a new code was sent, or it could not be).
  BannerMessage? get notice => _notice;

  /// A banner on the new password screen, or null.
  BannerMessage? get banner => _banner;
  String? get newError => _newError;
  String? get confirmError => _confirmError;
  bool get isNewVisible => _isNewVisible;
  bool get isConfirmVisible => _isConfirmVisible;

  /// Verify waits for all 6 digits (Figma 4.19).
  bool get canVerify =>
      code.text.length == codeLength && !_isBusy && !isExpired;

  /// Update password waits until the new password meets every rule and is
  /// typed again (Figma 4.20).
  bool get canUpdate =>
      FormRules.meetsPasswordRules(newPassword.text) &&
      confirmPassword.text.isNotEmpty &&
      !_isBusy;

  /// Sends the first code. Called when the page opens.
  Future<void> start() => _send(isNew: false);

  Future<void> verify() async {
    if (!canVerify) return;
    _isBusy = true;
    _notify();
    final bool isRight;
    try {
      isRight = await _service.verifyCode(email, code.text);
    } on AccountServiceOffline {
      _codeError = connectionProblemMessage;
      return;
    } on AccountServiceFailure catch (failure) {
      _codeError = failure.message;
      return;
    } finally {
      _isBusy = false;
      _notify();
    }
    if (_isDisposed) return;
    if (!isRight) {
      _codeError = 'Incorrect code. Check the code we sent and try again.';
      _notify();
      return;
    }
    _ticker?.cancel();
    _stage = ChangePasswordStage.newPassword;
    _notify();
  }

  /// "Resend code", available once the one-minute wait ends.
  Future<void> resend() async {
    if (isWaitingToResend) return;
    await _send(isNew: true);
  }

  /// "Request a new code" after the code expired.
  Future<void> requestNewCode() => _send(isNew: true);

  Future<void> _send({required bool isNew}) async {
    if (_isSending || _stage != ChangePasswordStage.code) return;
    _isSending = true;
    _notify();
    final CodeRequest answer;
    try {
      answer = await _service.sendCode(email);
    } on AccountServiceOffline {
      _notice = const BannerMessage.danger(connectionProblemMessage);
      _allowResendNow();
      return;
    } on AccountServiceFailure catch (failure) {
      _notice = BannerMessage.danger(failure.message);
      _allowResendNow();
      return;
    } finally {
      _isSending = false;
      _notify();
    }
    if (_isDisposed) return;
    switch (answer) {
      case CodeTooSoon(:final seconds):
        // A code sent less than a minute ago is still valid; line the
        // countdown up with the server's wait.
        final int waited = resendWaitSeconds - seconds;
        _secondsSinceSent = waited < 0 ? 0 : waited;
      case CodeSent():
        code.clear();
        _codeError = null;
        _secondsSinceSent = 0;
        _notice = isNew
            ? BannerMessage.info(
                'A new code was sent to $sentTo. The earlier code is no '
                'longer valid.',
              )
            : null;
    }
    _startTicker();
    _notify();
  }

  /// After a failed send, Resend works at once.
  void _allowResendNow() {
    if (_secondsSinceSent < resendWaitSeconds) {
      _secondsSinceSent = resendWaitSeconds;
    }
  }

  void toggleNew() {
    _isNewVisible = !_isNewVisible;
    _notify();
  }

  void toggleConfirm() {
    _isConfirmVisible = !_isConfirmVisible;
    _notify();
  }

  /// Sets the new password. Both entries must match, and the account must
  /// not have used it before (Final Paper 2.3.4.3).
  Future<void> update() async {
    if (!canUpdate) return;
    _banner = null;
    _newError = null;
    _confirmError = null;
    if (newPassword.text != confirmPassword.text) {
      _confirmError = "Passwords don't match. Re-enter the same password.";
      _notify();
      return;
    }

    _isBusy = true;
    _notify();
    try {
      await _service.changePassword(email, newPassword.text);
    } on PasswordUsedBefore {
      _newError = "Use a password you haven't used for iTracePH before.";
      return;
    } on AccountServiceOffline {
      _banner = const BannerMessage.danger(connectionProblemMessage);
      return;
    } on AccountServiceFailure catch (failure) {
      _banner = BannerMessage.danger(failure.message);
      return;
    } finally {
      _isBusy = false;
      _notify();
    }
    if (_isDisposed) return;
    _stage = ChangePasswordStage.done;
    _notify();
  }

  /// Back, and "Back to Profile" (Figma 4.21).
  void backToProfile() => _navigator.pop();

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    _secondsSinceSent++;
    if (isExpired) {
      _ticker?.cancel();
      _codeError = null;
    }
    _notify();
  }

  /// Typing a digit clears the error. Moving the cursor does not.
  void _onCodeChanged() {
    if (code.text == _lastCode) return;
    _lastCode = code.text;
    _codeError = null;
    _notify();
  }

  void _notify() {
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _ticker?.cancel();
    code.removeListener(_onCodeChanged);
    newPassword.removeListener(_notify);
    confirmPassword.removeListener(_notify);
    code.dispose();
    newPassword.dispose();
    confirmPassword.dispose();
    super.dispose();
  }
}
