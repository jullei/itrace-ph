import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_router.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/app/app_theme.dart';
import 'package:itraceph/shared/models/report_status.dart';
import 'package:itraceph/shared/widgets/personnel_bottom_nav.dart';
import 'package:itraceph/shared/widgets/status_pill.dart';
import 'package:itraceph/slot1_public_access/views/personnel_login_view.dart';
import 'package:itraceph/slot5_incident_management/views/personnel_dashboard_view.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/function_row.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/officer_greeting.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/report_card.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/stat_tile.dart';

final Finder bell = find.descendant(
  of: find.byType(OfficerGreeting),
  matching: find.byType(InkResponse),
);

Finder inNav(String label) => find.descendant(
  of: find.byType(PersonnelBottomNav),
  matching: find.text(label),
);

/// Opens the dashboard the way a user does: from the login.
Future<void> openDashboard(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      onGenerateRoute: AppRouter.onGenerateRoute,
      onGenerateInitialRoutes: (_) => [
        AppRouter.onGenerateRoute(
          const RouteSettings(name: AppRoutes.authorizedPersonnelLogin),
        ),
      ],
    ),
  );
  await tester.pumpAndSettle();

  final Finder logIn = find.widgetWithText(FilledButton, 'Log in');
  await tester.ensureVisible(logIn);
  await tester.pumpAndSettle();
  await tester.tap(logIn);
  await tester.tap(logIn, warnIfMissed: false);
  await tester.pumpAndSettle();
  expect(find.byType(PersonnelDashboardView), findsOneWidget);
}

