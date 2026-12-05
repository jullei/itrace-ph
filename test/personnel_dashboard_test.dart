import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_router.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/app/app_theme.dart';
import 'package:itraceph/shared/models/report_status.dart';
import 'package:itraceph/shared/widgets/personnel_bottom_nav.dart';
import 'package:itraceph/shared/widgets/status_pill.dart';
import 'package:itraceph/slot1_public_access/views/personnel_login_view.dart';
import 'package:itraceph/slot5_incident_management/views/personnel_dashboard_view.dart';
import 'package:itraceph/slot5_incident_management/views/personnel_notifications_view.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/function_row.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/officer_greeting.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/report_list_card.dart';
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

/// The test font is much wider than Inter, so word widths are measured with
/// the bundled Inter font.
Future<void> loadInter(WidgetTester tester) async {
  await tester.runAsync(() async {
    final FontLoader loader = FontLoader('Inter');
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      loader.addFont(
        File(
          'assets/fonts/Inter-$weight.ttf',
        ).readAsBytes().then((bytes) => ByteData.sublistView(bytes)),
      );
    }
    await loader.load();
  });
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
        ('Submitted', 2),
        ('Needs More Information', 2),
        ('Under Review', 1),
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

  /// Text of each card (Figma 5.1 "Latest submitted"): status, reference,
  /// title, category · date · reporter, a one-line excerpt, files and action.
  /// The dashboard keeps Figma's shorter category names.
  const List<List<String>> cards = [
    [
      'Submitted',
      'ITP-2026-0124',
      'Online selling scam',
      'Online shopping scam · Nov 21, 2026 · Gabrielle Lim',
      'Paid ₱4,800 via e-wallet for a pre-loved camera. Seller blocked me '
          'right after payment and stopped replying.',
      '4 files · Priority: High',
      'Review Report',
    ],
    [
      'Needs More Information',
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

  testWidgets('Shows the report cards, in order', (tester) async {
    await openDashboard(tester);
    expect(find.byType(ReportListCard), findsNWidgets(cards.length));
    for (int i = 0; i < cards.length; i++) {
      final Iterable<Text> texts = tester.widgetList<Text>(
        find.descendant(
          of: find.byType(ReportListCard).at(i),
          matching: find.byType(Text),
        ),
      );
      // Dates use non-breaking spaces.
      expect([
        for (final text in texts) text.data!.replaceAll('\u00A0', ' '),
      ], cards[i]);
    }
  });

  final Map<String, (Finder, String)> actions = {
    // 'Bell' is intentionally excluded: the bell now opens the real Figma 5.11
    // PersonnelNotificationsView, not a placeholder. See the test below.
    // The Related tab and "Identify Related Incidents" open the real Figma
    // 6.1 screen. They are tested in related_incidents_test.dart.
    // The Access tab and "Manage Evidence & Access" open the real Figma
    // 6.10 screen. They are tested in evidence_access_test.dart.
    // The first report has a real detail screen, tested separately.
    for (int i = 1; i < cards.length; i++)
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

  testWidgets('Bell opens the real Figma 5.11 Notifications screen', (
    tester,
  ) async {
    await openDashboard(tester);
    await show(tester, bell);
    await tester.tap(bell);
    await tester.tap(bell, warnIfMissed: false);
    await tester.pumpAndSettle();

    // The real screen is now implemented — no placeholder text.
    expect(find.byType(PersonnelNotificationsView), findsOneWidget);
    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('Not implemented yet'), findsNothing);
    expect(
      find.byType(PersonnelDashboardView, skipOffstage: false),
      findsOneWidget,
    );

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(PersonnelDashboardView), findsOneWidget);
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

    for (final text in ['Under Review', 'JR', 'Administrative functions']) {
      expect(tappableAbove(find.text(text)), findsNothing);
    }
    expect(
      find.descendant(
        of: find.byType(StatTile),
        matching: find.bySubtype<InkResponse>(),
      ),
      findsNothing,
    );
    // Each card is one button.
    expect(
      find.descendant(
        of: find.byType(ReportListCard),
        matching: find.bySubtype<InkResponse>(),
      ),
      findsNWidgets(cards.length),
    );
  });

  testWidgets('The functions come before Latest submitted', (tester) async {
    await openDashboard(tester);
    final double functions = tester
        .getRect(find.text('Administrative functions'))
        .top;
    final double lastFunction = tester
        .getRect(find.byType(FunctionRow).last)
        .bottom;
    final double latest = tester.getRect(find.text('Latest submitted')).top;
    expect(
      functions,
      lessThan(tester.getRect(find.byType(FunctionRow).first).top),
    );
    expect(lastFunction, lessThan(latest));
    expect(
      latest,
      lessThan(tester.getRect(find.byType(ReportListCard).first).top),
    );
  });

  testWidgets('Each card opens its report once, from anywhere on it', (
    tester,
  ) async {
    await openDashboard(tester);
    for (final spot in [Alignment(-0.9, -0.8), Alignment(0.9, 0.8)]) {
      final Finder card = find.byType(ReportListCard).at(1);
      await show(tester, card);
      final Offset point = spot.withinRect(tester.getRect(card));
      await tester.tapAt(point);
      await tester.tapAt(point);
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Report Detail'), findsOneWidget);
      expect(
        ModalRoute.of(
          tester.element(find.text('Not implemented yet')),
        )!.settings.arguments,
        'ITP-2026-0123',
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(PersonnelDashboardView), findsOneWidget);
    }
  });

  testWidgets('Tiles and cards are read as single items', (tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await openDashboard(tester);
    final SemanticsNode tile = tester.getSemantics(find.byType(StatTile).at(1));
    expect(tile.label, '2\nNeeds More Information');
    expect(tile, isSemantics(hasTapAction: false));
    final SemanticsNode card = tester.getSemantics(
      find.byType(ReportListCard).first,
    );
    expect(card, isSemantics(isButton: true, hasTapAction: true));
    expect(card.label, contains('Online selling scam'));
    handle.dispose();
  });

  testWidgets('Tiles in a row share one layout and height', (tester) async {
    await openDashboard(tester);
    final List<StatTile> tiles = tester
        .widgetList<StatTile>(find.byType(StatTile))
        .toList();
    for (int i = 0; i < tiles.length; i += 2) {
      final Rect left = tester.getRect(find.byType(StatTile).at(i));
      final Rect right = tester.getRect(find.byType(StatTile).at(i + 1));
      expect(left.top, right.top);
      expect(left.height, right.height);
    }
  });

  for (final (Size size, double scale) in [
    (const Size(320, 568), 1.5),
    (const Size(320, 568), 2.0),
    (const Size(320, 568), 3.0),
    (const Size(360, 640), 2.0),
  ]) {
    testWidgets('Tiles never break a word: ${size.width} at ${scale}x', (
      tester,
    ) async {
      // Measured with the app's real font, Inter.
      await loadInter(tester);
      // Scaled after logging in: the login is tested separately.
      await openDashboard(tester, size: size);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final grid = find.byType(StatGrid);
      expect(grid, findsOneWidget);
      for (final element
          in find
              .descendant(of: grid, matching: find.byType(Text))
              .evaluate()) {
        final Text text = element.widget as Text;
        final RenderParagraph paragraph =
            element.renderObject! as RenderParagraph;
        for (final word in text.data!.split(' ')) {
          final TextPainter painter = TextPainter(
            text: TextSpan(text: word, style: paragraph.text.style),
            textScaler: paragraph.textScaler,
            textDirection: TextDirection.ltr,
          )..layout();
          expect(painter.width, lessThanOrEqualTo(paragraph.size.width + 0.01));
          painter.dispose();
        }
      }
    });
  }

  test('Every status has the Figma colors', () {
    const Map<ReportStatus, (Color, Color)> colors = {
      ReportStatus.submitted: (Color(0xFFFFEBD9), Color(0xFFA3460A)),
      ReportStatus.needsMoreInformation: (Color(0xFFE3EEFB), Color(0xFF1F4E8C)),
      ReportStatus.underReview: (Color(0xFFFEF7E1), Color(0xFF8A6412)),
      ReportStatus.verified: (Color(0xFFE4F2E7), Color(0xFF2E6B3E)),
      ReportStatus.resolved: (Color(0xFFE4F2E7), Color(0xFF2E6B3E)),
      ReportStatus.rejected: (Color(0xFFFBDDDB), Color(0xFF992623)),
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
    'large text 390x844': (Size(390, 844), 1.5),
    'large text 412x915': (Size(412, 915), 1.5),
    'large text 360x640': (Size(360, 640), 1.5),
    'large text 320x568': (Size(320, 568), 1.5),
    'landscape': (Size(844, 390), 1),
  };

  screens.forEach((name, screen) {
    testWidgets('No overflow, and the last function clears the nav: $name', (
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
        tester.getRect(find.byType(FunctionRow).last).bottom,
        lessThanOrEqualTo(tester.getRect(find.byType(PersonnelBottomNav)).top),
      );
    });
  });
}
