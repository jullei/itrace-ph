import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/shared/services/personnel_auth_service.dart';
import 'package:itraceph/shared/session/personnel_session.dart';
import 'package:itraceph/slot1_public_access/models/account.dart';
import 'package:itraceph/slot1_public_access/models/account_options.dart';
import 'package:itraceph/slot1_public_access/models/sample_accounts.dart';
import 'package:itraceph/slot1_public_access/views/account_status_views.dart';
import 'package:itraceph/slot1_public_access/views/forgot_password_views.dart';
import 'package:itraceph/slot1_public_access/views/login_view.dart';
import 'package:itraceph/slot1_public_access/views/register_view.dart';
import 'package:itraceph/slot1_public_access/views/welcome_view.dart';
import 'package:itraceph/slot1_public_access/views/widgets/form_banner.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/views/admin/admin_dashboard_view.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/views/reporting_user_dashboard_view.dart';
import 'package:itraceph/slot5_incident_management/views/personnel_dashboard_view.dart';

import 'slot1_test_helpers.dart';

/// Welcome, then Log In on top, as a user reaches it.
Future<void> openLogin(WidgetTester tester, {PersonnelSession? session}) =>
    openRoutes(tester, [AppRoutes.welcome, AppRoutes.login], session: session);

String? bannerText(WidgetTester tester) {
  final Finder banner = find.byType(FormBanner);
  if (banner.evaluate().isEmpty) return null;
  return tester.widget<FormBanner>(banner).message.text;
}