Future<void> show(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Opens once from the login, and back returns there', (
    tester,
  ) async {
    await openDashboard(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(PersonnelLoginView), findsOneWidget);
    expect(
      find.byType(PersonnelDashboardView, skipOffstage: false),
      findsNothing,
    );
  });

  testWidgets('Shows the greeting and headings from Figma', (tester) async {
    await openDashboard(tester);
    for (final text in [
      'JR',
      'Good morning,',
      'Officer J. Reyes',
      'Authorized Personnel',
      'Administrative functions',
      'Latest submitted',
      'See all',
    ]) {
      expect(find.text(text), findsOneWidget);
    }
  });

  testWidgets('Shows the fixed counts from Figma, in order', (tester) async {
    await openDashboard(tester);
    expect(
      [
        for (final tile in tester.widgetList<StatTile>(find.byType(StatTile)))
          (tile.statusCount.label, tile.statusCount.count),
      ],
      [
        ('New reports', 2),
        ('Needs information', 2),
        ('Under review', 1),
        ('Verified', 5),
        ('Resolved', 1),
        ('Rejected', 1),
      ],
    );
  });

  testWidgets('Shows the functions from Figma, in order', (tester) async {
    await openDashboard(tester);
    expect(
      [
        for (final row in tester.widgetList<FunctionRow>(
          find.byType(FunctionRow),
        ))
          (row.title, row.description),
      ],
      [
        ('View & Review Reports', 'Verify or flag submitted reports'),
        ('Manage Incident Records', 'Categorize, assign and update status'),
        ('Identify Related Incidents', 'Find and link similar reports'),
        ('Manage Evidence & Access', 'Set evidence and personnel permissions'),
      ],
    );
  });

  /// Exact text of each card from Figma, including below the fold.
  const List<List<String>> cards = [
    [
      'New',
      'ITP-2026-0124',
      'Online selling scam',
      'Online selling scam · Nov 21, 2026 · Gabrielle Lim',
      'Paid ₱4,800 via e-wallet for a pre-loved camera. Seller blocked me '
          'right after payment and stopped replying.',
      '4 files · Priority: High',
      'Review Report',
    ],
    [
      'Needs information',
      'ITP-2026-0123',
      'Phishing link',
      'Phishing · Nov 20, 2026 · Marco Dela Cruz',
      'Received an SMS saying my bank account was locked and clicked the '
          'link. Entered my login details.',
      '2 files',
      'Review Report',
    ],
    [
      'Verified',
      'ITP-2026-0122',
      'Identity theft',
      'Identity theft · Nov 19, 2026 · Ana Reyes',
      'Someone opened a loan app account using my name and government ID.',
      '3 files · Priority: High',
      'Review Report',
    ],
    [
      'Verified',
      'ITP-2026-0121',
      'Investment scam',
      'Investment scam · Nov 18, 2026 · Paolo Santos',
      'Invited into a crypto group promising 30% weekly returns. Lost '
          '₱25,000.',
      '5 files',
      'Review Report',
    ],
  ];

  testWidgets('Shows the report cards from Figma, in order', (tester) async {
    await openDashboard(tester);
    expect(find.byType(ReportCard), findsNWidgets(cards.length));
    for (int i = 0; i < cards.length; i++) {
      final Iterable<Text> texts = tester.widgetList<Text>(
        find.descendant(
          of: find.byType(ReportCard).at(i),
          matching: find.byType(Text),
        ),
      );
      expect([for (final text in texts) text.data], cards[i]);
    }
  });

  final Map<String, (Finder, String)> actions = {
    'Bell': (bell, 'Notifications'),
    'Reports tab': (inNav('Reports'), 'Incident Reports'),
    'Records tab': (inNav('Records'), 'Incident Records'),
    'Related tab': (inNav('Related'), 'Related Incidents'),
    'Access tab': (inNav('Access'), 'Manage Evidence & Access'),
    'View & Review Reports': (
      find.text('View & Review Reports'),
      'Incident Reports',
    ),
    'Manage Incident Records': (
      find.text('Manage Incident Records'),
      'Incident Records',
    ),
    'Identify Related Incidents': (
      find.text('Identify Related Incidents'),
      'Related Incidents',
    ),
    'Manage Evidence & Access': (
      find.text('Manage Evidence & Access'),
      'Manage Evidence & Access',
    ),
    'See all': (find.text('See all'), 'Incident Reports'),
    for (int i = 0; i < cards.length; i++)
      'Review Report ${i + 1}': (
        find.text('Review Report').at(i),
        'Report Detail',
      ),
  };

  actions.forEach((name, action) {
    final (Finder target, String title) = action;

    testWidgets('$name opens the $title placeholder once', (tester) async {
      await openDashboard(tester);
      await show(tester, target);
      await tester.tap(target);
      await tester.tap(target, warnIfMissed: false);
      await tester.pumpAndSettle();

      // It is clearly a placeholder, with the dashboard still underneath.
      expect(find.widgetWithText(AppBar, title), findsOneWidget);
      expect(find.text('Not implemented yet'), findsOneWidget);
      expect(
        find.byType(PersonnelDashboardView, skipOffstage: false),
        findsOneWidget,
      );

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(PersonnelDashboardView), findsOneWidget);
    });
  });

  testWidgets('Home is selected and stays here', (tester) async {
    await openDashboard(tester);
    expect(
      tester
          .widget<PersonnelBottomNav>(find.byType(PersonnelBottomNav))
          .selectedTab,
      PersonnelTab.home,
    );
    await tester.tap(inNav('Home'));
    await tester.pumpAndSettle();
    expect(find.byType(PersonnelDashboardView), findsOneWidget);
  });

  testWidgets('Tiles, avatar and card bodies are not tappable', (tester) async {
    await openDashboard(tester);
    Finder tappableAbove(Finder target) =>
        find.ancestor(of: target, matching: find.bySubtype<InkResponse>());

    for (final text in ['New reports', 'JR', 'ITP-2026-0124']) {
      expect(tappableAbove(find.text(text)), findsNothing);
    }
    expect(
      find.descendant(
        of: find.byType(StatTile),
        matching: find.bySubtype<InkResponse>(),
      ),
      findsNothing,
    );
    // Only "Review Report" in each card.
    expect(
      find.descendant(
        of: find.byType(ReportCard),
        matching: find.bySubtype<InkResponse>(),
      ),
      findsNWidgets(cards.length),
    );
  });

  test('Every status has the Figma colors', () {
    const Map<ReportStatus, (Color, Color)> colors = {
      ReportStatus.newReport: (Color(0xFFFFEBD9), Color(0xFFA3460A)),
      ReportStatus.needsInformation: (Color(0xFFE3EEFB), Color(0xFF1F4E8C)),
      ReportStatus.underReview: (Color(0xFFFEF7E1), Color(0xFF8A6412)),
      ReportStatus.verified: (Color(0xFFE4F2E7), Color(0xFF2E6B3E)),
      ReportStatus.ongoing: (Color(0xFFFBDDDB), Color(0xFF992623)),
      ReportStatus.resolved: (Color(0xFFE4F2E7), Color(0xFF2E6B3E)),
      ReportStatus.rejected: (Color(0xFFFBDDDB), Color(0xFF992623)),
      ReportStatus.closed: (Color(0xFFEEEDEB), Color(0xFF6E6563)),
    };
    for (final status in ReportStatus.values) {
      expect((status.backgroundColor, status.textColor), colors[status]);
    }
  });

  const Map<String, (Size, double)> screens = {
    '390x844': (Size(390, 844), 1),
    '412x915': (Size(412, 915), 1),
    '360x640': (Size(360, 640), 1),
    '320x568': (Size(320, 568), 1),
    'large text': (Size(390, 844), 1.5),
  };

  screens.forEach((name, screen) {
    testWidgets('No overflow, and the last card clears the nav: $name', (
      tester,
    ) async {
      await openDashboard(tester, size: screen.$1, textScale: screen.$2);
      expect(tester.takeException(), isNull);

      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -5000),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        tester.getRect(find.byType(ReportCard).last).bottom,
        lessThanOrEqualTo(tester.getRect(find.byType(PersonnelBottomNav)).top),
      );
    });
  });
}
