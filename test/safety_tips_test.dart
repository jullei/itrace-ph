import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_router.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/app/app_theme.dart';
import 'package:itraceph/shared/widgets/page_top_bar.dart';
import 'package:itraceph/slot1_public_access/views/account_type_view.dart';
import 'package:itraceph/slot1_public_access/views/public_dashboard_view.dart';
import 'package:itraceph/slot1_public_access/views/safety_tips_view.dart';
import 'package:itraceph/slot1_public_access/views/widgets/explore_tile.dart';
import 'package:itraceph/slot1_public_access/views/widgets/public_bottom_nav.dart';
import 'package:itraceph/slot1_public_access/views/widgets/safety_tip_row.dart';
import 'package:itraceph/slot1_public_access/views/widgets/warning_banner.dart';

/// Exact text from Figma.
const Map<String, String> tips = {
  'Verify before you pay':
      'Check the seller, page, and reviews before sending money.',
  'Never share your OTP':
      'No bank, e-wallet, or agency will ask for your code.',
  'Check links and numbers':
      'Watch out for lookalike links and spoofed numbers.',
  'Keep your evidence':
      'Save chats, receipts, reference numbers, and profiles.',
  'Use official channels':
      'Contact hotlines listed on your card or official app.',
};

final Finder tile = find.widgetWithText(ExploreTile, 'Safety Tips');

Finder inNav(String label) => find.descendant(
  of: find.byType(PublicBottomNav),
  matching: find.text(label),
);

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
          const RouteSettings(name: AppRoutes.publicDashboard),
        ),
      ],
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> openTips(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  await openDashboard(tester, size: size, textScale: textScale);
  await tester.ensureVisible(tile);
  await tester.tap(tile);
  await tester.pumpAndSettle();
  expect(find.byType(SafetyTipsView), findsOneWidget);
}

void main() {
  testWidgets('Tile opens Safety Tips once, and the arrow returns', (
    tester,
  ) async {
    await openDashboard(tester);
    await tester.tap(tile);
    await tester.tap(tile, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.byType(SafetyTipsView), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(PageTopBar),
        matching: find.byType(InkResponse),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(PublicDashboardView), findsOneWidget);
    expect(find.byType(SafetyTipsView, skipOffstage: false), findsNothing);
  });

  testWidgets('System back returns to the dashboard', (tester) async {
    await openTips(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(PublicDashboardView), findsOneWidget);
  });

  testWidgets('Shows the exact Figma text in order', (tester) async {
    await openTips(tester);

    final Map<String, String> shown = {
      for (final row in tester.widgetList<SafetyTipRow>(
        find.byType(SafetyTipRow),
      ))
        row.tip.title: row.tip.description,
    };
    expect(shown.keys.toList(), tips.keys.toList());
    expect(shown, tips);

    for (final text in [
      ...tips.keys,
      ...tips.values,
      'Simple habits that keep you and your money safe online.',
      'Think you were scammed? Stop replying and report it.',
    ]) {
      expect(find.text(text), findsOneWidget);
    }
  });

  testWidgets('Rows and banner are not tappable', (tester) async {
    await openTips(tester);
    for (final type in [SafetyTipRow, WarningBanner]) {
      for (final Type gesture in [InkWell, GestureDetector]) {
        expect(
          find.descendant(
            of: find.byType(type),
            matching: find.byType(gesture),
          ),
          findsNothing,
        );
      }
    }
  });

  testWidgets('Explore tab is selected and stays here', (tester) async {
    await openTips(tester);
    expect(
      tester.widget<PublicBottomNav>(find.byType(PublicBottomNav)).selectedTab,
      PublicNavTab.explore,
    );
    await tester.tap(inNav('Explore'));
    await tester.pumpAndSettle();
    expect(find.byType(SafetyTipsView), findsOneWidget);
  });

  testWidgets('Home returns to the existing dashboard', (tester) async {
    await openTips(tester);
    await tester.tap(inNav('Home'));
    await tester.pumpAndSettle();
    expect(
      find.byType(PublicDashboardView, skipOffstage: false),
      findsOneWidget,
    );
    expect(find.byType(SafetyTipsView, skipOffstage: false), findsNothing);

    // The dashboard must still respond afterwards.
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(find.byType(SafetyTipsView), findsOneWidget);
  });

  final Map<String, Finder> tabs = {
    'Guide': find.widgetWithText(AppBar, 'Reporting Guide'),
    'Log in': find.byType(AccountTypeView),
  };

  tabs.forEach((label, destination) {
    testWidgets('$label tab opens its page, and back returns', (tester) async {
      await openTips(tester);
      await tester.tap(inNav(label));
      await tester.pumpAndSettle();
      expect(destination, findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(SafetyTipsView), findsOneWidget);
    });
  });

  const Map<String, (Size, double)> screens = {
    '390x844': (Size(390, 844), 1),
    '412x915': (Size(412, 915), 1),
    '360x640': (Size(360, 640), 1),
    '320x568': (Size(320, 568), 1),
    'large text': (Size(390, 844), 1.5),
  };

  screens.forEach((name, screen) {
    testWidgets('No overflow, and the banner is reachable: $name', (
      tester,
    ) async {
      await openTips(tester, size: screen.$1, textScale: screen.$2);
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.byType(WarningBanner));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byType(WarningBanner)).bottom,
        lessThanOrEqualTo(tester.getRect(find.byType(PublicBottomNav)).top),
      );
    });
  });
}
