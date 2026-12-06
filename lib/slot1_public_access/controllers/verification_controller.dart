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

/// Handles the 6-digit code (Final Paper 2.3.1.4 and 3.3.2).
///
/// Each code is valid for five minutes. A new code can be requested one
/// minute after the last one; a new code replaces the earlier one. For
/// registration, switching between email and SMS also sends a new code.
/// The timers here only show the user what the server enforces. Code
/// lifetime and resend interval must be set in Supabase Auth (see
/// supabase/README.md); the UI alone does not enforce them.
class VerificationController extends ChangeNotifier {
  VerificationController(
    this._navigator, {
    required this.purpose,
    required this.email,
    this.contactNumber,
    this.details,
    AccountService? accounts,
  }) : _accounts = accounts ?? accountService {
    _secondsSinceSent = details?.codeAgeSeconds ?? 0;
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

  /// The registered mobile number, for "Use SMS instead".
  final String? contactNumber;

  /// The registration to create once the code is right.
  final RegistrationDetails? details;

  final TextEditingController code = TextEditingController();

  CodeChannel _channel = CodeChannel.email;
  int _secondsSinceSent = 0;
  Timer? _ticker;
  String? _codeError;
  BannerMessage? _notice;
  String? _waitMessage;
  bool _isBusy = false;
  bool _isSending = false;
  bool _isDone = false;
  bool _isDisposed = false;
  String _lastCode = '';

  bool get isRegistration => purpose == VerificationPurpose.registration;
  CodeChannel get channel => _channel;

  bool get isExpired => _secondsSinceSent >= codeLifetimeSeconds;

  /// True during the one-minute wait after a code is sent.
  bool get isWaitingToResend => _secondsSinceSent < resendWaitSeconds;

  /// "04:48".
  String get timeLeft => FormRules.minutesSeconds(
    Duration(seconds: codeLifetimeSeconds - _secondsSinceSent),
  );

  /// "00:48".
  String get resendTimeLeft => FormRules.minutesSeconds(
    Duration(seconds: resendWaitSeconds - _secondsSinceSent),
  );

  /// Red text under the boxes, or null.
  String? get codeError => _codeError;

  /// Blue banner after a new code was sent, or null.
  BannerMessage? get notice => _notice;

  /// "Please wait 42 seconds ...", or null.
  String? get waitMessage => _waitMessage;

  /// "ga••••••.lim@gmail.com" or "+63 917 ••• 4567".
  String get sentTo => _channel == CodeChannel.email
      ? FormRules.maskEmail(email)
      : FormRules.maskContactNumber(contactNumber ?? '');

  /// True while the code is being checked.
  bool get isBusy => _isBusy;

  /// "Use SMS instead" is offered only when codes can be sent by SMS.
  bool get canSwitchChannel =>
      isRegistration && contactNumber != null && _accounts.canSendSms;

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

  /// The Resend button. During the wait it only says how long to wait.
  void resend() {
    if (isWaitingToResend) {
      final int seconds = resendWaitSeconds - _secondsSinceSent;
      _waitMessage =
          'Please wait $seconds ${seconds == 1 ? 'second' : 'seconds'} '
          'before requesting another code.';
      _notify();
      return;
    }
    _sendNewCode(newCodeNotice: true);
  }

  /// "Send a new code" or "Request a new code" after the code expired.
  void requestNewCode() {
    _sendNewCode(newCodeNotice: isRegistration);
  }

  /// "Use SMS instead" or "Use email instead" (registration only). Available
  /// once the one-minute wait ends.
  void switchChannel() {
    if (!canSwitchChannel || isWaitingToResend) return;
    final CodeChannel next = _channel == CodeChannel.email
        ? CodeChannel.sms
        : CodeChannel.email;
    _sendNewCode(
      channel: next,
      notice: next == CodeChannel.sms
          ? const BannerMessage.info(
              'A new code was sent by SMS. The earlier email code is no longer '
              'valid.',
            )
          : const BannerMessage.info(
              'A new code was sent by email. The earlier SMS code is no '
              'longer valid.',
            ),
    );
  }

  /// Asks the server for a new code. On success the timers restart and,
  /// with [newCodeNotice] or [notice], a blue banner says a new code was sent.
  Future<void> _sendNewCode({
    CodeChannel? channel,
    BannerMessage? notice,
    bool newCodeNotice = false,
  }) async {
    if (_isDone || _isSending) return;
    final CodeChannel target = channel ?? _channel;
    _isSending = true;
    _notify();
    final CodeRequest answer;
    try {
      final RegistrationDetails? registration = details;
      answer = registration != null
          ? await _accounts.sendRegistrationCode(
              registration,
              channel: target,
              resend: target == CodeChannel.email,
            )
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
        // The server's own wait: line the countdown up with it.
        _secondsSinceSent = resendWaitSeconds - seconds;
        if (_secondsSinceSent < 0) _secondsSinceSent = 0;
        _waitMessage =
            'Please wait $seconds ${seconds == 1 ? 'second' : 'seconds'} '
            'before requesting another code.';
        _startTicker();
      case CodeSent():
        _channel = target;
        code.clear();
        _codeError = null;
        _waitMessage = null;
        _secondsSinceSent = 0;
        _notice =
            notice ??
            (newCodeNotice
                ? BannerMessage.info(
                    'A new code was sent to $sentTo. The earlier code is no '
                    'longer valid.',
                  )
                : null);
        _startTicker();
    }
    _notify();
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    _secondsSinceSent++;
    if (_secondsSinceSent >= resendWaitSeconds) _waitMessage = null;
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
    code.dispose();
    super.dispose();
  }
}
