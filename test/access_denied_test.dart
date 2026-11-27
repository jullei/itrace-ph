import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_router.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/app/app_theme.dart';
import 'package:itraceph/shared/constants/app_colors.dart';
import 'package:itraceph/shared/widgets/personnel_bottom_nav.dart';
import 'package:itraceph/shared/widgets/personnel_top_bar.dart';
import 'package:itraceph/slot5_incident_management/views/personnel_dashboard_view.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/action_button.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/access_denied_view.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/related_incidents_view.dart';

import 'slot6_test_helpers.dart';

final Finder screen = find.byType(AccessDeniedView);
final Finder homeButton = find.widgetWithText(ActionButton, 'Back to Home');

/// Opens the app with [routes] already on the stack, the last on top.
Future<void> openRoutes(
  WidgetTester tester,
  List<String> routes, {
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
        for (final route in routes)
          AppRouter.onGenerateRoute(RouteSettings(name: route)),
      ],
    ),
  );
  await tester.pumpAndSettle();
}

const List<String> fromDashboard = [
  AppRoutes.personnelDashboard,
  AppRoutes.accessDenied,
];

void main() {
  testWidgets('Figma 6.11 content, with the honest note', (tester) async {
    await openRoutes(tester, fromDashboard);
    expect(screen, findsOneWidget);
    expect(find.text('Report Details'), findsOneWidget);
    expect(find.text('Access denied'), findsOneWidget);
    expect(
      find.text(
        'Your account is not authorized to view this report or its evidence.',
      ),
      findsOneWidget,
    );
    expect(find.text(AccessDeniedView.noteTitle), findsOneWidget);
    expect(
      AccessDeniedView.noteTitle,
      'Demo only. This attempt was not recorded.',
    );
    expect(
      find.text('If this is a mistake, contact your administrator.'),
      findsOneWidget,
    );
    expect(find.textContaining('recorded in the audit trail'), findsNothing);
    expect(find.text('This attempt was recorded'), findsNothing);
    expect(homeButton, findsOneWidget);
  });

  testWidgets('No bottom navigation and no Home icon, as in Figma', (
    tester,
  ) async {
    await openRoutes(tester, fromDashboard);
    expect(
      find.descendant(of: screen, matching: find.byType(PersonnelBottomNav)),
      findsNothing,
    );
    final PersonnelTopBar bar = tester.widget(find.byType(PersonnelTopBar));
    expect(bar.onHome, isNull);
  });

  testWidgets('The lock is the existing asset, in Burgundy', (tester) async {
    await openRoutes(tester, fromDashboard);
    // The top bar's back arrow is an image too; find the lock by asset.
    final Image lock = tester.widget(
      find.descendant(
        of: screen,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Image &&
              (widget.image as AssetImage).assetName == 'assets/icons/lock.png',
        ),
      ),
    );
    expect((lock.image as AssetImage).assetName, 'assets/icons/lock.png');
    expect(lock.color, AppColors.burgundy);
    expect(lock.excludeFromSemantics, isTrue);
  });

  testWidgets('Back returns to the previous screen', (tester) async {
    await openRoutes(tester, fromDashboard);
    await back(tester);
    expect(find.byType(PersonnelDashboardView), findsOneWidget);
    expect(find.byType(AccessDeniedView, skipOffstage: false), findsNothing);
  });

  testWidgets('The back arrow does the same', (tester) async {
    await openRoutes(tester, fromDashboard);
    final PersonnelTopBar bar = tester.widget(find.byType(PersonnelTopBar));
    bar.onBack();
    await tester.pumpAndSettle();
    expect(find.byType(PersonnelDashboardView), findsOneWidget);
  });

  testWidgets('Back to Home, tapped twice, leaves one dashboard', (
    tester,
  ) async {
    await openRoutes(tester, [
      AppRoutes.personnelDashboard,
      AppRoutes.relatedIncidents,
      AppRoutes.accessDenied,
    ]);
    await doubleTap(tester, homeButton);
    expect(
      find.byType(PersonnelDashboardView, skipOffstage: false),
      findsOneWidget,
    );
    expect(find.byType(PersonnelDashboardView), findsOneWidget);
    for (final Type page in [AccessDeniedView, RelatedIncidentsView]) {
      expect(find.byType(page, skipOffstage: false), findsNothing);
    }
  });

  testWidgets('Opened on its own, Back to Home still reaches a dashboard', (
    tester,
  ) async {
    await openRoutes(tester, [AppRoutes.accessDenied]);
    await doubleTap(tester, homeButton);
    expect(
      find.byType(PersonnelDashboardView, skipOffstage: false),
      findsOneWidget,
    );
    expect(find.byType(AccessDeniedView, skipOffstage: false), findsNothing);
  });

  testWidgets('Screen readers: a heading, and a 44 px button', (tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await openRoutes(tester, fromDashboard);
    expect(
      tester.getSemantics(find.text('Access denied')),
      isSemantics(isHeader: true),
    );
    expect(
      tester.getSemantics(homeButton),
      isSemantics(isButton: true, hasTapAction: true),
    );
    expect(tester.getSize(homeButton).height, greaterThanOrEqualTo(44));
    handle.dispose();
  });

  test('Route only: no screen in lib links to it', () {
    // Only the route table and the router may name it.
    final List<String> users = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File &&
            file.path.endsWith('.dart') &&
            File(file.path).readAsStringSync().contains('accessDenied'))
          file.path.replaceAll(r'\', '/'),
    ]..sort();
    expect(users, ['lib/app/app_router.dart', 'lib/app/app_routes.dart']);
  });

  const Map<String, (Size, double)> layouts = {
    '320x568 at 2x': (Size(320, 568), 2),
    '320x568 at 3x': (Size(320, 568), 3),
    '390x844 at 3x': (Size(390, 844), 3),
    'landscape': (Size(844, 390), 1),
  };

  layouts.forEach((name, layout) {
    testWidgets('No overflow, broken words or clipping: $name', (tester) async {
      await loadInter(tester);
      await openRoutes(
        tester,
        fromDashboard,
        size: layout.$1,
        textScale: layout.$2,
      );
      expect(tester.takeException(), isNull);
      expectNoBrokenWords(tester, screen);
      expectNothingClipped(tester, screen);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -4000));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expectNoBrokenWords(tester, screen);
      expectNothingClipped(tester, screen);
    });
  });
}
