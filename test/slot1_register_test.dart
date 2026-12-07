import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/slot1_public_access/controllers/verification_controller.dart';
import 'package:itraceph/slot1_public_access/models/account.dart';
import 'package:itraceph/slot1_public_access/models/sample_accounts.dart';
import 'package:itraceph/slot1_public_access/services/account_service.dart';
import 'package:itraceph/slot1_public_access/utils/form_rules.dart';
import 'package:itraceph/slot1_public_access/views/account_status_views.dart';
import 'package:itraceph/slot1_public_access/views/login_view.dart';
import 'package:itraceph/slot1_public_access/views/register_view.dart';
import 'package:itraceph/slot1_public_access/views/verification_view.dart';
import 'package:itraceph/slot1_public_access/views/welcome_view.dart';
import 'package:itraceph/slot1_public_access/views/widgets/form_banner.dart';
import 'package:itraceph/slot1_public_access/views/widgets/form_parts.dart';
import 'package:itraceph/slot1_public_access/views/widgets/otp_code_input.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/views/reporting_user_dashboard_view.dart';

import 'slot1_test_helpers.dart';

/// An invented address that no sample account uses.
const String newEmail = 'ana.cruz.demo@email.com';
const String newPassword = 'Sample#2026';

Future<void> openRegister(WidgetTester tester, {Size? size}) => openRoutes(
  tester,
  [AppRoutes.welcome, AppRoutes.register],
  size: size ?? const Size(390, 844),
);

String? bannerText(WidgetTester tester) {
  final Finder banner = find.byType(FormBanner);
  if (banner.evaluate().isEmpty) return null;
  return tester.widget<FormBanner>(banner.first).message.text;
}

Future<void> type(WidgetTester tester, String label, String text) async {
  await tester.ensureVisible(fieldLabelled(label));
  await tester.pumpAndSettle();
  await tester.enterText(fieldLabelled(label), text);
  await tester.pump();
}

Future<void> pick(WidgetTester tester, String label, String option) async {
  await tester.ensureVisible(fieldLabelled(label));
  await tester.pumpAndSettle();
  await tester.tap(fieldLabelled(label));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(ListTile, option));
  await tester.pumpAndSettle();
}

/// The Figma 1.3.1 sample form, with [email] and [birthdate] swapped in.
Future<void> fillForm(
  WidgetTester tester, {
  String email = newEmail,
  String birthdate = '03141998',
  bool acceptPrivacy = true,
}) async {
  await type(tester, 'First Name', 'Ana');
  await type(tester, 'Surname', 'Cruz');
  await type(tester, 'Birthdate', birthdate);
  await pick(tester, 'Sex', 'Female');
  await type(tester, 'Personal Email Address', email);
  await type(tester, 'Contact Number', '09170000000');
  await pick(tester, 'City / Municipality', 'Makati City');
  await type(tester, 'Password', newPassword);
  await type(tester, 'Confirm Password', newPassword);
  if (acceptPrivacy) {
    await tester.ensureVisible(find.byType(PrivacyCheckbox));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PrivacyCheckbox));
    await tester.pump();
  }
}

