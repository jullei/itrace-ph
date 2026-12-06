import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_router.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/app/app_theme.dart';
import 'package:itraceph/shared/constants/app_constants.dart';

/// Public screens checked with very large text, up to 3x.
const Map<String, String> screens = {
  'Splash': AppRoutes.splash,
  'Welcome': AppRoutes.welcome,
  'Public Dashboard': AppRoutes.publicDashboard,
  'Log In': AppRoutes.login,
  'Create account': AppRoutes.register,
  'Explore': AppRoutes.scamAlerts,
  'Guide': AppRoutes.publicGuide,
};

const Map<String, Size> sizes = {
  '320x568': Size(320, 568),
  '360x640': Size(360, 640),
  '390x844': Size(390, 844),
  '412x915': Size(412, 915),
  'landscape': Size(844, 390),
};

/// The test font is much wider than Inter, so these checks use the bundled
/// Inter font, as the app does.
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

Future<void> open(
  WidgetTester tester,
  String route,
  Size size,
  double textScale,
) async {
  await loadInter(tester);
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
        AppRouter.onGenerateRoute(RouteSettings(name: route)),
      ],
    ),
  );
  // The splash moves on by itself, so it is checked before that.
  if (route == AppRoutes.splash) {
    await tester.pump(const Duration(milliseconds: 500));
  } else {
    await tester.pumpAndSettle();
  }
}

/// "iTracePH" is a single word, so it must never wrap onto two lines.
void expectBrandOnOneLine(WidgetTester tester) {
  for (final element in find.text(AppConstants.brandName).evaluate()) {
    final RenderParagraph paragraph = element.renderObject! as RenderParagraph;
    final Set<double> lines = {
      for (final box in paragraph.getBoxesForSelection(
        const TextSelection(baseOffset: 0, extentOffset: 8),
      ))
        box.top,
    };
    expect(lines, hasLength(1), reason: 'iTracePH broke across lines');
  }
}

void main() {
  screens.forEach((name, route) {
    sizes.forEach((sizeName, size) {
      for (final double scale in [2.0, 3.0]) {
        testWidgets('$name fits at ${scale}x: $sizeName', (tester) async {
          await open(tester, route, size, scale);
          expect(tester.takeException(), isNull);
          expectBrandOnOneLine(tester);

          // Scroll to the end, so lower content is laid out too.
          if (route != AppRoutes.splash) {
            final Finder scrollable = find.byType(Scrollable);
            if (scrollable.evaluate().isNotEmpty) {
              await tester.drag(
                scrollable.first,
                const Offset(0, -4000),
                warnIfMissed: false,
              );
              await tester.pumpAndSettle();
            }
          }
          expect(tester.takeException(), isNull);

          if (route == AppRoutes.splash) {
            // Let the splash finish, so no timer is left running.
            tester.platformDispatcher.textScaleFactorTestValue = 1;
            await tester.pump(const Duration(seconds: 3));
            await tester.pumpAndSettle();
          }
        });
      }
    });
  });

  testWidgets('At normal size the brand is not shrunk', (tester) async {
    await open(tester, AppRoutes.publicDashboard, const Size(390, 844), 1);
    final Size brand = tester.getSize(find.text(AppConstants.brandName));
    final Size shown = tester.getSize(
      find.ancestor(
        of: find.text(AppConstants.brandName),
        matching: find.byType(FittedBox),
      ),
    );
    // The fitted box is at least as wide as the text: no scaling.
    expect(shown.width, greaterThanOrEqualTo(brand.width));
  });
}
