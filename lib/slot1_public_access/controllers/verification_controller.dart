import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../models/account.dart';
import '../models/banner_message.dart';
import '../services/account_service.dart';
import '../utils/form_rules.dart';

/// Why a code is being verified.
enum VerificationPurpose {
  /// After Create Account (Figma 1.4).
  registration,

  /// Step 2 of Forgot Password (Figma 1.5.5–1.5.7).
  passwordReset,
}

/// Handles the 6-digit email verification code (Final Paper 2.3.1.5, 2.3.1.6,
/// and 3.3.2).
///
/// Each code is valid for five minutes. A new code can be requested one
/// minute after the last one; a new code replaces the earlier one.
/// The client tracks expiration and cooldown for the UI and blocks local
/// resend attempts. Supabase remains authoritative for both limits (see
/// supabase/README.md).
class VerificationController extends ChangeNotifier {
  VerificationController(
    this._navigator, {
    required this.purpose,
    required this.email,
    this.details,
    AccountService? accounts,
  }) : _accounts = accounts ?? accountService {
    _codeAgeSeconds = details?.codeAgeSeconds ?? 0;
    _resendSecondsRemaining = resendWaitSeconds - _codeAgeSeconds > 0
        ? resendWaitSeconds - _codeAgeSeconds
        : 0;
    code.addListener(_onCodeChanged);
    _startTicker();
  }

  static const int codeLifetimeSeconds = 5 * 60;
  static const int resendWaitSeconds = 60;
  static const int codeLength = 6;

  final NavigatorState _navigator;
  final AccountService _accounts;
  final VerificationPurpose purpose;
  final String email;

  /// The registration to create once the code is right.
  final RegistrationDetails? details;

  final TextEditingController code = TextEditingController();

  int _codeAgeSeconds = 0;
  int _resendSecondsRemaining = 0;
  Timer? _ticker;
  Timer? _resendFeedbackTimer;
  String? _codeError;
  BannerMessage? _notice;
  String? _waitMessage;
  String? _resendFeedback;
  bool _isResendFeedbackError = false;
  bool _isBusy = false;
  bool _isSending = false;
  bool _isDone = false;
  bool _isDisposed = false;
  String _lastCode = '';

  bool get isRegistration => purpose == VerificationPurpose.registration;

  bool get isExpired => _codeAgeSeconds >= codeLifetimeSeconds;

  /// True during the one-minute wait after a code is sent.
  bool get isWaitingToResend => _resendSecondsRemaining > 0;

  /// "04:48".
  String get timeLeft => FormRules.minutesSeconds(
    Duration(seconds: codeLifetimeSeconds - _codeAgeSeconds),
  );

  /// "00:48".
  String get resendTimeLeft =>
      FormRules.minutesSeconds(Duration(seconds: _resendSecondsRemaining));

  /// Red text under the boxes, or null.
  String? get codeError => _codeError;

  /// Blue banner after a new code was sent, or null.
  BannerMessage? get notice => _notice;

  /// "Please wait 42 seconds ...", or null.
  String? get waitMessage => _waitMessage;

  String? get resendFeedback => _resendFeedback;
  bool get isResendFeedbackError => _isResendFeedbackError;

  /// "ga••••••.lim@gmail.com".
  String get sentTo => FormRules.maskEmail(email);

  /// True while the code is being checked.
  bool get isBusy => _isBusy;

  /// Verify stays grey until at least one digit is typed (Figma 1.4.1).
  bool get canVerify => code.text.isNotEmpty && !_isBusy && !isExpired;

  void goBack() => _navigator.maybePop();

  /// "Wrong email? Change it": back to the form.
  void changeEmail() => _navigator.maybePop();

