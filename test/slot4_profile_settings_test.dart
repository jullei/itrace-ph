import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/shared/widgets/reporting_bottom_nav.dart';
import 'package:itraceph/slot1_public_access/models/account.dart';
import 'package:itraceph/slot1_public_access/models/sample_accounts.dart';
import 'package:itraceph/slot1_public_access/services/account_service.dart';
import 'package:itraceph/slot1_public_access/views/login_view.dart';
import 'package:itraceph/slot1_public_access/views/welcome_view.dart';
import 'package:itraceph/slot1_public_access/views/widgets/otp_code_input.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/models/reporting_profile.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/services/link_opener.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/services/password_change_service.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/services/reporting_dashboard_source.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/services/reporting_profile_source.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/services/signed_in_reporting_user.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/views/change_password_view.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/views/personal_information_view.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/views/profile_settings_view.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/views/reporting_guide_view.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/views/reporting_user_dashboard_view.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/views/session_expired_view.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/views/widgets/profile_parts.dart';

import 'slot1_test_helpers.dart';

/// The demo Reporting User of Figma 4.13.
const AccountProfile gabrielle = AccountProfile(
  name: 'Gabrielle Lim',
  email: 'gabrielle.lim@gmail.com',
  role: AccountRole.reportingUser,
);

/// Links "opened" during a test.
final List<Uri> openedLinks = [];

/// The demo source, with failures switched on where a test needs them.
/// It stays a demo source, so the demo dashboard shows the saved name.
class TestProfileSource extends DemoReportingProfileSource {
  Exception? loadError;
  Exception? saveError;
  Exception? switchError;

  @override
  Future<ReportingProfile> load(AccountProfile? account) async {
    final Exception? error = loadError;
    if (error != null) throw error;
    return super.load(account);
  }

  @override
  Future<ReportingProfile> savePersonalInformation(
    ReportingProfile current,
    PersonalInformation details,
  ) async {
    final Exception? error = saveError;
    if (error != null) throw error;
    return super.savePersonalInformation(current, details);
  }

  @override
  Future<ReportingProfile> setNotifications(
    ReportingProfile current, {
    bool? push,
    bool? email,
  }) async {
    final Exception? error = switchError;
    if (error != null) throw error;
    return super.setNotifications(current, push: push, email: email);
  }
}

late TestProfileSource profiles;

/// Welcome, Log In, the dashboard, then the Profile tab, as after a log in.
Future<void> openProfile(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  await openRoutes(
    tester,
    [AppRoutes.welcome, AppRoutes.login, AppRoutes.reportingUserDashboard],
    arguments: gabrielle,
    size: size,
    textScale: textScale,
  );
  await tester.tap(
    find.descendant(
      of: find.byType(ReportingBottomNav),
      matching: find.text('Profile'),
    ),
  );
  await tester.pumpAndSettle();
  expect(find.byType(ProfileSettingsView), findsOneWidget);
}

