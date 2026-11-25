import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_router.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/app/app_theme.dart';
import 'package:itraceph/slot1_public_access/views/account_type_view.dart';
import 'package:itraceph/slot1_public_access/views/public_dashboard_view.dart';
import 'package:itraceph/slot1_public_access/views/widgets/public_bottom_nav.dart';
import 'package:itraceph/slot1_public_access/views/widgets/scam_alert_card.dart';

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
      // Opens only the dashboard, without Splash underneath.
      onGenerateInitialRoutes: (_) => [
        AppRouter.onGenerateRoute(
          const RouteSettings(name: AppRoutes.publicDashboard),
        ),
      ],
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  Finder inNav(String label) => find.descendant(
    of: find.byType(PublicBottomNav),
    matching: find.text(label),
  );
  Finder inHeader(String label) =>
      find.descendant(of: find.byType(SafeArea), matching: find.text(label));

  final Map<String, (Finder, Finder)> actions = {
    'Header Log in': (inHeader('Log in'), find.byType(AccountTypeView)),
    'Report now': (find.text('Report now'), find.byType(AccountTypeView)),
    'Guide tab': (
      inNav('Guide'),
      find.widgetWithText(AppBar, 'Reporting Guide'),
    ),
    'Log in tab': (inNav('Log in'), find.byType(AccountTypeView)),
  };

  actions.forEach((name, action) {
    final (Finder target, Finder destination) = action;

    testWidgets('$name opens its page once', (tester) async {
      await openDashboard(tester);

      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.tap(target, warnIfMissed: false);
      await tester.pumpAndSettle();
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

  testWidgets('Shows the two latest alerts and the login reminder', (
    tester,
  ) async {
    await openDashboard(tester);
    expect(find.byType(ScamAlertCard), findsNWidgets(2));
    expect(
      find.text('ITP-2026-0120 · Nov 18, 2026 · 128 reports'),
      findsOneWidget,
    );
    expect(
      find.text('Log in to report an incident and track its status.'),
      findsOneWidget,
    );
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