Future<void> submit(WidgetTester tester) async {
  final Finder button = find.widgetWithText(FilledButton, 'Create account');
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Finder get codeBox => find.descendant(
  of: find.byType(OtpCodeInput),
  matching: find.byType(TextField),
);

void main() {
  setUp(useFreshAccounts);

  group('Create account (Figma 1.3)', () {
    testWidgets('Shows every field, Confirm Password included', (tester) async {
      await openRegister(tester);
      expect(find.text('Join iTracePH'), findsOneWidget);
      for (final label in [
        'First Name',
        'Middle Name (optional)',
        'Surname',
        'Birthdate',
        'Sex',
        'Personal Email Address',
        'Contact Number',
        'City / Municipality',
        'Password',
        'Confirm Password',
      ]) {
        expect(fieldLabelled(label), findsOneWidget, reason: label);
      }
    });

    testWidgets('An empty form lists what is missing (1.3.2)', (tester) async {
      await openRegister(tester);
      await submit(tester);
      expect(
        bannerText(tester),
        'All required fields must be completed before you continue.',
      );
      expect(errorOf(tester, 'First Name'), 'Enter your first name.');
      expect(errorOf(tester, 'Middle Name (optional)'), isNull);
      expect(errorOf(tester, 'Sex'), 'Select an option.');
      expect(
        errorOf(tester, 'Personal Email Address'),
        'Enter your email address.',
      );
      expect(errorOf(tester, 'Password'), 'Enter a password.');
      expect(
        errorOf(tester, 'City / Municipality'),
        'Select your city or municipality.',
      );
      expect(
        find.text('You must agree to the Privacy Terms to continue.'),
        findsOneWidget,
      );
      expect(find.byType(VerificationView), findsNothing);
    });

    testWidgets('Wrong formats are named field by field (1.3.3)', (
      tester,
    ) async {
      await openRegister(tester);
      await fillForm(tester, email: 'ana.cruz@');
      await type(tester, 'First Name', 'Ana2');
      await type(tester, 'Password', 'short');
      await tester.enterText(fieldLabelled('Contact Number'), '');
      await submit(tester);
      expect(
        bannerText(tester),
        'Complete all required fields and correct the highlighted details.',
      );
      expect(errorOf(tester, 'First Name'), 'Use letters only.');
      expect(
        errorOf(tester, 'Personal Email Address'),
        'Enter a valid email address.',
      );
      expect(
        errorOf(tester, 'Contact Number'),
        'Enter your 11-digit contact number.',
      );
      expect(errorOf(tester, 'Password'), 'Use at least 8 characters.');
      expect(errorOf(tester, 'Confirm Password'), 'Passwords do not match.');

      const String correctedPassword = 'Correct#2026';
      await type(tester, 'Password', correctedPassword);
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();
      final String editedPassword = correctedPassword.substring(
        0,
        correctedPassword.length - 1,
      );
      expect(
        tester.widget<TextField>(fieldLabelled('Password')).controller!.text,
        editedPassword,
      );
      final TextField passwordField = tester.widget<TextField>(
        fieldLabelled('Password'),
      );
      expect(passwordField.focusNode!.hasFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();
      expect(passwordField.controller!.text, editedPassword.substring(0, 10));
      passwordField.controller!.selection = const TextSelection.collapsed(
        offset: 4,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();
      expect(passwordField.controller!.text, 'Corect#20');
      await type(tester, 'Confirm Password', editedPassword);
      expect(
        tester
            .widget<TextField>(fieldLabelled('Confirm Password'))
            .controller!
            .text,
        editedPassword,
      );
    });

    testWidgets('Email format feedback updates while typing', (tester) async {
      await openRegister(tester);
      final Finder email = fieldLabelled('Personal Email Address');
      await tester.enterText(email, 'ana@');
      await tester.pump();
      expect(find.text('Enter a valid email address.'), findsOneWidget);

      await tester.enterText(email, 'ana@example.com');
      await tester.pump();
      expect(find.text('Enter a valid email address.'), findsNothing);
      expect(find.byType(VerificationView), findsNothing);
    });

    testWidgets('Backspace works with the password shown or hidden', (
      tester,
    ) async {
      await openRegister(tester);
      final Finder password = fieldLabelled('Password');
      await tester.enterText(password, 'Alpha#2026');
      await tester.pump();

      TextField field = tester.widget<TextField>(password);
      final TextEditingController controller = field.controller!;
      final FocusNode focusNode = field.focusNode!;
      controller.selection = const TextSelection.collapsed(offset: 5);

      await tester.ensureVisible(find.text('Show').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Show').first);
      await tester.pump();
      await tester.pump();
      expect(tester.widget<TextField>(password).obscureText, isFalse);
      expect(focusNode.hasFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();
      expect(controller.text, 'Alph#2026');

      await tester.ensureVisible(find.text('Hide').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hide').first);
      await tester.pump();
      await tester.pump();
      field = tester.widget<TextField>(password);
      expect(field.obscureText, isTrue);
      expect(focusNode.hasFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();
      expect(controller.text, 'Alp#2026');
    });

    final DateTime now = DateTime.now();
    String typed(DateTime date) =>
        FormRules.formatBirthdate(date).replaceAll(' / ', '');
    final Map<String, (String, String, String)> birthdates = {
      'not a real date': (
        '02302000',
        'Please check your birthdate. Enter a real date.',
        'Ensure birthdate is valid.',
      ),
      'in the future': (
        typed(DateTime(now.year + 1, 1, 15)),
        'Please check your birthdate. It can’t be a future date.',
        'Birthdate can’t be in the future.',
      ),
      'under 18': (
        typed(DateTime(now.year - 10, 1, 15)),
        'Your birthdate can’t be accepted. You must be at least 18 years old '
            'to create an account.',
        'You must be at least 18 years old to register.',
      ),
    };
    birthdates.forEach((name, check) {
      testWidgets('A birthdate $name has its own banner (1.3.6–1.3.8)', (
        tester,
      ) async {
        await openRegister(tester);
        await fillForm(tester, birthdate: check.$1);
        await submit(tester);
        expect(bannerText(tester), check.$2);
        expect(errorOf(tester, 'Birthdate'), check.$3);
      });
    });

    testWidgets('A registered email is refused (1.3.5)', (tester) async {
      await openRegister(tester);
      await fillForm(tester, email: 'gabrielle.lim@gmail.com');
      await submit(tester);
      expect(
        bannerText(tester),
        'This email address is already registered. Log in or use a different '
        'email.',
      );
      expect(
        errorOf(tester, 'Personal Email Address'),
        'This email address is already registered.',
      );
    });

    testWidgets('A restricted email opens Registration unavailable (1.3.9)', (
      tester,
    ) async {
      await openRegister(tester);
      await fillForm(tester, email: sampleRestrictions.keys.first);
      await submit(tester);
      expect(find.byType(RegistrationRestrictedView), findsOneWidget);
      expect(find.text(sampleRestrictions.values.first), findsOneWidget);
    });

    testWidgets('The whole form scrolls on a large phone (Figma 1.3.1)', (
      tester,
    ) async {
      // iPhone 17 Pro Max.
      await openRegister(tester, size: const Size(440, 956));
      final double top = tester.getTopLeft(fieldLabelled('First Name')).dy;
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -600),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(fieldLabelled('First Name')).dy,
        lessThan(top - 500),
      );
      expect(find.byType(PrivacyCheckbox), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Create account stays at the bottom without scrolling', (
      tester,
    ) async {
      await openRegister(tester);
      final Rect button = tester.getRect(
        find.widgetWithText(FilledButton, 'Create account'),
      );
      expect(button.bottom, lessThanOrEqualTo(844));
      expect(button.top, greaterThan(844 - 100));
    });

    testWidgets('The contact number is spaced as typed', (tester) async {
      await openRegister(tester);
      await type(tester, 'Contact Number', '09171234567');
      final TextField field = tester.widget(fieldLabelled('Contact Number'));
      expect(field.controller!.text, '0917 123 4567');
    });

    testWidgets('The calendar icon opens a date picker', (tester) async {
      await openRegister(tester);
      await tester.tap(find.byTooltip('Choose a date'));
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsOneWidget);
    });

    testWidgets('Log in replaces the form, so Back returns to Welcome', (
      tester,
    ) async {
      await openRegister(tester);
      await doubleTapAndSettle(tester, find.text('Log in'));
      expect(find.byType(LoginView), findsOneWidget);
      expect(find.byType(RegisterView, skipOffstage: false), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(WelcomeView), findsOneWidget);
    });

    testWidgets('No overflow on a small phone with every error', (
      tester,
    ) async {
      await openRegister(tester, size: const Size(320, 568));
      await submit(tester);
      expect(tester.takeException(), isNull);
    });
  });

  group('Verify your account (Figma 1.4)', () {
    testWidgets('A valid form opens the code page for its email', (
      tester,
    ) async {
      await openRegister(tester);
      await fillForm(tester);
      await submit(tester);
      expect(find.byType(VerificationView), findsOneWidget);
      expect(
        find.text('We sent a code to ${FormRules.maskEmail(newEmail)}'),
        findsOneWidget,
      );
      // Verify stays grey until a digit is typed.
      FilledButton verify() =>
          tester.widget(find.widgetWithText(FilledButton, 'Verify'));
      expect(verify().onPressed, isNull);
      await tester.enterText(codeBox, '1');
      await tester.pump();
      expect(verify().onPressed, isNotNull);
    });

    testWidgets('Short and wrong codes are explained (1.4.2)', (tester) async {
      await openRegister(tester);
      await fillForm(tester);
      await submit(tester);

      await tester.enterText(codeBox, '123');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Verify'));
      await tester.pumpAndSettle();
      expect(find.text('Enter all 6 digits of the code.'), findsOneWidget);

      await tester.enterText(codeBox, '654321');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Verify'));
      await tester.pumpAndSettle();
      expect(
        find.text('Incorrect code. Enter the most recent code we sent you.'),
        findsOneWidget,
      );
    });

    testWidgets('Resend cooldown and temporary feedback (1.4.3)', (
      tester,
    ) async {
      await openRegister(tester);
      await fillForm(tester);
      await submit(tester);

      expect(find.text('Code expires in 05:00'), findsOneWidget);
      expect(find.text('Resend code in 01:00'), findsOneWidget);
      expect(
        tester.widget<ResendButton>(find.byType(ResendButton)).onTap,
        isNull,
      );

      await tester.pump(const Duration(seconds: 60));
      expect(find.text('Resend code'), findsOneWidget);
      expect(
        tester.widget<ResendButton>(find.byType(ResendButton)).onTap,
        isNotNull,
      );
      await tester.tap(find.byType(ResendButton));
      await tester.pump();
      expect(
        find.text('A new verification code has been sent to your email.'),
        findsOneWidget,
      );
      expect(find.text('Code expires in 05:00'), findsOneWidget);
      expect(find.text('Resend code in 01:00'), findsOneWidget);

      await tester.pump(const Duration(seconds: 5));
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.text('A new verification code has been sent to your email.'),
        findsNothing,
      );
      expect(find.text('Code expires in 04:55'), findsOneWidget);
      expect(find.text('Resend code in 00:55'), findsOneWidget);
    });

    testWidgets('A repeated resend is rejected during cooldown', (
      tester,
    ) async {
      late VerificationController controller;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              controller = VerificationController(
                Navigator.of(context),
                purpose: VerificationPurpose.registration,
                email: newEmail,
                details: RegistrationDetails(
                  firstName: 'Ana',
                  surname: 'Cruz',
                  birthdate: DateTime(1998, 3, 14),
                  sex: 'Female',
                  email: newEmail,
                  contactNumber: '09170000000',
                  city: 'Makati City',
                  password: newPassword,
                ),
                accounts: DemoAccountService(),
              );
              return const SizedBox();
            },
          ),
        ),
      );
      controller.resend();
      expect(
        controller.resendFeedback,
        'Please wait before requesting another code.',
      );
      expect(controller.timeLeft, '05:00');
      expect(controller.resendTimeLeft, '01:00');

      await tester.pump(const Duration(seconds: 5));
      expect(controller.resendFeedback, isNull);
      expect(controller.timeLeft, '04:55');
      expect(controller.resendTimeLeft, '00:55');
      controller.dispose();
    });

    testWidgets('Verify layout adapts to short and tall screens', (
      tester,
    ) async {
      final RegistrationDetails details = RegistrationDetails(
        firstName: 'Ana',
        surname: 'Cruz',
        birthdate: DateTime(1998, 3, 14),
        sex: 'Female',
        email: newEmail,
        contactNumber: '09170000000',
        city: 'Makati City',
        password: newPassword,
      );

      for (final (name, size) in [
        ('compact', const Size(320, 568)),
        ('tall', const Size(390, 844)),
      ]) {
        await openRoutes(
          tester,
          [AppRoutes.welcome, AppRoutes.registerVerify],
          arguments: details,
          size: size,
        );
        expect(tester.takeException(), isNull, reason: name);
        expect(find.text('Code expires in 05:00'), findsOneWidget);
        if (name == 'tall') {
          expect(tester.getTopLeft(find.byType(HeroIcon)).dy, greaterThan(100));
        }
        await tester.pumpWidget(const SizedBox.shrink());
      }
    });

    testWidgets('After 5 minutes the code expires (1.4.4)', (tester) async {
      await openRegister(tester);
      await fillForm(tester);
      await submit(tester);

      await tester.pump(const Duration(minutes: 5));
      expect(
        find.text('This code has expired. Request a new one.'),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Send a new code'));
      await tester.pump();
      expect(find.widgetWithText(FilledButton, 'Verify'), findsOneWidget);
    });

    testWidgets(
      'Email-only verification hides SMS switching and allows changing email '
      '(1.4.1)',
      (tester) async {
        await openRegister(tester);
        await fillForm(tester);
        await submit(tester);

        expect(find.text('use SMS instead'), findsNothing);
        expect(find.text('Use email instead'), findsNothing);
        expect(
          find.text(
            'Never share this code with anyone, even if they claim to be from '
            'iTracePH.',
          ),
          findsOneWidget,
        );
        expect(find.text('Wrong email?'), findsOneWidget);
        await tester.tap(find.text('Change it'));
        await tester.pumpAndSettle();
        expect(find.byType(RegisterView), findsOneWidget);
      },
    );

    testWidgets('The right code creates the account; it can then log in', (
      tester,
    ) async {
      await openRegister(tester);
      await fillForm(tester);
      await submit(tester);

      await tester.enterText(codeBox, demoVerificationCode);
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Verify'));
      await tester.pumpAndSettle();
      expect(find.byType(AccountCreatedView), findsOneWidget);
      expect(find.byType(RegisterView, skipOffstage: false), findsNothing);

      await doubleTapAndSettle(
        tester,
        find.widgetWithText(FilledButton, 'Log in'),
      );
      expect(find.byType(LoginView), findsOneWidget);
      await logIn(tester, newEmail, newPassword);
      expect(find.byType(ReportingUserDashboardView), findsOneWidget);

      // Back from the new account's home reaches Log In, then Welcome.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(WelcomeView), findsOneWidget);
    });
  });
}