Future<void> tapText(WidgetTester tester, String text) async {
  final Finder target = find.text(text).last;
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

bool isEnabled(WidgetTester tester, String label) => tester
    .widget<ButtonStyleButton>(
      find.ancestor(
        of: find.text(label),
        matching: find.bySubtype<ButtonStyleButton>(),
      ),
    )
    .enabled;

bool switchValue(WidgetTester tester, String title) => tester
    .widget<SettingsSwitchRow>(
      find.byWidgetPredicate(
        (widget) => widget is SettingsSwitchRow && widget.title == title,
      ),
    )
    .value;

Finder get codeBox => find.descendant(
  of: find.byType(OtpCodeInput),
  matching: find.byType(TextField),
);

Future<void> typeInto(WidgetTester tester, String label, String text) async {
  final Finder field = fieldLabelled(label);
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  await tester.enterText(field, text);
  await tester.pump();
}

Future<void> saveChanges(WidgetTester tester) => tapText(tester, 'Save changes');

void main() {
  setUp(() {
    useFreshAccounts();
    profiles = TestProfileSource();
    reportingProfileSource = profiles;
    passwordChangeService = DemoPasswordChangeService();
    reportingDashboardSource = DemoReportingDashboardSource();
    SignedInReportingUser.current = null;
    openedLinks.clear();
    linkOpener = (link) async {
      openedLinks.add(link);
      return true;
    };
  });
  tearDown(() {
    reportingProfileSource = DemoReportingProfileSource();
    passwordChangeService = DemoPasswordChangeService();
    SignedInReportingUser.current = null;
  });

  group('Figma 4.13 Profile & Settings', () {
    testWidgets('Shows the account, preferences, help and Log out', (
      tester,
    ) async {
      await openProfile(tester);
      for (final String text in [
        'Profile & Settings',
        'GL',
        'Gabrielle Lim',
        'gabrielle.lim@gmail.com',
        'Reporting User',
        'ACCOUNT',
        'Personal information',
        'Email',
        'Verified',
        'Change password',
        'NOTIFICATION PREFERENCES',
        'Push notifications',
        'Email notifications',
        'Status updates always appear in your in-app Notifications, even '
            'with these off.',
        'HELP & ACCOUNT CONCERNS',
        'Reporting guide',
        'Contact support',
        'itraceph.support@gmail.com',
        'To delete or suspend your account, contact the Admin through the '
            'support email.',
        'Log out',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      final ReportingBottomNav nav = tester.widget(
        find.byType(ReportingBottomNav),
      );
      expect(nav.selectedTab, ReportingTab.profile);
      // The choices made at registration (the sample: push on, email off).
      expect(switchValue(tester, 'Push notifications'), isTrue);
      expect(switchValue(tester, 'Email notifications'), isFalse);
      // The role cannot be changed, and there is no delete or suspend.
      expect(find.textContaining('Delete account'), findsNothing);
    });

    testWidgets('A switch is saved right away and kept', (tester) async {
      await openProfile(tester);
      await tapText(tester, 'Email notifications');
      expect(switchValue(tester, 'Email notifications'), isTrue);
      expect(
        profiles.savedProfile(gabrielle.email)?.emailNotifications,
        isTrue,
      );
      await tapText(tester, 'Push notifications');
      expect(switchValue(tester, 'Push notifications'), isFalse);

      // Home, then Profile again: read again, still the same.
      await tapText(tester, 'Home');
      await tapText(tester, 'Profile');
      expect(switchValue(tester, 'Email notifications'), isTrue);
      expect(switchValue(tester, 'Push notifications'), isFalse);
    });

    testWidgets('A switch that cannot be saved goes back, with a message', (
      tester,
    ) async {
      await openProfile(tester);
      profiles.switchError = const ProfileOffline();
      await tapText(tester, 'Push notifications');
      expect(switchValue(tester, 'Push notifications'), isTrue);
      expect(find.text(connectionProblemMessage), findsOneWidget);
    });

    testWidgets('Loading fails: the message and Retry', (tester) async {
      profiles.loadError = const ProfileOffline();
      await openProfile(tester);
      expect(find.text(connectionProblemMessage), findsOneWidget);
      expect(find.text('Gabrielle Lim'), findsNothing);
      profiles.loadError = null;
      await tapText(tester, 'Retry');
      expect(find.text('Gabrielle Lim'), findsOneWidget);
    });

    testWidgets('Reporting guide opens the Guide tab', (tester) async {
      await openProfile(tester);
      await tapText(tester, 'Reporting guide');
      expect(find.byType(ReportingGuideView), findsOneWidget);
      final ReportingBottomNav nav = tester.widget(
        find.byType(ReportingBottomNav),
      );
      expect(nav.selectedTab, ReportingTab.guide);
    });

    testWidgets('Contact support opens the mail app with the address', (
      tester,
    ) async {
      await openProfile(tester);
      await tapText(tester, 'Contact support');
      expect(openedLinks, [Uri.parse('mailto:itraceph.support@gmail.com')]);
    });
  });

  group('Figma 4.22 Log out', () {
    testWidgets('Cancel stays; Log Out opens Welcome and closes the account', (
      tester,
    ) async {
      await openProfile(tester);
      expect(SignedInReportingUser.current?.email, gabrielle.email);
      await tapText(tester, 'Log out');
      for (final String text in [
        'Log out?',
        'You will return to the Welcome screen. Your reports stay saved to '
            'your account.',
        'Log Out',
        'Cancel',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      await tapText(tester, 'Cancel');
      expect(find.byType(ConfirmSheet), findsNothing);
      expect(find.byType(ProfileSettingsView), findsOneWidget);

      await tapText(tester, 'Log out');
      await tapText(tester, 'Log Out');
      expect(find.byType(WelcomeView), findsOneWidget);
      expect(find.byType(ProfileSettingsView), findsNothing);
      expect(SignedInReportingUser.current, isNull);
      // Back cannot reopen the account's screens.
      final NavigatorState navigator = tester.state(find.byType(Navigator));
      expect(navigator.canPop(), isFalse);
    });
  });

  group('Figma 4.14–4.17 Personal Information', () {
    testWidgets('4.14 the details; email and mobile locked; Save waits', (
      tester,
    ) async {
      await openProfile(tester);
      await tapText(tester, 'Personal information');
      expect(find.byType(PersonalInformationView), findsOneWidget);
      for (final String text in [
        'Personal Information',
        'Your profile photo shows your initials.',
        'GL',
        'Gabrielle',
        'Lim',
        'Quezon City',
        "Changing your city doesn't move reports you already filed.",
        '10 / 14 / 1990',
        'Female',
        'Contact details',
        'Email address',
        'gabrielle.lim@gmail.com',
        'Mobile number',
        '+63 917 123 4567',
        "Email and mobile can't be changed in the app. To update them, "
            'contact the Admin through the support email.',
        'itraceph.support@gmail.com',
        'Save changes',
      ]) {
        expect(find.text(text), findsWidgets, reason: text);
      }
      // Email and mobile are not text boxes.
      expect(fieldLabelled('Email address'), findsNothing);
      expect(fieldLabelled('Mobile number'), findsNothing);
      expect(isEnabled(tester, 'Save changes'), isFalse);

      await typeInto(tester, 'First name', 'Gabby');
      expect(isEnabled(tester, 'Save changes'), isTrue);
      // Typing it back as it was: nothing to save again.
      await typeInto(tester, 'First name', 'Gabrielle');
      expect(isEnabled(tester, 'Save changes'), isFalse);
    });

    testWidgets('4.15 the registration rules and messages; edits are kept', (
      tester,
    ) async {
      await openProfile(tester);
      await tapText(tester, 'Personal information');
      await typeInto(tester, 'Surname', '');
      await typeInto(tester, 'First name', 'Gabby2');
      await typeInto(tester, 'Middle name (optional)', 'Santos');
      await saveChanges(tester);

      expect(errorOf(tester, 'Surname'), 'Enter your surname.');
      expect(errorOf(tester, 'First name'), 'Use letters only.');
      expect(errorOf(tester, 'Middle name (optional)'), isNull);
      // Nothing was saved, and every edit is still there.
      expect(profiles.savedProfile(gabrielle.email), isNull);
      expect(find.byType(PersonalInformationView), findsOneWidget);
      expect(find.text('Gabby2'), findsOneWidget);
      expect(find.text('Santos'), findsOneWidget);

      final DateTime now = DateTime.now();
      final String tooYoung =
          '01 / 01 / ${now.year - 10}'; // 10 years old
      await typeInto(tester, 'First name', 'Gabby');
      await typeInto(tester, 'Surname', 'Lim');
      await typeInto(tester, 'Birthdate', tooYoung);
      await saveChanges(tester);
      expect(
        errorOf(tester, 'Birthdate'),
        'You must be at least 18 years old to register.',
      );
      await typeInto(tester, 'Birthdate', '02 / 30 / 1990');
      await saveChanges(tester);
      expect(errorOf(tester, 'Birthdate'), 'Ensure birthdate is valid.');
      await typeInto(tester, 'Birthdate', '01 / 01 / ${now.year + 1}');
      await saveChanges(tester);
      expect(errorOf(tester, 'Birthdate'), 'Birthdate can’t be in the future.');
      expect(profiles.savedProfile(gabrielle.email), isNull);
    });

    testWidgets('4.17 a save returns with the message; the name shows at once '
        'here and on the dashboard', (tester) async {
      await openProfile(tester);
      await tapText(tester, 'Personal information');
      await typeInto(tester, 'First name', 'Andrea');
      await typeInto(tester, 'Surname', 'Cruz');
      final Finder cityField = fieldLabelled('City / Municipality (within NCR)');
      await tester.ensureVisible(cityField);
      await tester.pumpAndSettle();
      await tester.tap(cityField);
      await tester.pumpAndSettle();
      await tapText(tester, 'Makati City');
      await saveChanges(tester);

      expect(find.byType(ProfileSettingsView), findsOneWidget);
      expect(find.text('Your changes were saved.'), findsOneWidget);
      expect(find.text('Andrea Cruz'), findsOneWidget);
      expect(find.text('AC'), findsOneWidget);
      final PersonalInformation saved = profiles
          .savedProfile(gabrielle.email)!
          .details;
      expect(saved.city, 'Makati City');
      expect(saved.birthdate, DateTime(1990, 10, 14));

      await tapText(tester, 'Home');
      expect(find.byType(ReportingUserDashboardView), findsOneWidget);
      expect(find.text('Andrea'), findsOneWidget);
      expect(find.text('AC'), findsOneWidget);
    });

    testWidgets('4.16 leaving with unsaved changes asks first', (tester) async {
      await openProfile(tester);
      await tapText(tester, 'Personal information');

      // Nothing changed: Back leaves at once.
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(ProfileSettingsView), findsOneWidget);

      await tapText(tester, 'Personal information');
      await typeInto(tester, 'First name', 'Gabby');
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);
      expect(
        find.text("Your edits to Personal Information won't be saved."),
        findsOneWidget,
      );
      await tapText(tester, 'Keep Editing');
      expect(find.byType(PersonalInformationView), findsOneWidget);
      expect(find.text('Gabby'), findsOneWidget);

      // The phone's Back asks too.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tapText(tester, 'Discard');
      expect(find.byType(ProfileSettingsView), findsOneWidget);
      expect(find.text('Gabrielle Lim'), findsOneWidget);
      expect(profiles.savedProfile(gabrielle.email), isNull);
    });

    testWidgets('A save that cannot reach the server keeps the edits', (
      tester,
    ) async {
      await openProfile(tester);
      await tapText(tester, 'Personal information');
      await typeInto(tester, 'First name', 'Gabby');
      profiles.saveError = const ProfileOffline();
      await saveChanges(tester);
      expect(find.byType(PersonalInformationView), findsOneWidget);
      expect(find.text(connectionProblemMessage), findsOneWidget);
      expect(find.text('Gabby'), findsOneWidget);
    });
  });

  group('Figma 4.18 Session expired', () {
    testWidgets('The form closes, nothing is kept, Log in again opens Log In', (
      tester,
    ) async {
      await openProfile(tester);
      await tapText(tester, 'Personal information');
      await typeInto(tester, 'First name', 'Gabby');
      profiles.saveError = const ProfileSessionExpired();
      await saveChanges(tester);

      expect(find.byType(SessionExpiredView), findsOneWidget);
      expect(find.byType(PersonalInformationView), findsNothing);
      expect(find.text('Gabby'), findsNothing);
      for (final String text in [
        'Session expired',
        'Your session has expired. Please log in again. '
            "Changes you didn't save were not kept.",
        'Log in again',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(SignedInReportingUser.current, isNull);

      await tapText(tester, 'Log in again');
      expect(find.byType(LoginView), findsOneWidget);
      // Back from Log In goes to Welcome, never to the account.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(WelcomeView), findsOneWidget);
    });

    testWidgets('A switch saved after the session ended does the same', (
      tester,
    ) async {
      await openProfile(tester);
      profiles.switchError = const ProfileSessionExpired();
      await tapText(tester, 'Email notifications');
      expect(find.byType(SessionExpiredView), findsOneWidget);
      expect(find.byType(ProfileSettingsView), findsNothing);
    });
  });

  group('Figma 4.19–4.21 Change Password', () {
    Future<void> openChangePassword(WidgetTester tester) async {
      await openProfile(tester);
      await tapText(tester, 'Change password');
      expect(find.byType(ChangePasswordView), findsOneWidget);
    }

    Future<void> verify(WidgetTester tester, String code) async {
      await tester.enterText(codeBox, code);
      await tester.pump();
      await tapText(tester, 'Verify');
    }

    Future<void> update(WidgetTester tester, String first, String second) async {
      await typeInto(tester, 'New password', first);
      await typeInto(tester, 'Confirm new password', second);
      await tapText(tester, 'Update password');
    }

    testWidgets('4.19 the code: masked email, countdown, wrong code', (
      tester,
    ) async {
      await openChangePassword(tester);
      for (final String text in [
        'Change Password',
        'Enter the 6-digit code',
        'We sent a code to ga••••••.lim@gmail.com.\nIt expires in 5 minutes.',
        'Verify',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      // The one-minute wait before a new code (00:59 once a second passed).
      expect(
        find.textContaining(RegExp(r"^Didn't get it\? Resend code in 0[01]:")),
        findsOneWidget,
      );
      expect(find.text('Resend code'), findsNothing);
      // Verify waits for all 6 digits.
      await tester.enterText(codeBox, '4821');
      await tester.pump();
      expect(isEnabled(tester, 'Verify'), isFalse);

      await verify(tester, '654321');
      expect(
        find.text('Incorrect code. Check the code we sent and try again.'),
        findsOneWidget,
      );
      expect(find.text('Create a new password'), findsNothing);

      // A new code can be asked for once the minute is over.
      await tester.pump(const Duration(seconds: 61));
      expect(find.text('Resend code'), findsOneWidget);
      await tapText(tester, 'Resend code');
      expect(
        find.text(
          'A new code was sent to ga••••••.lim@gmail.com. The earlier code '
          'is no longer valid.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('4.20, 4.21 a new password; the user stays logged in', (
      tester,
    ) async {
      await openChangePassword(tester);
      await verify(tester, demoVerificationCode);
      for (final String text in [
        'Create a new password',
        "Use a password you haven't used for iTracePH before.",
        'New password',
        'Confirm new password',
        'At least 8 characters',
        'At least one number',
        'At least one special character',
        'Update password',
      ]) {
        expect(find.text(text), findsWidgets, reason: text);
      }
      expect(isEnabled(tester, 'Update password'), isFalse);
      await typeInto(tester, 'New password', 'Fresh2027');
      await typeInto(tester, 'Confirm new password', 'Fresh2027');
      // One rule is not met yet.
      expect(isEnabled(tester, 'Update password'), isFalse);

      // The demo account's current password was used before.
      await update(tester, demoPassword, demoPassword);
      expect(
        errorOf(tester, 'New password'),
        "Use a password you haven't used for iTracePH before.",
      );
      await update(tester, 'Fresh#2027', 'Fresh#2028');
      expect(
        errorOf(tester, 'Confirm new password'),
        "Passwords don't match. Re-enter the same password.",
      );
      await update(tester, 'Fresh#2027', 'Fresh#2027');

      for (final String text in [
        'Password updated',
        "You're still logged in. Use your new password the next time you "
            'log in.',
        'Back to Profile',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      await tapText(tester, 'Back to Profile');
      expect(find.byType(ProfileSettingsView), findsOneWidget);
      // Still logged in: the account is still here.
      expect(SignedInReportingUser.current?.email, gabrielle.email);
      // The next log in uses the new password.
      expect(
        await accountService.logIn(gabrielle.email, 'Fresh#2027'),
        isA<LogInSucceeded>(),
      );
    });
  });

  group('Layout', () {
    const Map<String, (Size, double)> screens = {
      '320x568': (Size(320, 568), 1),
      '390x844 at 2x text': (Size(390, 844), 2),
      'landscape': (Size(844, 390), 1),
    };
    screens.forEach((name, layout) {
      testWidgets('No overflow on every screen: $name', (tester) async {
        await openProfile(tester, size: layout.$1, textScale: layout.$2);
        expect(tester.takeException(), isNull);
        await tapText(tester, 'Log out');
        expect(tester.takeException(), isNull);
        await tapText(tester, 'Cancel');

        await tapText(tester, 'Personal information');
        expect(tester.takeException(), isNull);
        await typeInto(tester, 'Surname', '');
        await typeInto(tester, 'Birthdate', '02 / 30 / 1990');
        await saveChanges(tester);
        expect(tester.takeException(), isNull);
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tapText(tester, 'Discard');

        await tapText(tester, 'Change password');
        expect(tester.takeException(), isNull);
        await tester.enterText(codeBox, demoVerificationCode);
        await tester.pump();
        await tapText(tester, 'Verify');
        expect(tester.takeException(), isNull);
        await typeInto(tester, 'New password', 'Fresh#2027');
        await typeInto(tester, 'Confirm new password', 'Fresh#2027');
        await tapText(tester, 'Update password');
        expect(tester.takeException(), isNull);
      });
    });

    testWidgets('Session expired fits small screens with large text', (
      tester,
    ) async {
      await openRoutes(
        tester,
        [AppRoutes.welcome, AppRoutes.sessionExpired],
        size: const Size(320, 568),
        textScale: 2,
      );
      expect(find.byType(SessionExpiredView), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
