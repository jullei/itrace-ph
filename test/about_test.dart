import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_router.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/app/app_theme.dart';
import 'package:itraceph/shared/widgets/page_top_bar.dart';
import 'package:itraceph/slot1_public_access/views/about_view.dart';
import 'package:itraceph/slot1_public_access/views/account_type_view.dart';
import 'package:itraceph/slot1_public_access/views/public_dashboard_view.dart';
import 'package:itraceph/slot1_public_access/views/widgets/explore_tile.dart';
import 'package:itraceph/slot1_public_access/views/widgets/info_row.dart';
import 'package:itraceph/slot1_public_access/views/widgets/public_bottom_nav.dart';
import 'package:itraceph/slot1_public_access/views/widgets/role_card.dart';

const String footer = 'Version 1.0.0 · Terms · Privacy Policy';

/// Exact text from Figma.
const Map<String, String> features = {
  'Report safely': 'Submit incident details and evidence, even anonymously.',
  'Track progress': 'Follow Submitted, Under review, and Resolved updates.',
  'Connect cases': 'Related incidents are linked for investigators.',
};
const Map<String, String> roles = {
  'Reporting User': 'Reports and tracks incidents',
  'Authorized Personnel': 'Reviews and manages reports',
};

final Finder tile = find.widgetWithText(ExploreTile, 'About');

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

Future<void> openAbout(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  await openDashboard(tester, size: size, textScale: textScale);
  await tester.ensureVisible(tile);
  await tester.tap(tile);
  await tester.pumpAndSettle();
  expect(find.byType(AboutView), findsOneWidget);
}

void main() {
  testWidgets('Tile opens About once, and the arrow returns', (tester) async {
    await openDashboard(tester);
    await tester.tap(tile);
    await tester.tap(tile, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.byType(AboutView), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(PageTopBar),
        matching: find.byType(InkResponse),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(PublicDashboardView), findsOneWidget);
    expect(find.byType(AboutView, skipOffstage: false), findsNothing);
  });

  testWidgets('System back returns to the dashboard', (tester) async {
    await openAbout(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(PublicDashboardView), findsOneWidget);
  });

  testWidgets('Shows the exact Figma text in order', (tester) async {
    await openAbout(tester);

    final Map<String, String> shownFeatures = {
      for (final row in tester.widgetList<InfoRow>(find.byType(InfoRow)))
        row.title: row.description,
    };
    expect(shownFeatures.keys.toList(), features.keys.toList());
    expect(shownFeatures, features);

    final Map<String, String> shownRoles = {
      for (final card in tester.widgetList<RoleCard>(find.byType(RoleCard)))
        card.role.name: card.role.description,
    };
    expect(shownRoles.keys.toList(), roles.keys.toList());
    expect(shownRoles, roles);

    for (final text in [
      ...features.keys,
      ...features.values,
      ...roles.keys,
      ...roles.values,
      'About iTracePH',
      'What is iTracePH?',
      'A safe place to report online scams and cybercrime, track report '
          'status, and help authorities link related cases.',
      'Who uses iTracePH',
      footer,
    ]) {
      expect(find.text(text), findsOneWidget);
    }
  });

  testWidgets('Only the back arrow is tappable in the content', (tester) async {
    await openAbout(tester);
    final Finder content = find.byType(SingleChildScrollView);

    // InkWell is a kind of InkResponse, so this counts both.
    expect(
      find.descendant(of: content, matching: find.bySubtype<InkResponse>()),
      findsOneWidget,
    );
    for (final text in [...features.keys, ...roles.keys, footer]) {
      expect(
        find.ancestor(
          of: find.text(text),
          matching: find.bySubtype<InkResponse>(),
        ),
        findsNothing,
      );
    }
  });

  testWidgets('Explore tab is selected and stays here', (tester) async {
    await openAbout(tester);
    expect(
      tester.widget<PublicBottomNav>(find.byType(PublicBottomNav)).selectedTab,
      PublicNavTab.explore,
    );
    await tester.tap(inNav('Explore'));
    await tester.pumpAndSettle();
    expect(find.byType(AboutView), findsOneWidget);
  });

  testWidgets('Home returns to the existing dashboard', (tester) async {
    await openAbout(tester);
    await tester.tap(inNav('Home'));
    await tester.pumpAndSettle();
    expect(
      find.byType(PublicDashboardView, skipOffstage: false),
      findsOneWidget,
    );
    expect(find.byType(AboutView, skipOffstage: false), findsNothing);

    // The dashboard must still respond afterwards.
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(find.byType(AboutView), findsOneWidget);
  });

  final Map<String, Finder> tabs = {
    'Guide': find.widgetWithText(AppBar, 'Reporting Guide'),
    'Log in': find.byType(AccountTypeView),
  };

  tabs.forEach((label, destination) {
    testWidgets('$label tab opens its page, and back returns', (tester) async {
      await openAbout(tester);
      await tester.tap(inNav(label));
      await tester.pumpAndSettle();
      expect(destination, findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(AboutView), findsOneWidget);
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
    testWidgets('No overflow, and the footer is reachable: $name', (
      tester,
    ) async {
      await openAbout(tester, size: screen.$1, textScale: screen.$2);
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.text(footer));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.text(footer)).bottom,
        lessThanOrEqualTo(tester.getRect(find.byType(PublicBottomNav)).top),
      );

      // The role cards stay side by side.
      final Rect first = tester.getRect(find.byType(RoleCard).first);
      final Rect last = tester.getRect(find.byType(RoleCard).last);
      expect(first.top, last.top);
      expect(first.right, lessThan(last.left));
      expect(first.height, last.height);

      // The cards must not reserve a second line for the pill. A shrunken
      // pill may leave a little space, but less than one line of text.
      final double lowestText = [
        for (final text in roles.values) tester.getRect(find.text(text)).bottom,
      ].reduce((a, b) => a > b ? a : b);
      const double paddingAndBorder = 12.66 + 1.055;
      final double pillLine = 14 * screen.$2;
      expect(first.bottom - lowestText, lessThan(paddingAndBorder + pillLine));
    });
  });
}
