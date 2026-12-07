import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/shared/widgets/reporting_bottom_nav.dart';
import 'package:itraceph/slot1_public_access/models/account.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/views/admin/admin_shell.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/views/change_password_view.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/views/personal_information_view.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/views/profile_settings_view.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/views/reporting_guide_view.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/views/widgets/dashboard_parts.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/views/widgets/slot4_page.dart';

import 'slot1_test_helpers.dart';
import 'slot4_fakes.dart';

const AccountProfile gabrielle = AccountProfile(
  name: 'Gabrielle Lim',
  email: 'gabrielle.lim@gmail.com',
  role: AccountRole.reportingUser,
);

/// Browser and tablet windows. Phones are covered by the other Slot 4 tests.
const Map<String, Size> wideWindows = {
  'desktop 1440x900': Size(1440, 900),
  'laptop 1280x720': Size(1280, 720),
  'tablet landscape 1024x768': Size(1024, 768),
  'tablet portrait 768x1024': Size(768, 1024),
};

Future<void> openDashboard(WidgetTester tester, Size size) => openRoutes(
  tester,
  [AppRoutes.welcome, AppRoutes.login, AppRoutes.reportingUserDashboard],
  arguments: gabrielle,
  size: size,
);

Future<void> railTo(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(ReportingRail), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}

Future<void> tapText(WidgetTester tester, String text) async {
  final Finder target = find.text(text).last;
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    useFreshAccounts();
    useSlot4Fakes();
  });

  testWidgets('phones keep the approved layout: bottom bar, no side rail', (
    tester,
  ) async {
    await openDashboard(tester, const Size(390, 844));
    expect(find.byType(ReportingBottomNav), findsOneWidget);
    expect(find.byType(ReportingRail), findsNothing);
  });

  testWidgets('a phone turned sideways keeps the phone layout', (
    tester,
  ) async {
    await openDashboard(tester, const Size(844, 390));
    expect(find.byType(ReportingBottomNav), findsOneWidget);
    expect(find.byType(ReportingRail), findsNothing);
  });

  wideWindows.forEach((name, size) {
    testWidgets('Reporting User screens fit without overflow: $name', (
      tester,
    ) async {
      await openDashboard(tester, size);
      expect(tester.takeException(), isNull);
      expect(find.byType(ReportingRail), findsOneWidget);
      expect(find.byType(ReportingBottomNav), findsNothing);

      // Sections sit side by side where the content is wide enough.
      if (size.width >= 1024) {
        expect(
          tester.getCenter(find.byType(GlanceCounts)).dx,
          greaterThan(tester.getCenter(find.byType(ReportNowCard)).dx),
        );
      }

      await railTo(tester, 'Profile');
      expect(find.byType(ProfileSettingsView), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tapText(tester, 'Personal information');
      expect(find.byType(PersonalInformationView), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      await tapText(tester, 'Change password');
      expect(find.byType(ChangePasswordView), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Questions open as a centered dialog, not a sheet across the window.
      // Change Password belongs to the Profile tab: Back returns to it.
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(ProfileSettingsView), findsOneWidget);
      await tapText(tester, 'Log out');
      expect(find.byType(Dialog), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      expect(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.text('Confirm Logout'),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tapText(tester, 'Cancel');
      expect(find.byType(Dialog), findsNothing);

      await railTo(tester, 'Guide');
      expect(find.byType(ReportingGuideView), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tapText(tester, 'Start the guide');
      expect(tester.takeException(), isNull);

      await railTo(tester, 'Home');
      expect(find.byType(ReportNowCard), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Admin screens fit without overflow: $name', (tester) async {
      await openRoutes(tester, [
        AppRoutes.welcome,
        AppRoutes.login,
        AppRoutes.adminDashboard,
      ], size: size);
      expect(find.byType(AdminRail), findsOneWidget);
      expect(tester.takeException(), isNull);
      for (final String tab in ['Screening', 'Users', 'Officers', 'Account']) {
        await tester.tap(
          find.descendant(of: find.byType(AdminRail), matching: find.text(tab)),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: tab);
      }
      // The page starts at the top of the window, not in its middle.
      expect(
        tester
            .getTopLeft(
              find.descendant(
                of: find.byType(SingleChildScrollView),
                matching: find.text('Account'),
              ).first,
            )
            .dy,
        lessThan(120),
      );
    });
  });
}
