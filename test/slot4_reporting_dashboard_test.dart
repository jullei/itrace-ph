import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_router.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/app/app_theme.dart';
import 'package:itraceph/shared/models/report_form_request.dart';
import 'package:itraceph/shared/models/report_status.dart';
import 'package:itraceph/shared/widgets/reporting_bottom_nav.dart';
import 'package:itraceph/slot1_public_access/models/account.dart';
import 'package:itraceph/slot1_public_access/views/explore_view.dart';
import 'package:itraceph/slot1_public_access/views/widgets/public_bottom_nav.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/models/reporting_dashboard.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/services/reporting_dashboard_source.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/views/profile_settings_view.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/views/reporting_guide_view.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/views/reporting_user_dashboard_view.dart';

import 'slot1_test_helpers.dart';

/// The demo Reporting User of Figma 4.1.
const AccountProfile gabrielle = AccountProfile(
  name: 'Gabrielle Lim',
  email: 'gabrielle.lim@gmail.com',
  role: AccountRole.reportingUser,
);

/// A Reporting User with no reports yet (Figma 4.2).
const AccountProfile newUser = AccountProfile(
  name: 'Rafael Dizon',
  email: 'rafael.dizon@example.com',
  role: AccountRole.reportingUser,
);

/// Answers with [result], or fails like a lost connection when it is null.
class FakeDashboardSource implements ReportingDashboardSource {
  FakeDashboardSource(this.result);

  ReportingDashboard? result;
  int loads = 0;

  @override
  Future<ReportingDashboard> load(AccountProfile? profile) async {
    loads++;
    final ReportingDashboard? answer = result;
    if (answer == null) throw Exception('No internet');
    return answer;
  }
}

/// Welcome, Log In and the dashboard, as after a log in.
Future<void> openDashboard(
  WidgetTester tester, {
  AccountProfile profile = gabrielle,
  Size size = const Size(390, 844),
  double textScale = 1,
}) => openRoutes(
  tester,
  [AppRoutes.welcome, AppRoutes.login, AppRoutes.reportingUserDashboard],
  arguments: profile,
  size: size,
  textScale: textScale,
);

/// The dashboard as in [openDashboard], with a stand-in page in place of
/// Slot 3's Status Timeline. The stand-in keeps the route's name and
/// arguments, so [topRoute] still shows which report Slot 4 opened.
///
/// Slot 3's own header ("ITP-2026-0118" next to "Needs More Information")
/// is wider than the test font allows at any window size. That screen
/// belongs to Slot 3 and is reported to its owner.
Future<void> openDashboardWithStandInTimeline(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  Route<dynamic> route(RouteSettings settings) =>
      settings.name == AppRoutes.reportTimeline
      ? MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const Scaffold(body: Text('Status Timeline')),
        )
      : AppRouter.onGenerateRoute(settings);

  const List<String> routes = [
    AppRoutes.welcome,
    AppRoutes.login,
    AppRoutes.reportingUserDashboard,
  ];
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      onGenerateRoute: route,
      onGenerateInitialRoutes: (_) => [
        for (int i = 0; i < routes.length; i++)
          route(
            RouteSettings(
              name: routes[i],
              arguments: i == routes.length - 1 ? gabrielle : null,
            ),
          ),
      ],
    ),
  );
  await tester.pumpAndSettle();
}

/// The name of the page on top and what it was opened with, whichever
/// screen it shows (another slot's screen or a placeholder).
(String?, Object?) topRoute(WidgetTester tester) {
  Route<dynamic>? top;
  tester.state<NavigatorState>(find.byType(Navigator).first).popUntil((route) {
    top = route;
    return true;
  });
  return (top?.settings.name, top?.settings.arguments);
}

