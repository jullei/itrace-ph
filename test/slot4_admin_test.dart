import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/slot1_public_access/views/login_view.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/models/admin_models.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/services/admin_source.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/views/admin/admin_dashboard_view.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/views/admin/admin_parts.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/views/admin/admin_shell.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/views/admin/officer_and_account_views.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/views/admin/second_screening_views.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/views/admin/user_management_views.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/views/session_expired_view.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/views/widgets/profile_parts.dart';

import 'slot1_test_helpers.dart';
import 'slot4_fakes.dart';

/// The test Admin data, with a failure switched on where a test needs it.
class TestAdminSource extends FakeAdminSource {
  Exception? dashboardError;

  @override
  Future<AdminDashboard> dashboard() async {
    final Exception? error = dashboardError;
    if (error != null) throw error;
    return super.dashboard();
  }
}

late TestAdminSource admin;

const Size phone = Size(390, 844);
const Size desktop = Size(1280, 800);

/// Welcome, Log In and the Admin Dashboard, as after the Admin logs in.
Future<void> openAdmin(WidgetTester tester, {Size size = phone}) =>
    openRoutes(tester, [
      AppRoutes.welcome,
      AppRoutes.login,
      AppRoutes.adminDashboard,
    ], size: size);

Future<void> tapText(WidgetTester tester, String text) async {
  final Finder target = find.text(text).last;
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

/// A tab of the bottom bar (phones) or the side rail (wider windows).
Future<void> openTab(WidgetTester tester, String label) async {
  final Finder bar = find.byType(AdminBottomNav).evaluate().isNotEmpty
      ? find.byType(AdminBottomNav)
      : find.byType(AdminRail);
  await tester.tap(find.descendant(of: bar, matching: find.text(label)));
  await tester.pumpAndSettle();
}

Finder countTile(String label, int? value) => find.byWidgetPredicate(
  (w) => w is AdminCountTile && w.label == label && w.value == value,
);

void main() {
  setUp(() {
    useFreshAccounts();
    useSlot4Fakes();
    admin = TestAdminSource();
    adminSource = admin;
  });

  group('Admin Dashboard (4.23–4.25)', () {
    testWidgets('phones: greeting, counts, functions, oldest report and the '
        'bottom bar; no bell', (tester) async {
      await openAdmin(tester);
      expect(find.byType(AdminDashboardView), findsOneWidget);
      expect(find.text('Admin M. Santos'), findsOneWidget);
      expect(countTile('Pending screenings', 2), findsOneWidget);
      expect(countTile('Authorized Officers', 2), findsOneWidget);
      expect(countTile('Active users', 3), findsOneWidget);
      expect(countTile('Suspended users', 1), findsOneWidget);
      expect(find.text('Officer Accounts'), findsOneWidget);
      expect(find.textContaining('ITP-2026-0124'), findsOneWidget);
      expect(find.byType(AdminBottomNav), findsOneWidget);
      expect(find.byType(AdminRail), findsNothing);
      expect(find.byIcon(Icons.notifications_none_rounded), findsNothing);
    });

    testWidgets('browsers and tablets: a side rail instead of the bottom bar', (
      tester,
    ) async {
      await openAdmin(tester, size: desktop);
      expect(find.byType(AdminRail), findsOneWidget);
      expect(find.byType(AdminBottomNav), findsNothing);
      expect(find.text('iTracePH Admin'), findsOneWidget);
      // Account has the officers' Access shield with the lock.
      expect(
        find.descendant(
          of: find.byType(AdminRail),
          matching: find.byType(ImageIcon),
        ),
        findsOneWidget,
      );
    });

    testWidgets('nothing pending (4.24)', (tester) async {
      await openAdmin(tester);
      await tapText(tester, 'Second Screening');
      for (int i = 0; i < 2; i++) {
        await tapText(tester, 'Review');
        await tapText(tester, 'Approve as Verified');
        await tapText(tester, 'Approve as Verified');
        await tapText(tester, 'Back to Second Screening');
      }
      expect(find.text('No pending screenings.'), findsOneWidget);
      await openTab(tester, 'Home');
      expect(countTile('Pending screenings', 0), findsOneWidget);
      expect(find.text('No reports waiting for final review.'), findsOneWidget);
    });

    testWidgets('loading failed hides the counts and offers Retry (4.25)', (
      tester,
    ) async {
      admin.dashboardError = const AdminOffline();
      await openAdmin(tester);
      expect(find.text('Unable to load the dashboard.'), findsOneWidget);
      expect(countTile('Pending screenings', null), findsOneWidget);
      admin.dashboardError = null;
      await tapText(tester, 'Retry');
      expect(countTile('Pending screenings', 2), findsOneWidget);
    });

    testWidgets('an ended session shows Session expired (4.43)', (
      tester,
    ) async {
      admin.dashboardError = const AdminSessionExpired();
      await openAdmin(tester);
      expect(find.byType(SessionExpiredView), findsOneWidget);
      expect(find.text('Admin M. Santos'), findsNothing);
    });
  });

  group('Second Screening (4.26–4.33)', () {
    testWidgets('approve: confirmation, then Report verified', (tester) async {
      await openAdmin(tester);
      await openTab(tester, 'Screening');
      expect(find.byType(SecondScreeningView), findsOneWidget);
      expect(find.text('2 waiting · oldest first'), findsOneWidget);

      // The oldest report is first.
      await tester.tap(find.text('Review').first);
      await tester.pumpAndSettle();
      expect(find.byType(ScreeningDetailsView), findsOneWidget);
      for (final String check in firstScreeningChecks) {
        expect(find.text(check), findsOneWidget);
      }
      expect(
        find.text('Reporting user: Gabrielle Lim · Quezon City'),
        findsOneWidget,
      );

      await tapText(tester, 'Approve as Verified');
      expect(find.text('Approve final verification?'), findsOneWidget);
      await tapText(tester, 'Cancel');
      expect(find.byType(ScreeningDetailsView), findsOneWidget);

      await tapText(tester, 'Approve as Verified');
      await tapText(tester, 'Approve as Verified');
      expect(find.byType(ReportVerifiedView), findsOneWidget);
      expect(find.text('ITP-2026-0124 passed both screenings.'), findsOneWidget);

      await tapText(tester, 'Back to Second Screening');
      expect(find.text('1 waiting · oldest first'), findsOneWidget);
    });

    testWidgets('Return Report needs a reason and a note', (tester) async {
      await openAdmin(tester);
      await openTab(tester, 'Screening');
      await tapText(tester, 'Review');
      await tapText(tester, 'Return to Officer');
      await tapText(tester, 'Return Report');
      expect(find.text('Choose a reason.'), findsOneWidget);
      expect(find.text('Write a note to the officer.'), findsOneWidget);

      await tapText(tester, 'Choose a reason');
      await tapText(tester, "Evidence doesn't support the claim");
      await tester.enterText(
        find.descendant(
          of: find.byType(AdminNoteField),
          matching: find.byType(TextField),
        ),
        'The receipt shows a different amount.',
      );
      await tapText(tester, 'Return Report');
      expect(find.byType(SecondScreeningView), findsOneWidget);
      expect(find.text('1 waiting · oldest first'), findsOneWidget);
    });

    testWidgets('a file that cannot be opened changes nothing (4.30)', (
      tester,
    ) async {
      await openAdmin(tester);
      await openTab(tester, 'Screening');
      await tapText(tester, 'Review');
      await tapText(tester, 'PNG');
      expect(find.text("This file can't be opened"), findsOneWidget);
      expect(find.text('Try Again'), findsOneWidget);
      await tapText(tester, 'Cancel');
      expect(find.byType(ScreeningDetailsView), findsOneWidget);
    });
  });

  group('User Management (4.34–4.38)', () {
    testWidgets('tabs, search, and suspend with a reason', (tester) async {
      await openAdmin(tester);
      await openTab(tester, 'Users');
      expect(find.byType(UserManagementView), findsOneWidget);
      expect(find.text('Active (3)'), findsOneWidget);
      expect(find.text('Suspended (1)'), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, 'ana');
      await tester.pumpAndSettle();
      expect(find.text('Ana Cruz'), findsOneWidget);
      expect(find.text('Gabrielle Lim'), findsNothing);

      await tapText(tester, 'Ana Cruz');
      expect(find.byType(UserDetailsView), findsOneWidget);
      expect(find.text('+63 918 555 0142'), findsOneWidget);

      await tapText(tester, 'Suspend Account');
      await tapText(tester, 'Suspend Account');
      expect(find.text('Choose a reason.'), findsOneWidget);
      await tapText(tester, 'Choose a reason');
      await tapText(tester, otherSuspensionReason);
      await tapText(tester, 'Suspend Account');
      expect(find.text('Add details for this reason.'), findsOneWidget);
      await tapText(tester, otherSuspensionReason);
      await tapText(tester, 'Confirmed dummy account');
      await tapText(tester, 'Suspend Account');
      expect(find.text('Reactivate'), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Suspended (2)'), findsOneWidget);
    });

    testWidgets('Reactivate asks first, then moves the account to Active', (
      tester,
    ) async {
      await openAdmin(tester);
      await openTab(tester, 'Users');
      await tapText(tester, 'Suspended (1)');
      expect(find.text('Juan Dela Paz'), findsOneWidget);
      expect(
        find.text(
          'Suspended users ask for reactivation by emailing '
          'itraceph.support@gmail.com. Check that inbox before you '
          'reactivate an account.',
        ),
        findsOneWidget,
      );
      await tapText(tester, 'Reactivate');
      expect(find.text('Reactivate this account?'), findsOneWidget);
      await tapText(tester, 'Reactivate');
      expect(find.text('Active (4)'), findsOneWidget);
      expect(find.text('Suspended (0)'), findsOneWidget);
    });

    testWidgets('wide windows list accounts in a table', (tester) async {
      await openAdmin(tester, size: desktop);
      await openTab(tester, 'Users');
      expect(find.byType(AdminTable), findsOneWidget);
      expect(find.text('EMAIL'), findsOneWidget);
    });
  });

  group('Officer Accounts (4.39–4.41)', () {
    testWidgets('city filter', (tester) async {
      await openAdmin(tester);
      await openTab(tester, 'Officers');
      expect(find.byType(OfficerAccountsView), findsOneWidget);
      expect(find.text('2 Authorized Officers · NCR'), findsOneWidget);
      await tapText(tester, 'All NCR cities');
      await tapText(tester, 'Makati City');
      expect(find.text('R. Garcia'), findsOneWidget);
      expect(find.text('J. Reyes'), findsNothing);
    });

    testWidgets('Add Officer checks every field and refuses a used email', (
      tester,
    ) async {
      await openAdmin(tester);
      await openTab(tester, 'Officers');
      await tapText(tester, 'Add officer');
      expect(find.byType(AddOfficerView), findsOneWidget);

      await tapText(tester, 'Create Officer Account');
      expect(find.text('Enter the full name.'), findsOneWidget);
      expect(find.text('Enter the official email.'), findsOneWidget);
      expect(
        find.text('Mobile number must be exactly 11 digits.'),
        findsOneWidget,
      );
      expect(find.text('Choose a city within NCR.'), findsOneWidget);

      await tester.enterText(fieldLabelled('Full name'), 'Carla Navarro');
      await tester.enterText(
        fieldLabelled('Official email'),
        'j.reyes@example.com',
      );
      await tester.enterText(fieldLabelled('Mobile number'), '09170000000');
      await tapText(tester, 'Choose a city');
      // Taguig is near the end of the 17 NCR cities: scroll the list to it.
      await tester.scrollUntilVisible(
        find.text('Taguig City'),
        200,
        scrollable: find.descendant(
          of: find.byType(OptionSheet),
          matching: find.byType(Scrollable),
        ),
      );
      await tapText(tester, 'Taguig City');
      await tapText(tester, 'Create Officer Account');
      expect(
        find.text('This email is already registered. Use another email.'),
        findsOneWidget,
      );

      await tester.enterText(
        fieldLabelled('Official email'),
        'c.navarro@example.com',
      );
      await tapText(tester, 'Create Officer Account');
      expect(find.byType(OfficerAccountsView), findsOneWidget);
      expect(find.text('3 Authorized Officers · NCR'), findsOneWidget);
      expect(find.text('Carla Navarro'), findsOneWidget);
    });
  });

  group('Account (4.42)', () {
    testWidgets('read-only access, and Log out asks first', (tester) async {
      await openAdmin(tester);
      await openTab(tester, 'Account');
      expect(find.byType(AdminAccountView), findsOneWidget);
      expect(find.text('Admin M. Santos'), findsOneWidget);
      expect(find.text('Add officers and assign NCR cities'), findsOneWidget);

      await tapText(tester, 'Log out');
      expect(find.text('Log out of iTracePH?'), findsOneWidget);
      await tapText(tester, 'Cancel');
      expect(find.byType(AdminAccountView), findsOneWidget);

      await tapText(tester, 'Log out');
      await tapText(tester, 'Confirm Logout');
      expect(find.byType(LoginView), findsOneWidget);
    });

    for (final (String name, Size size) in [
      ('phones', phone),
      ('browsers', desktop),
    ]) {
      testWidgets('$name: Log out opens Log In, not Session expired', (
        tester,
      ) async {
        await openAdmin(tester, size: size);
        await openTab(tester, 'Account');
        // Signed out, the server answers "not signed in" to the Dashboard,
        // which reloads as Log out closes the Account tab above it.
        admin.dashboardError = const AdminSessionExpired();
        await tapText(tester, 'Log out');
        await tapText(tester, 'Confirm Logout');
        expect(find.byType(LoginView), findsOneWidget);
        expect(find.byType(SessionExpiredView), findsNothing);
      });
    }
  });
}
