import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/utils/page_opener.dart';
import '../models/account.dart';
import '../models/banner_message.dart';
import '../services/account_service.dart';
import '../utils/form_rules.dart';
import 'verification_controller.dart';

/// The fields of the Create Account form.
enum RegisterField {
  firstName,
  middleName,
  surname,
  birthdate,
  sex,
  email,
  contactNumber,
  city,
  password,
  confirmPassword,
}

/// Handles the Create Account form (Figma 1.3, Final Paper 2.3.1.4).
///
/// Messages appear after Create account is tapped, in this order: missing
/// fields, then wrong formats, then the birthdate, then the email checks.
class RegisterController extends ChangeNotifier {
  RegisterController(
    this._navigator, {
    AccountService? accounts,
    DateTime Function()? clock,
  }) : _pages = PageOpener(_navigator),
       _accounts = accounts ?? accountService,
       _clock = clock ?? DateTime.now {
    email.addListener(_onEmailChanged);
  }

  final NavigatorState _navigator;
  final PageOpener _pages;
  final AccountService _accounts;
  final DateTime Function() _clock;

  final TextEditingController firstName = TextEditingController();
  final TextEditingController middleName = TextEditingController();
  final TextEditingController surname = TextEditingController();
  final TextEditingController birthdate = TextEditingController();
  final TextEditingController sex = TextEditingController();
  final TextEditingController email = TextEditingController();
  final TextEditingController contactNumber = TextEditingController();
  final TextEditingController city = TextEditingController();
  final TextEditingController password = TextEditingController();
  final TextEditingController confirmPassword = TextEditingController();
  final FocusNode passwordFocus = FocusNode();
  final FocusNode confirmPasswordFocus = FocusNode();

  final Map<RegisterField, String> _errors = {};
  final Set<RegisterField> _highlighted = {};
  BannerMessage? _banner;
  String? _privacyError;
  bool _isPasswordVisible = false;
  bool _isConfirmVisible = false;
  bool _pushNotifications = false;
  bool _emailNotifications = false;
  bool _acceptedPrivacy = false;
  bool _isLeaving = false;
  bool _isBusy = false;
  bool _isDisposed = false;
  bool _hasAttemptedCreate = false;
  int _codeAgeSeconds = 0;

  BannerMessage? get banner => _banner;
  String? errorOf(RegisterField field) => _errors[field];
  bool isHighlighted(RegisterField field) => _highlighted.contains(field);
  String? get privacyError => _privacyError;
  bool get isPasswordVisible => _isPasswordVisible;
  bool get isConfirmVisible => _isConfirmVisible;
  bool get pushNotifications => _pushNotifications;
  bool get emailNotifications => _emailNotifications;
  bool get acceptedPrivacy => _acceptedPrivacy;

  /// True while the email is checked and the code is sent. The button shows
  /// a spinner and ignores taps (QA 1.3.23, 1.3.25).
  bool get isBusy => _isBusy;

  void togglePassword() {
    _isPasswordVisible = !_isPasswordVisible;
    notifyListeners();
  }

  void toggleConfirm() {
    _isConfirmVisible = !_isConfirmVisible;
    notifyListeners();
  }

  void setPushNotifications(bool value) {
    _pushNotifications = value;
    notifyListeners();
  }

  void setEmailNotifications(bool value) {
    _emailNotifications = value;
    notifyListeners();
  }

  void setAcceptedPrivacy(bool value) {
    _acceptedPrivacy = value;
    if (value) _privacyError = null;
    notifyListeners();
  }

  void selectSex(String value) {
    sex.text = value;
    notifyListeners();
  }

  void selectCity(String value) {
    city.text = value;
    notifyListeners();
  }

  void selectBirthdate(DateTime value) {
    birthdate.text = FormRules.formatBirthdate(value);
    notifyListeners();
  }

  void goBack() => _navigator.maybePop();

  /// Replaces this page, so Back from Log In returns to Welcome.
  void logIn() {
    if (_isLeaving) return;
    _isLeaving = true;
    _navigator.pushReplacementNamed(AppRoutes.login);
  }

