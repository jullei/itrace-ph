import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/itrace_app.dart';
import 'package:itraceph/shared/constants/app_constants.dart';
import 'package:itraceph/slot1_public_access/views/account_type_view.dart';
import 'package:itraceph/slot1_public_access/views/public_dashboard_view.dart';
import 'package:itraceph/slot1_public_access/views/splash_view.dart';
import 'package:itraceph/slot1_public_access/views/welcome_view.dart';

/// Uses the Figma frame size so every button is on screen.
Future<void> openWelcome(
  WidgetTester tester, {
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(const ITraceApp());
  await tester.pump(AppConstants.splashDuration);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Splash opens Welcome once and cannot be returned to', (
    tester,
  ) async {
    await openWelcome(tester);
    await tester.pump(AppConstants.splashDuration * 3);
    await tester.pumpAndSettle();

    expect(find.byType(WelcomeView), findsOneWidget);
    expect(find.byType(SplashView, skipOffstage: false), findsNothing);
    final NavigatorState navigator = tester.state(find.byType(Navigator));
    expect(navigator.canPop(), isFalse);
  });

  testWidgets('Splash stays visible before the duration ends', (tester) async {
    await tester.pumpWidget(const ITraceApp());
    await tester.pump(
      AppConstants.splashDuration - const Duration(milliseconds: 1),
    );

    expect(find.byType(SplashView), findsOneWidget);
    expect(find.byType(WelcomeView), findsNothing);
  });

  final Map<String, Finder> actions = {
    'Log in': find.byType(AccountTypeView),
    'Create an account': find.text('Registration'),
  };

  actions.forEach((label, destination) {
    testWidgets('$label opens its page, even after returning', (tester) async {
      await openWelcome(tester);

      for (int visit = 0; visit < 2; visit++) {
        // A quick double tap must open only one page.
        await tester.tap(find.text(label));
        await tester.tap(find.text(label), warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(destination, findsOneWidget);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byType(WelcomeView), findsOneWidget);
      }
    });
  });

  testWidgets('Explore as guest opens the dashboard, and back returns', (
    tester,
  ) async {
    await openWelcome(tester);

    for (int visit = 0; visit < 2; visit++) {
      await tester.tap(find.text('Explore as guest'));
      await tester.tap(find.text('Explore as guest'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byType(PublicDashboardView), findsOneWidget);

      // The dashboard has no back button in Figma, so use the system back.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(WelcomeView), findsOneWidget);
    }
  });

  testWidgets('Welcome buttons match the Figma size', (tester) async {
    await openWelcome(tester);

    for (final Type type in [FilledButton, OutlinedButton]) {
      final Size size = tester.getSize(find.byType(type));
      expect(size.height, closeTo(50.64, 0.1));
      expect(size.width, closeTo(347.8, 0.1));
    }
  });

  testWidgets('Welcome scrolls on a short screen without overflow', (
    tester,
  ) async {
    await openWelcome(tester, size: const Size(320, 480));
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('Explore as guest'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Explore as guest'));
    await tester.pumpAndSettle();
    expect(find.byType(PublicDashboardView), findsOneWidget);
  });
}
