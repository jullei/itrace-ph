import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/slot1_public_access/models/sample_accounts.dart';
import 'package:itraceph/slot1_public_access/utils/form_rules.dart';
import 'package:itraceph/slot1_public_access/views/account_status_views.dart';
import 'package:itraceph/slot1_public_access/views/forgot_password_views.dart';
import 'package:itraceph/slot1_public_access/views/login_view.dart';
import 'package:itraceph/slot1_public_access/views/verification_view.dart';
import 'package:itraceph/slot1_public_access/views/welcome_view.dart';
import 'package:itraceph/slot1_public_access/views/widgets/form_banner.dart';
import 'package:itraceph/slot1_public_access/views/widgets/otp_code_input.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/views/reporting_user_dashboard_view.dart';

import 'slot1_test_helpers.dart';

const String registered = 'gabrielle.lim@gmail.com';
const String newPassword = 'Changed#2026';

Future<void> openForgotPassword(WidgetTester tester) => openRoutes(tester, [
  AppRoutes.welcome,
  AppRoutes.login,
  AppRoutes.forgotPassword,
]);

String? bannerText(WidgetTester tester) {
  final Finder banner = find.byType(FormBanner);
  if (banner.evaluate().isEmpty) return null;
  return tester.widget<FormBanner>(banner.first).message.text;
}

Future<void> sendCode(WidgetTester tester, String email) async {
  await tester.enterText(fieldLabelled('Email address'), email);
  await tester.tap(find.widgetWithText(FilledButton, 'Send verification code'));
  await tester.pumpAndSettle();
}

Finder get codeBox => find.descendant(
  of: find.byType(OtpCodeInput),
  matching: find.byType(TextField),
);

/// From Forgot password to the Reset password page.
Future<void> reachResetPassword(WidgetTester tester) async {
  await openForgotPassword(tester);
  await sendCode(tester, registered);
  await tester.enterText(codeBox, demoVerificationCode);
  await tester.pump();
  await tester.tap(find.widgetWithText(FilledButton, 'Verify code'));
  await tester.pumpAndSettle();
  expect(find.byType(ResetPasswordView), findsOneWidget);
}

Future<void> reset(WidgetTester tester, String password, String confirm) async {
  await tester.enterText(fieldLabelled('New password'), password);
  await tester.enterText(fieldLabelled('Confirm new password'), confirm);
  final Finder button = find.widgetWithText(FilledButton, 'Reset password');
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  setUp(useFreshAccounts);

  group('Forgot password (Figma 1.5.1–1.5.4)', () {
    testWidgets('Shows the Figma text', (tester) async {
      await openForgotPassword(tester);
      for (final text in [
        'Reset your password',
        'Remembered it?',
        'Send verification code',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
    });

    testWidgets('An empty or badly formed email is explained', (tester) async {
      await openForgotPassword(tester);
      await sendCode(tester, '');
      expect(
        errorOf(tester, 'Email address'),
        'Enter your registered email address.',
      );
      await sendCode(tester, 'gabrielle.lim');
      expect(errorOf(tester, 'Email address'), 'Enter a valid email address.');
      expect(find.byType(VerificationView), findsNothing);
    });

    testWidgets('An unknown email is refused (1.5.4)', (tester) async {
      await openForgotPassword(tester);
      await sendCode(tester, 'not.registered.demo@email.com');
      expect(
        bannerText(tester),
        'We could not find an account associated with this email. Check the '
        'address or create an account.',
      );
      expect(
        errorOf(tester, 'Email address'),
        'No account is registered with this email address.',
      );
    });

    testWidgets('A registered email opens Verify code (1.5.5)', (tester) async {
      await openForgotPassword(tester);
      await sendCode(tester, registered);
      expect(find.byType(VerificationView), findsOneWidget);
      expect(find.text('Verify code'), findsWidgets);
      expect(
        find.text('We sent a code to ${FormRules.maskEmail(registered)}'),
        findsOneWidget,
      );
      // Email only: no SMS switch on this flow.
      expect(find.text('use SMS instead'), findsNothing);
    });

    testWidgets('A wrong code is explained (1.5.6)', (tester) async {
      await openForgotPassword(tester);
      await sendCode(tester, registered);
      await tester.enterText(codeBox, '000000');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Verify code'));
      await tester.pumpAndSettle();
      expect(
        find.text('Incorrect code. Check the code we sent and try again.'),
        findsOneWidget,
      );
    });

    testWidgets('An expired code asks for a new one (1.5.7)', (tester) async {
      await openForgotPassword(tester);
      await sendCode(tester, registered);
      await tester.pump(const Duration(minutes: 5));
      expect(
        bannerText(tester),
        'This code has expired. Codes are valid for 5 minutes. Request a new '
        'one to continue.',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Request a new code'));
      await tester.pump();
      expect(find.widgetWithText(FilledButton, 'Verify code'), findsOneWidget);
    });
  });

  group('Reset password (Figma 1.5.8–1.5.12)', () {
    testWidgets('Password can be edited repeatedly while rules update', (
      tester,
    ) async {
      await reachResetPassword(tester);
      final Finder field = fieldLabelled('New password');
      await tester.enterText(field, newPassword);
      await tester.pump();
      final TextField passwordField = tester.widget<TextField>(field);
      expect(passwordField.focusNode!.hasFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();
      expect(
        passwordField.controller!.text,
        newPassword.substring(0, newPassword.length - 2),
      );
    });

    testWidgets('Missing passwords are named', (tester) async {
      await reachResetPassword(tester);
      await reset(tester, '', '');
      expect(bannerText(tester), 'All fields are required.');
      expect(errorOf(tester, 'New password'), 'Enter a new password.');
      expect(
        errorOf(tester, 'Confirm new password'),
        'Confirm your new password.',
      );
    });

    testWidgets('A weak password is refused', (tester) async {
      await reachResetPassword(tester);
      await reset(tester, 'password', 'password');
      expect(
        errorOf(tester, 'New password'),
        'This password does not meet all the criteria.',
      );
      expect(find.byType(PasswordUpdatedView), findsNothing);
    });

    testWidgets('Different passwords are refused', (tester) async {
      await reachResetPassword(tester);
      await reset(tester, newPassword, 'Changed#2025');
      expect(
        errorOf(tester, 'Confirm new password'),
        "Passwords don't match. Re-enter the same password.",
      );
    });

    testWidgets('A good password updates the account; the old one stops', (
      tester,
    ) async {
      await reachResetPassword(tester);
      await reset(tester, newPassword, newPassword);
      expect(find.byType(PasswordUpdatedView), findsOneWidget);
      expect(find.byType(LoginView, skipOffstage: false), findsNothing);

      await doubleTapAndSettle(
        tester,
        find.widgetWithText(FilledButton, 'Back to Log in'),
      );
      expect(find.byType(LoginView), findsOneWidget);

      await logIn(tester, registered, demoPassword);
      expect(find.byType(LoginView), findsOneWidget);
      expect(bannerText(tester), startsWith('Incorrect email or password.'));

      await logIn(tester, registered, newPassword);
      expect(find.byType(ReportingUserDashboardView), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(WelcomeView), findsOneWidget);
    });
  });
}