void main() {
  setUp(useFreshAccounts);

  testWidgets('Shows the Figma 1.2.1 text', (tester) async {
    await openLogin(tester);
    for (final text in [
      'Welcome back',
      'Log in with your registered email and password.',
      'Forgot password?',
      "Don't have an account?",
      'Register',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.byType(FormBanner), findsNothing);
  });

  testWidgets('Empty fields show the banner and both messages (1.2.2)', (
    tester,
  ) async {
    await openLogin(tester);
    await logIn(tester, '', '');
    expect(
      bannerText(tester),
      'All fields are required. Enter your email address and password.',
    );
    expect(errorOf(tester, 'Email address'), 'Enter your email address.');
    expect(errorOf(tester, 'Password'), 'Enter your password.');
  });

  testWidgets('A badly formed email is caught before checking (1.2.3)', (
    tester,
  ) async {
    await openLogin(tester);
    await logIn(tester, 'gabrielle.lim@', demoPassword);
    expect(
      bannerText(tester),
      'Some details are in the wrong format. Check them and try again.',
    );
    expect(errorOf(tester, 'Email address'), 'Enter a valid email address.');
    expect(errorOf(tester, 'Password'), isNull);
  });

  testWidgets('Wrong passwords count down, then lock for 15 minutes', (
    tester,
  ) async {
    await openLogin(tester);

    await logIn(tester, 'gabrielle.lim@gmail.com', 'wrong-pass1');
    expect(
      bannerText(tester),
      'Incorrect email or password. You have 2 attempts left before a '
      '15-minute lockout.',
    );
    expect(
      errorOf(tester, 'Password'),
      'Enter the correct email and password.',
    );

    await logIn(tester, 'gabrielle.lim@gmail.com', 'wrong-pass2');
    expect(
      bannerText(tester),
      'Incorrect email or password. You have 1 attempt left before a '
      '15-minute lockout.',
    );

    await logIn(tester, 'gabrielle.lim@gmail.com', 'wrong-pass3');
    expect(find.byType(LoginLockedView), findsOneWidget);
    expect(find.text('Too many attempts'), findsOneWidget);
    expect(find.textContaining(RegExp(r'^1[45]:\d\d$')), findsOneWidget);

    // Still locked, even with the right password.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await logIn(tester, 'gabrielle.lim@gmail.com', demoPassword);
    expect(find.byType(LoginLockedView), findsOneWidget);

    // Back to Welcome closes Log In too.
    await doubleTapAndSettle(
      tester,
      find.widgetWithText(OutlinedButton, 'Back to Welcome'),
    );
    expect(find.byType(WelcomeView), findsOneWidget);
    expect(find.byType(LoginView, skipOffstage: false), findsNothing);
  });

  testWidgets('Contact support on the locked page names the address', (
    tester,
  ) async {
    await openRoutes(tester, [AppRoutes.welcome, AppRoutes.loginLocked]);
    await tester.tap(find.text('Contact support'));
    await tester.pump();
    expect(find.text('Contact the Admin at $supportEmail.'), findsOneWidget);
  });

  testWidgets('A suspended account opens Account suspended (1.2.6)', (
    tester,
  ) async {
    await openLogin(tester);
    await logIn(tester, 'jdp.acc01@email.com', demoPassword);
    expect(find.byType(AccountSuspendedView), findsOneWidget);
  });

  final Map<String, (String, Finder)> homes = {
    'gabrielle.lim@gmail.com': (
      AppRoutes.reportingUserDashboard,
      find.byType(ReportingUserDashboardView),
    ),
    'm.santos@itraceph.gov.ph': (
      AppRoutes.adminDashboard,
      find.byType(AdminDashboardView),
    ),
  };
  homes.forEach((email, home) {
    testWidgets('$email opens its Slot 4 home', (tester) async {
      await openLogin(tester);
      // Email case and spaces do not matter.
      await logIn(tester, '  ${email.toUpperCase()} ', demoPassword);
      final Finder title = home.$2;
      expect(title, findsWidgets);
      expect(
        ModalRoute.of(tester.element(title.first))!.settings.name,
        home.$1,
      );
    });
  });

  testWidgets('The Authorized Officer opens the personnel dashboard', (
    tester,
  ) async {
    final PersonnelSession session = PersonnelSession();
    addTearDown(session.dispose);
    await openLogin(tester, session: session);
    await logIn(tester, 'j.reyes@email.com', demoPassword);
    expect(find.byType(PersonnelDashboardView), findsOneWidget);
    expect(session.personnelId, demoPersonnelId);
    // The account's own details come with the log in.
    expect(session.profile?.name, 'J. Reyes');
    expect(session.profile?.email, 'j.reyes@email.com');
    expect(session.profile?.role, AccountRole.authorizedOfficer);
    expect(find.text('Officer J. Reyes'), findsWidgets);
    expect(find.text('JR'), findsWidgets);
  });

  testWidgets('Register replaces Log In, so Back returns to Welcome', (
    tester,
  ) async {
    await openLogin(tester);
    await doubleTapAndSettle(tester, find.text('Register'));
    expect(find.byType(RegisterView), findsOneWidget);
    expect(find.byType(LoginView, skipOffstage: false), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(WelcomeView), findsOneWidget);
  });

  testWidgets('Forgot password opens once', (tester) async {
    await openLogin(tester);
    await doubleTapAndSettle(tester, find.text('Forgot password?'));
    expect(find.byType(ForgotPasswordView), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(LoginView), findsOneWidget);
  });

  testWidgets('An expired session shows the warning banner (1.2.4)', (
    tester,
  ) async {
    await openRoutes(tester, [AppRoutes.login], arguments: true);
    expect(
      bannerText(tester),
      'Your session has expired. Please log in again.',
    );
  });

  testWidgets('Done on the keyboard logs in, like the button', (tester) async {
    await openLogin(tester);
    await tester.enterText(
      fieldLabelled('Email address'),
      'gabrielle.lim@gmail.com',
    );
    await tester.enterText(fieldLabelled('Password'), demoPassword);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.byType(ReportingUserDashboardView), findsOneWidget);
  });

  testWidgets('The error banner slides away once the form is fixed', (
    tester,
  ) async {
    await openLogin(tester);
    await logIn(tester, '', '');
    expect(find.byType(FormBanner), findsOneWidget);
    await logIn(tester, 'gabrielle.lim@', demoPassword);
    // A new message replaces the old one: never two at once after it settles.
    expect(find.byType(FormBanner), findsOneWidget);
    expect(errorOf(tester, 'Password'), isNull);
  });

  testWidgets('Show reveals the password and Hide covers it again', (
    tester,
  ) async {
    await openLogin(tester);
    await tester.enterText(fieldLabelled('Password'), 'secret');
    await tester.pump();
    bool obscured() =>
        tester.widget<TextField>(fieldLabelled('Password')).obscureText;
    expect(obscured(), isTrue);
    await tester.tap(find.text('Show'));
    await tester.pump();
    expect(obscured(), isFalse);
    await tester.tap(find.text('Hide'));
    await tester.pump();
    expect(obscured(), isTrue);
  });

  testWidgets('Password editing keeps focus and selection through toggles', (
    tester,
  ) async {
    await openLogin(tester);
    final Finder passwordField = fieldLabelled('Password');
    await tester.enterText(passwordField, 'secret');
    final TextField field = tester.widget<TextField>(passwordField);
    final TextEditingController controller = field.controller!;
    final FocusNode focusNode = field.focusNode!;
    controller.selection = const TextSelection.collapsed(offset: 3);

    await tester.tap(find.text('Show'));
    await tester.pump();
    await tester.pump();
    expect(focusNode.hasFocus, isTrue);
    expect(controller.selection.baseOffset, 3);
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pump();
    expect(controller.text, 'seret');

    await tester.tap(find.text('Hide'));
    await tester.pump();
    await tester.pump();
    expect(focusNode.hasFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pump();
    expect(controller.text, 'sret');
  });

  const Map<String, (Size, double)> screens = {
    'small phone': (Size(320, 568), 1),
    'large text': (Size(390, 844), 2),
  };
  screens.forEach((name, screen) {
    testWidgets('No overflow with all errors: $name', (tester) async {
      await openRoutes(
        tester,
        [AppRoutes.login],
        size: screen.$1,
        textScale: screen.$2,
      );
      await logIn(tester, '', '');
      expect(tester.takeException(), isNull);
    });
  });
}