  Future<void> verify() async {
    if (_isBusy || _isDone || isExpired) return;
    final String typed = code.text;
    if (typed.length < codeLength) {
      _codeError = 'Enter all 6 digits of the code.';
      _notify();
      return;
    }

    _isBusy = true;
    _notify();
    final bool isRight;
    try {
      final RegistrationDetails? registration = details;
      isRight = registration != null
          ? await _accounts.verifyRegistrationCode(registration, typed)
          : await _accounts.verifyPasswordResetCode(email, typed);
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
      _codeError = isRegistration
          ? 'Incorrect code. Enter the most recent code we sent you.'
          : 'Incorrect code. Check the code we sent and try again.';
      _notify();
      return;
    }

    _isDone = true;
    _ticker?.cancel();
    if (isRegistration) {
      // The account now exists. The form and this page close; Back from
      // "Account created" goes to Welcome.
      _navigator.pushNamedAndRemoveUntil(
        AppRoutes.accountCreated,
        (route) => route.settings.name == AppRoutes.welcome || route.isFirst,
      );
    } else {
      _navigator.pushReplacementNamed(
        AppRoutes.resetPassword,
        arguments: email,
      );
    }
  }

  /// The Resend button. During the wait, it reports the cooldown without
  /// sending another request.
  void resend() {
    if (isWaitingToResend) {
      if (isRegistration) {
        _showResendFeedback(
          'Please wait before requesting another code.',
          isError: true,
        );
      } else {
        final int seconds = _resendSecondsRemaining;
        _waitMessage =
            'Please wait $seconds ${seconds == 1 ? 'second' : 'seconds'} '
            'before requesting another code.';
      }
      _notify();
      return;
    }
    _sendNewCode(newCodeNotice: true, isResend: true);
  }

  /// "Send a new code" or "Request a new code" after the code expired.
  void requestNewCode() {
    _sendNewCode(newCodeNotice: isRegistration);
  }

  /// Asks the server for a new code. Success resets both timers; registration
  /// resends use inline feedback, while other requests may show a banner.
  Future<void> _sendNewCode({
    BannerMessage? notice,
    bool newCodeNotice = false,
    bool isResend = false,
  }) async {
    if (_isDone || _isSending || (isResend && isWaitingToResend)) return;
    _isSending = true;
    _notify();
    final CodeRequest answer;
    try {
      final RegistrationDetails? registration = details;
      answer = registration != null
          ? await _accounts.sendRegistrationCode(registration, resend: true)
          : await _accounts.sendPasswordResetCode(email);
    } on AccountServiceOffline {
      _notice = const BannerMessage.danger(connectionProblemMessage);
      return;
    } on AccountServiceFailure catch (failure) {
      _notice = BannerMessage.danger(failure.message);
      return;
    } finally {
      _isSending = false;
      _notify();
    }
    if (_isDisposed || _isDone) return;

    switch (answer) {
      case CodeTooSoon(:final seconds):
        // The server's own wait: line the resend cooldown up with it.
        _resendSecondsRemaining = seconds > 0 ? seconds : 0;
        if (isRegistration && isResend) {
          _showResendFeedback(
            'Please wait before requesting another code.',
            isError: true,
          );
        } else {
          _waitMessage =
              'Please wait $seconds ${seconds == 1 ? 'second' : 'seconds'} '
              'before requesting another code.';
        }
        _startTicker();
      case CodeSent():
        code.clear();
        _codeError = null;
        _waitMessage = null;
        _codeAgeSeconds = 0;
        _resendSecondsRemaining = resendWaitSeconds;
        if (isRegistration && isResend) {
          _notice = null;
          _showResendFeedback(
            'A new verification code has been sent to your email.',
            isError: false,
          );
        } else {
          _notice =
              notice ??
              (newCodeNotice
                  ? BannerMessage.info(
                      'A new code was sent to $sentTo. The earlier code is no '
                      'longer valid.',
                    )
                  : null);
        }
        _startTicker();
    }
    _notify();
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    if (_codeAgeSeconds < codeLifetimeSeconds) _codeAgeSeconds++;
    if (_resendSecondsRemaining > 0) _resendSecondsRemaining--;
    if (_resendSecondsRemaining == 0) _waitMessage = null;
    if (isExpired) {
      _ticker?.cancel();
      _codeError = null;
    }
    _notify();
  }

  void _showResendFeedback(String message, {required bool isError}) {
    _resendFeedbackTimer?.cancel();
    _resendFeedback = message;
    _isResendFeedbackError = isError;
    _resendFeedbackTimer = Timer(const Duration(seconds: 5), () {
      _resendFeedback = null;
      _notify();
    });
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
    _resendFeedbackTimer?.cancel();
    code.removeListener(_onCodeChanged);
    code.dispose();
    super.dispose();
  }
}