  /// Checks the form, then the email with the server, then sends the code.
  /// Returns true when the banner changed, so the page can scroll up to it.
  Future<bool> createAccount() async {
    if (_isBusy) return false;
    _hasAttemptedCreate = true;
    _errors.clear();
    _highlighted.clear();
    _banner = null;
    _privacyError = null;

    final bool requiredIsValid = _checkRequired();
    final bool formatsAreValid = _checkFormats();
    if (!requiredIsValid || !formatsAreValid) {
      if (!requiredIsValid && !formatsAreValid) {
        _banner = const BannerMessage.danger(
          'Complete all required fields and correct the highlighted details.',
        );
      }
      notifyListeners();
      return true;
    }

    final RegistrationDetails details = RegistrationDetails(
      firstName: firstName.text.trim(),
      middleName: middleName.text.trim(),
      surname: surname.text.trim(),
      birthdate: FormRules.parseBirthdate(birthdate.text)!,
      sex: sex.text,
      email: email.text.trim(),
      contactNumber: contactNumber.text.replaceAll(' ', ''),
      city: city.text,
      password: password.text,
      pushNotifications: _pushNotifications,
      emailNotifications: _emailNotifications,
    );

    _isBusy = true;
    notifyListeners();
    final bool canContinue;
    try {
      canContinue =
          await _checkEligibility(details.email) && await _sendCode(details);
    } on AccountServiceOffline {
      // Everything typed stays; nothing is created (QA 1.3.24).
      _banner = const BannerMessage.danger(connectionProblemMessage);
      return _finish(true);
    } on AccountServiceFailure catch (failure) {
      _banner = BannerMessage.danger(failure.message);
      return _finish(true);
    } finally {
      _isBusy = false;
    }
    if (!canContinue) return _finish(_banner != null);
    _notify();

    await _pages.open(
      AppRoutes.registerVerify,
      arguments: details.withCodeAge(_codeAgeSeconds),
    );
    return false;
  }

  bool _finish(bool showsBanner) {
    _notify();
    return showsBanner;
  }

  /// Sends the code before the code page opens. A code sent less than a
  /// minute ago is still valid, so the page opens with it.
  /// Sends the code before the code page opens. A code sent less than a
  /// minute ago is still valid, so the page opens with it, and its
  /// countdowns start from that code's real age.
  Future<bool> _sendCode(RegistrationDetails details) async {
    final CodeRequest answer = await _accounts.sendRegistrationCode(details);
    _codeAgeSeconds = switch (answer) {
      CodeTooSoon(:final seconds) =>
        (VerificationController.resendWaitSeconds - seconds)
            .clamp(0, VerificationController.resendWaitSeconds)
            .toInt(),
      CodeSent() => 0,
    };
    return true;
  }

  /// Figma 1.3.2.
  bool _checkRequired() {
    void need(TextEditingController field, RegisterField key, String message) {
      if (field.text.trim().isEmpty) _errors[key] = message;
    }

    need(firstName, RegisterField.firstName, 'Enter your first name.');
    need(surname, RegisterField.surname, 'Enter your surname.');
    need(birthdate, RegisterField.birthdate, 'Select your birthdate.');
    need(sex, RegisterField.sex, 'Select an option.');
    need(email, RegisterField.email, 'Enter your email address.');
    need(
      contactNumber,
      RegisterField.contactNumber,
      'Enter your 11-digit contact number.',
    );
    need(city, RegisterField.city, 'Select your city or municipality.');
    need(password, RegisterField.password, 'Enter a password.');
    // Figma shows the empty confirm box in red, without a message.
    if (confirmPassword.text.isEmpty) {
      _highlighted.add(RegisterField.confirmPassword);
    }
    if (!_acceptedPrivacy) {
      _privacyError = 'You must agree to the Privacy Terms to continue.';
    }

    if (_errors.isEmpty && _highlighted.isEmpty && _privacyError == null) {
      return true;
    }
    _banner = const BannerMessage.danger(
      'All required fields must be completed before you continue.',
    );
    return false;
  }

