import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/itrace_app.dart';
import 'package:itraceph/shared/constants/app_constants.dart';
import 'package:itraceph/shared/constants/app_spacing.dart';
import 'package:itraceph/slot1_public_access/views/login_view.dart';
import 'package:itraceph/slot1_public_access/views/public_dashboard_view.dart';
import 'package:itraceph/slot1_public_access/views/register_view.dart';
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
    await tester.pump(AppConstants.splashDuration);
    await tester.pumpAndSettle();
  });

  testWidgets('Welcome shows the Figma 1.1.2 text', (tester) async {
    await openWelcome(tester);
    for (final text in [
      'iTracePH',
      'Incident reporting & case linking',
      'Report scams safely.\nTrace incidents together.',
      'Submit reports, provide supporting evidence, and monitor their status '
          'as authorities review and investigate related incidents.',
      'Log in',
      'Create an account',
      'Continue as Guest',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
  });

  final Map<String, Finder> actions = {
    'Log in': find.byType(LoginView),
    'Create an account': find.byType(RegisterView),
    'Continue as Guest': find.byType(PublicDashboardView),
  };

  actions.forEach((label, destination) {
    testWidgets('$label opens its page once, even after returning', (
      tester,
    ) async {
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

  testWidgets('Welcome buttons span the content width at 52 px', (
    tester,
  ) async {
    await openWelcome(tester);

    for (final Type type in [FilledButton, OutlinedButton]) {
      final Size size = tester.getSize(find.byType(type));
      expect(size.height, AppSizes.button);
      expect(size.width, 390 - 2 * AppSpacing.page);
    }
  });

  testWidgets('On a tablet the content stays centered, not stretched', (
    tester,
  ) async {
    await openWelcome(tester, size: const Size(1024, 768));
    final Rect button = tester.getRect(find.byType(FilledButton));
    expect(
      button.width,
      AppSpacing.maxContentWidth - 2 * AppSpacing.page,
    );
    expect(button.center.dx, closeTo(512, 0.5));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Welcome scrolls on a short screen without overflow', (
    tester,
  ) async {
    await openWelcome(tester, size: const Size(320, 480));
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('Continue as Guest'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue as Guest'));
    await tester.pumpAndSettle();
    expect(find.byType(PublicDashboardView), findsOneWidget);
  });

  group('Welcome on any phone, Android or iPhone', () {
    const TargetPlatformVariant androidAndIos = TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    });

    Finder welcomeScrollable() => find
        .descendant(
          of: find.byType(WelcomeView),
          matching: find.byType(Scrollable),
        )
        .first;

    // Common screen sizes (logical pixels) where everything fits: the page
    // must not move, not even the iPhone bounce, while a finger drags it.
    for (final (String name, Size size) in [
      ('Android phone 412x915', const Size(412, 915)),
      ('iPhone 390x844', const Size(390, 844)),
      ('Large phone 440x956', const Size(440, 956)),
    ]) {
      testWidgets('$name: stays still while dragged', (tester) async {
        await openWelcome(tester, size: size);
        final ScrollableState scroll = tester.state(welcomeScrollable());
        expect(scroll.position.maxScrollExtent, 0);

        final TestGesture finger = await tester.startGesture(
          tester.getCenter(find.byType(WelcomeView)),
        );
        await finger.moveBy(const Offset(0, -200));
        await tester.pump();
        expect(scroll.position.pixels, 0);
        await finger.moveBy(const Offset(0, 400));
        await tester.pump();
        expect(scroll.position.pixels, 0);
        await finger.up();
        await tester.pumpAndSettle();

        for (final label in [
          'Log in',
          'Create an account',
          'Continue as Guest',
        ]) {
          expect(find.text(label).hitTestable(), findsOneWidget);
        }
      }, variant: androidAndIos);
    }

    // Small phones, landscape and tablets: nothing overflows and every
    // choice can be reached. If the content is taller than the screen, the
    // page scrolls instead of cutting a button off.
    for (final (String name, Size size) in [
      ('small Android 360x640', const Size(360, 640)),
      ('Android 360x800', const Size(360, 800)),
      ('iPhone SE 375x667', const Size(375, 667)),
      ('landscape 844x390', const Size(844, 390)),
      ('tablet 800x1280', const Size(800, 1280)),
    ]) {
      testWidgets('$name: every choice can be reached', (tester) async {
        await openWelcome(tester, size: size);
        expect(tester.takeException(), isNull);

        for (final label in [
          'Log in',
          'Create an account',
          'Continue as Guest',
        ]) {
          await tester.scrollUntilVisible(
            find.text(label),
            100,
            scrollable: welcomeScrollable(),
          );
          expect(find.text(label).hitTestable(), findsOneWidget);
        }
      }, variant: androidAndIos);
    }
  });
}
