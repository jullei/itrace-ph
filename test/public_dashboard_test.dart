import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/shared/constants/app_spacing.dart';
import 'package:itraceph/slot1_public_access/views/explore_view.dart';
import 'package:itraceph/slot1_public_access/views/guide_view.dart';
import 'package:itraceph/slot1_public_access/views/login_view.dart';
import 'package:itraceph/slot1_public_access/views/public_dashboard_view.dart';
import 'package:itraceph/slot1_public_access/views/widgets/dashboard_header.dart';
import 'package:itraceph/slot1_public_access/views/widgets/explore_tile.dart';
import 'package:itraceph/slot1_public_access/views/widgets/form_parts.dart';
import 'package:itraceph/slot1_public_access/views/widgets/public_bottom_nav.dart';
import 'package:itraceph/slot1_public_access/views/widgets/scam_alert_card.dart';

import 'slot1_test_helpers.dart';

Future<void> openDashboard(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) => openRoutes(
  tester,
  [AppRoutes.publicDashboard],
  size: size,
  textScale: textScale,
);

Finder inNav(String label) => find.descendant(
  of: find.byType(PublicBottomNav),
  matching: find.text(label),
);

void main() {
  final Map<String, (Finder, Finder)> actions = {
    'Header Log in': (
      find.descendant(
        of: find.byType(DashboardHeader),
        matching: find.text('Log in'),
      ),
      find.byType(LoginView),
    ),
    'Report now': (find.text('Report now'), find.byType(LoginView)),
    'Track a report': (find.text('Track a report'), find.byType(LoginView)),
    'Scam Alerts tile': (find.text('Scam Alerts'), find.byType(ExploreView)),
    'See all': (find.text('See all'), find.byType(ExploreView)),
    'Explore tab': (inNav('Explore'), find.byType(ExploreView)),
    'Guide tab': (inNav('Guide'), find.byType(GuideView)),
    'Log in tab': (inNav('Log in'), find.byType(LoginView)),
  };

  actions.forEach((name, action) {
    final (Finder target, Finder destination) = action;

    testWidgets('$name opens its page once', (tester) async {
      await openDashboard(tester);
      await doubleTapAndSettle(tester, target);
      expect(destination, findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(PublicDashboardView), findsOneWidget);
    });
  });

  testWidgets('Home tab stays on the dashboard', (tester) async {
    await openDashboard(tester);
    await tester.tap(inNav('Home'));
    await tester.pumpAndSettle();
    expect(find.byType(PublicDashboardView), findsOneWidget);
  });

  testWidgets('Shows the Figma 1.1.3 content', (tester) async {
    await openDashboard(tester);
    for (final text in [
      'Been scammed or saw a crime?\nReport it safely.',
      'Log in or create an account to file a report.',
      'Explore',
      'Safety Tips',
      'About',
      'Track a report',
      'Log in to follow each report from Submitted to Resolved.',
      'Latest scam alerts',
      'Log in to report an incident and track its status.',
    ]) {
      expect(find.text(text), findsWidgets, reason: text);
    }
  });

  group('Explore tiles', () {
    final Finder tile = find.widgetWithText(ExploreTile, 'Scam Alerts');
    Finder inTile(Finder matching) =>
        find.descendant(of: tile, matching: matching);

    testWidgets('Phones: icon at the top left, label under it (Figma 1.1.3)', (
      tester,
    ) async {
      await openDashboard(tester);
      final Rect card = tester.getRect(tile);
      final Rect icon = tester.getRect(inTile(find.byType(IconTile)));
      final Finder label = inTile(find.text('Scam Alerts'));

      expect(icon.size, const Size.square(36));
      expect(icon.left - card.left, closeTo(AppSpacing.sm, 0.01));
      expect(icon.top - card.top, closeTo(AppSpacing.sm, 0.01));
      expect(tester.getRect(label).left, closeTo(icon.left, 0.01));
      expect(tester.getRect(label).top, greaterThan(icon.bottom));
      expect(tester.widget<Text>(label).style!.fontSize, 13);
    });

    testWidgets('Wider windows: icon and label in the middle of the tile', (
      tester,
    ) async {
      await openDashboard(tester, size: const Size(900, 900));
      final Rect card = tester.getRect(tile);
      final Rect icon = tester.getRect(inTile(find.byType(IconTile)));
      final Finder label = inTile(find.text('Scam Alerts'));

      expect(icon.size, const Size.square(AppSizes.iconTile));
      expect(icon.center.dx, closeTo(card.center.dx, 0.5));
      expect(tester.getRect(label).center.dx, closeTo(card.center.dx, 0.5));
      expect(tester.widget<Text>(label).style!.fontSize, 14);
    });
  });

  testWidgets('Shows the two most recently updated alerts, newest first', (
    tester,
  ) async {
    await openDashboard(tester);
    final List<ScamAlertCard> cards = tester
        .widgetList<ScamAlertCard>(find.byType(ScamAlertCard))
        .toList();
    expect(cards.map((card) => card.alert.reference), [
      'ITP-2026-0132',
      'ITP-2026-0120',
    ]);
    expect(find.text('Fake seller after payment'), findsOneWidget);
    expect(
      find.text('ITP-2026-0132 · Updated 12 min ago · 94 reports'),
      findsOneWidget,
    );
  });

  testWidgets('Tablet uses the navigation rail instead of the bottom bar', (
    tester,
  ) async {
    await openDashboard(tester, size: const Size(600, 900));
    expect(find.byType(PublicRail), findsOneWidget);
    expect(find.byType(PublicBottomNav), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Desktop uses balanced columns for dashboard content', (
    tester,
  ) async {
    await openDashboard(tester, size: const Size(1280, 900));
    expect(find.byType(PublicRail), findsOneWidget);
    expect(
      tester.getSize(find.byType(ScamAlertCard).first).width,
      lessThan(600),
    );
    expect(tester.takeException(), isNull);
  });

  const Map<String, (Size, double)> screens = {
    'Figma size': (Size(390, 844), 1),
    'Pixel 6': (Size(412, 915), 1),
    'small phone': (Size(360, 640), 1),
    'very small phone': (Size(320, 568), 1),
    'large text': (Size(390, 844), 1.5),
  };

  screens.forEach((name, screen) {
    testWidgets('No overflow: $name', (tester) async {
      await openDashboard(tester, size: screen.$1, textScale: screen.$2);
      expect(tester.takeException(), isNull);
    });
  });
}