  /// Figma 1.3.3, 1.3.4, 1.3.6, 1.3.7 and 1.3.8.
  bool _checkFormats() {
    final Map<RegisterField, String> formatErrors = {};
    for (final (field, key) in [
      (firstName, RegisterField.firstName),
      (middleName, RegisterField.middleName),
      (surname, RegisterField.surname),
    ]) {
      final String value = field.text.trim();
      if (value.isNotEmpty && !FormRules.isName(value)) {
        formatErrors[key] = 'Use letters only.';
      }
    }
    final String emailValue = email.text.trim();
    if (emailValue.isNotEmpty && !FormRules.isEmail(emailValue)) {
      formatErrors[RegisterField.email] = 'Enter a valid email address.';
    }
    if (contactNumber.text.trim().isNotEmpty &&
        !FormRules.isContactNumber(contactNumber.text)) {
      formatErrors[RegisterField.contactNumber] =
          'Contact number must be exactly 11 digits.';
    }
    if (password.text.isNotEmpty) {
      final String? passwordError = FormRules.passwordRuleError(password.text);
      if (passwordError != null) {
        formatErrors[RegisterField.password] = passwordError;
      }
    }
    if (confirmPassword.text.isNotEmpty &&
        confirmPassword.text != password.text) {
      formatErrors[RegisterField.confirmPassword] = 'Passwords do not match.';
    }

    final (String, String)? birthdateProblem = birthdate.text.trim().isEmpty
        ? null
        : _birthdateProblem();
    if (birthdateProblem != null) {
      formatErrors[RegisterField.birthdate] = birthdateProblem.$2;
    }

    if (formatErrors.isEmpty) return true;
    _errors.addAll(formatErrors);
    // A birthdate problem alone has its own banner (Figma 1.3.6–1.3.8).
    _banner = BannerMessage.danger(
      formatErrors.length == 1 &&
              _errors.length == 1 &&
              birthdateProblem != null
          ? birthdateProblem.$1
          : 'Some details are in the wrong format. Check the highlighted '
                'fields.',
    );
    return false;
  }

  /// The banner and field messages for an unusable birthdate, or null.
  (String, String)? _birthdateProblem() {
    final DateTime? date = FormRules.parseBirthdate(birthdate.text);
    // Before 1900 is unrealistic (Final Paper 2.3.1.4).
    if (date == null || date.year < 1900) {
      return (
        'Please check your birthdate. Enter a real date.',
        'Ensure birthdate is valid.',
      );
    }
    final DateTime now = _clock();
    final DateTime today = DateTime(now.year, now.month, now.day);
    if (date.isAfter(today)) {
      return (
        'Please check your birthdate. It can’t be a future date.',
        'Birthdate can’t be in the future.',
      );
    }
    if (FormRules.age(date, today) < 18) {
      return (
        'Your birthdate can’t be accepted. You must be at least 18 years old '
            'to create an account.',
        'You must be at least 18 years old to register.',
      );
    }
    return null;
  }

  /// Figma 1.3.5 and 1.3.9.
  Future<bool> _checkEligibility(String typed) async {
    switch (await _accounts.emailStatus(typed)) {
      case EmailRestricted(:final reason):
        _pages.open(AppRoutes.registrationRestricted, arguments: reason);
        return false;
      case EmailRegistered():
        _banner = const BannerMessage.danger(
          'This email address is already registered. Log in or use a different '
          'email.',
        );
        _errors[RegisterField.email] =
            'This email address is already registered.';
        return false;
      case EmailAvailable():
        return true;
    }
  }

  // The page may be closed while the server answers.
  void _notify() {
    if (!_isDisposed) notifyListeners();
  }

  void _onEmailChanged() {
    final String value = email.text.trim();
    if (value.isEmpty) {
      if (_hasAttemptedCreate) {
        _errors[RegisterField.email] = 'Enter your email address.';
      } else {
        _errors.remove(RegisterField.email);
      }
    } else if (FormRules.isEmail(value)) {
      _errors.remove(RegisterField.email);
    } else if (_hasAttemptedCreate || value.contains('@')) {
      _errors[RegisterField.email] = 'Enter a valid email address.';
    } else {
      _errors.remove(RegisterField.email);
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    email.removeListener(_onEmailChanged);
    for (final field in [
      firstName,
      middleName,
      surname,
      birthdate,
      sex,
      email,
      contactNumber,
      city,
      password,
      confirmPassword,
    ]) {
      field.dispose();
    }
    passwordFocus.dispose();
    confirmPasswordFocus.dispose();
    super.dispose();
  }
}