Future<void> tapText(WidgetTester tester, String text) async {
  final Finder target = find.text(text).last;
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

ReportingDashboard dashboard({
  int unread = 0,
  List<ActionNeededReport> actionNeeded = const [],
}) => ReportingDashboard(
  firstName: 'Ana',
  surname: 'Cruz',
  total: 3,
  needsMoreInformation: actionNeeded.length,
  unreadNotifications: unread,
  actionNeeded: actionNeeded,
  recent: RecentReport(
    reportId: 'r-1',
    title: 'Fake online seller',
    referenceNo: 'ITP-2026-0007',
    updatedAt: DateTime(2026, 12, 3),
    status: ReportStatus.underReview,
    category: 'Online shopping scam',
  ),
);

void main() {
  setUp(useFreshAccounts);
  tearDown(() => reportingDashboardSource = DemoReportingDashboardSource());

  group('Figma 4.1 returning user', () {
    testWidgets('Shows the greeting, counts, banner, draft and recent report', (
      tester,
    ) async {
      await openDashboard(tester);
      for (final text in [
        'Hello,',
        'Gabrielle',
        'GL',
        'Report Now',
        'Been scammed or saw a crime?\nReport it safely.',
        'Officers in your city will review it.',
        'Action needed',
        'ITP-2026-0118 · respond within 2 days',
        'My reports at a glance',
        '5',
        'Total',
        'Needs More\nInformation',
        'Resolved',
        'Continue your draft',
        'Online shopping scam · saved Nov 21',
        'What would you like to do?',
        'Submit Incident Report',
        'Opens the report form',
        'View & Track\nReports',
        'Reporting\nGuide',
        'Profile &\nSettings',
        'Explore',
        'Recent activity',
        'See all',
        'GCash phishing link',
        'ITP-2026-0118 · Updated Nov 26',
        'Needs More Information',
      ]) {
        expect(find.text(text), findsWidgets, reason: text);
      }
      // The bell shows the one unread notification.
      expect(find.text('1'), findsWidgets);
      expect(find.bySemanticsLabel('Notifications, 1 unread'), findsOneWidget);
      // Log out is not on the dashboard (Final Paper 2.3.4.1).
      expect(find.text('Log out'), findsNothing);
      expect(find.text('Log Out'), findsNothing);
    });

    testWidgets('The bottom navigation is Home, My Reports, Guide, Profile', (
      tester,
    ) async {
      await openDashboard(tester);
      final ReportingBottomNav nav = tester.widget(
        find.byType(ReportingBottomNav),
      );
      expect(nav.selectedTab, ReportingTab.home);
      for (final label in ['Home', 'My Reports', 'Guide', 'Profile']) {
        expect(
          find.descendant(
            of: find.byType(ReportingBottomNav),
            matching: find.text(label),
          ),
          findsOneWidget,
          reason: label,
        );
      }
    });
  });

  group('Figma 4.2 new user', () {
    testWidgets('All counts 0, no banner or draft, Start a Report', (
      tester,
    ) async {
      await openDashboard(tester, profile: newUser);
      expect(find.text('Rafael'), findsOneWidget);
      expect(find.text('RD'), findsOneWidget);
      expect(find.text('0'), findsNWidgets(3));
      expect(find.text('Action needed'), findsNothing);
      expect(find.text('Continue your draft'), findsNothing);
      expect(find.text('No reports yet'), findsOneWidget);
      expect(find.text('Reports you file will show up here.'), findsOneWidget);
      expect(find.text('See all'), findsNothing);
      expect(find.bySemanticsLabel('Notifications'), findsOneWidget);

      await tapText(tester, 'Start a Report');
      expect(topRoute(tester), (AppRoutes.reportForm, null));
    });
  });

  group('Figma 4.3 loading failed', () {
    testWidgets('Counts stay hidden until the data loads; Retry loads them', (
      tester,
    ) async {
      final FakeDashboardSource source = FakeDashboardSource(null);
      reportingDashboardSource = source;
      await openDashboard(tester);

      expect(find.text('Unable to load your reports.'), findsOneWidget);
      expect(find.text('Check your connection and try again.'), findsOneWidget);
      expect(find.text('0'), findsNothing);
      expect(find.bySemanticsLabel('Total: not loaded'), findsOneWidget);
      expect(find.text('What would you like to do?'), findsNothing);
      // The greeting still uses the name from the log in.
      expect(find.text('Gabrielle'), findsOneWidget);

      source.result = dashboard();
      await tapText(tester, 'Retry');
      expect(find.text('Unable to load your reports.'), findsNothing);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('Ana'), findsOneWidget);
      expect(find.text('Fake online seller'), findsOneWidget);
      expect(find.text('Under Review'), findsOneWidget);
    });
  });

  group('Opening the reporting functions', () {
    testWidgets('Report Now, the shortcut and the draft open the form', (
      tester,
    ) async {
      await openDashboard(tester);
      await tapText(tester, 'Report Now');
      expect(topRoute(tester), (AppRoutes.reportForm, null));
      await back(tester);

      await tapText(tester, 'Submit Incident Report');
      expect(topRoute(tester), (AppRoutes.reportForm, null));
      await back(tester);

      await tapText(tester, 'Continue your draft');
      expect(topRoute(tester), (
        AppRoutes.reportForm,
        const ReportFormRequest(draftId: 'sample-draft-1'),
      ));
    });

    testWidgets('Action needed and Recent activity open the Status Timeline', (
      tester,
    ) async {
      await openDashboardWithStandInTimeline(tester);
      await tapText(tester, 'Action needed');
      expect(topRoute(tester), (
        AppRoutes.reportTimeline,
        'sample-report-0118',
      ));
      await back(tester);

      await tapText(tester, 'GCash phishing link');
      expect(topRoute(tester), (
        AppRoutes.reportTimeline,
        'sample-report-0118',
      ));
    });

    testWidgets('More than one report needing action opens My Reports', (
      tester,
    ) async {
      reportingDashboardSource = FakeDashboardSource(
        dashboard(
          actionNeeded: const [
            ActionNeededReport(reportId: 'a', referenceNo: 'ITP-2026-0001'),
            ActionNeededReport(reportId: 'b', referenceNo: 'ITP-2026-0002'),
          ],
        ),
      );
      await openDashboard(tester);
      expect(find.text('2 reports need more information'), findsOneWidget);
      await tapText(tester, 'Action needed');
      expect(topRoute(tester).$1, AppRoutes.myReports);
    });

    testWidgets('The bell opens the notifications; "99+" above 99', (
      tester,
    ) async {
      reportingDashboardSource = FakeDashboardSource(dashboard(unread: 150));
      await openDashboard(tester);
      expect(find.text('99+'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Notifications, 99+ unread'));
      await tester.pumpAndSettle();
      expect(topRoute(tester).$1, AppRoutes.reporterNotifications);
    });

    testWidgets('Shortcuts and See all open their screens', (tester) async {
      await openDashboard(tester);
      final Map<String, String> shortcuts = {
        'View & Track\nReports': AppRoutes.myReports,
        'See all': AppRoutes.myReports,
      };
      for (final entry in shortcuts.entries) {
        await tapText(tester, entry.key);
        expect(topRoute(tester).$1, entry.value, reason: entry.key);
        await back(tester);
        expect(find.byType(ReportingUserDashboardView), findsOneWidget);
      }

      await tapText(tester, 'Reporting\nGuide');
      expect(find.byType(ReportingGuideView), findsOneWidget);
      await back(tester);
      expect(find.byType(ReportingUserDashboardView), findsOneWidget);

      await tapText(tester, 'Profile &\nSettings');
      expect(find.byType(ProfileSettingsView), findsOneWidget);
      await back(tester);
      expect(find.byType(ReportingUserDashboardView), findsOneWidget);
    });

    testWidgets('Explore opens the public content with Back, no guest tabs', (
      tester,
    ) async {
      await openDashboard(tester);
      await tapText(tester, 'Explore');
      expect(find.byType(ExploreView), findsOneWidget);
      expect(find.byType(PublicBottomNav), findsNothing);
      expect(find.byTooltip('Back'), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(ReportingUserDashboardView), findsOneWidget);
    });
  });

  group('Tabs', () {
    testWidgets('Tabs replace each other above the dashboard; Back returns', (
      tester,
    ) async {
      await openDashboard(tester);
      await tapText(tester, 'Guide');
      expect(find.byType(ReportingGuideView), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(ReportingUserDashboardView), findsOneWidget);

      await tapText(tester, 'My Reports');
      expect(topRoute(tester).$1, AppRoutes.myReports);
      await back(tester);
      // The dashboard is still underneath, once.
      expect(find.byType(ReportingUserDashboardView), findsOneWidget);
    });

    testWidgets('The counts are read again when the dashboard shows again', (
      tester,
    ) async {
      final FakeDashboardSource source = FakeDashboardSource(dashboard());
      reportingDashboardSource = source;
      await openDashboard(tester);
      expect(source.loads, 1);
      expect(find.text('3'), findsOneWidget);

      source.result = ReportingDashboard(
        firstName: 'Ana',
        surname: 'Cruz',
        total: 4,
        recent: dashboard().recent,
      );
      await tapText(tester, 'View & Track\nReports');
      await back(tester);
      expect(source.loads, greaterThan(1));
      expect(find.text('4'), findsOneWidget);
    });
  });

  group('Layout', () {
    const Map<String, (Size, double)> screens = {
      '390x844': (Size(390, 844), 1),
      '320x568': (Size(320, 568), 1),
      '390x844 at 2x text': (Size(390, 844), 2),
      'landscape': (Size(844, 390), 1),
    };
    screens.forEach((name, layout) {
      testWidgets('No overflow: $name', (tester) async {
        await openDashboard(tester, size: layout.$1, textScale: layout.$2);
        expect(tester.takeException(), isNull);
        await tester.drag(
          find.byType(Scrollable).first,
          const Offset(0, -4000),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    });
  });
}
