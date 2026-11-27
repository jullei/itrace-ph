import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_router.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/app/app_theme.dart';
import 'package:itraceph/shared/constants/app_colors.dart';
import 'package:itraceph/shared/widgets/info_pill.dart';
import 'package:itraceph/shared/widgets/personnel_bottom_nav.dart';
import 'package:itraceph/shared/widgets/personnel_content_width.dart';
import 'package:itraceph/shared/widgets/section_heading.dart';
import 'package:itraceph/shared/widgets/status_pill.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/action_button.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/bottom_action_bar.dart';

/// Every personnel screen, opened directly.
const Map<String, (String, Object?)> screens = {
  'Dashboard': (AppRoutes.personnelDashboard, null),
  'Incident Reports': (AppRoutes.incidentReports, null),
  'Incident Records': (AppRoutes.incidentRecords, null),
  'Report Detail': (AppRoutes.reportDetail, 'ITP-2026-0124'),
  'Evidence Review': (AppRoutes.evidenceReview, 'ITP-2026-0124'),
  'Verify Report': (AppRoutes.verifyReport, 'ITP-2026-0124'),
  'Incident Management': (AppRoutes.incidentManagement, 'INC-00122'),
  'Internal Notes': (AppRoutes.internalNotes, 'INC-00122'),
  'Progress Monitoring': (AppRoutes.progressMonitoring, 'INC-00122'),
  'Incident History': (AppRoutes.incidentHistory, 'INC-00122'),
  'Related Incidents': (AppRoutes.relatedIncidents, null),
};

Future<void> open(
  WidgetTester tester,
  String route, {
  Object? arguments,
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      key: UniqueKey(),
      theme: AppTheme.light,
      onGenerateRoute: AppRouter.onGenerateRoute,
      onGenerateInitialRoutes: (_) => [
        AppRouter.onGenerateRoute(
          RouteSettings(name: route, arguments: arguments),
        ),
      ],
    ),
  );
  await tester.pumpAndSettle();
}

double contrast(Color a, Color b) {
  final List<double> l = [a.computeLuminance(), b.computeLuminance()]..sort();
  return (l.last + 0.05) / (l.first + 0.05);
}

void main() {
  testWidgets('Status and info pills use 12 px text', (tester) async {
    await open(tester, AppRoutes.personnelDashboard);
    for (final Type pill in [StatusPill, InfoPill]) {
      for (final element
          in find
              .descendant(of: find.byType(pill), matching: find.byType(Text))
              .evaluate()) {
        expect((element.widget as Text).style!.fontSize, 12);
      }
    }
  });

  testWidgets('The selected nav label is Deep Burgundy and readable', (
    tester,
  ) async {
    await open(tester, AppRoutes.personnelDashboard);
    final Text selected = tester.widget<Text>(
      find.descendant(
        of: find.byType(PersonnelBottomNav),
        matching: find.text('Home'),
      ),
    );
    expect(selected.style!.color, AppColors.deepBurgundy);
    expect(
      contrast(selected.style!.color!, AppColors.paleBlush),
      greaterThan(4.5),
    );
    final Text other = tester.widget<Text>(
      find.descendant(
        of: find.byType(PersonnelBottomNav),
        matching: find.text('Reports'),
      ),
    );
    expect(other.style!.color, AppColors.textMuted);
  });

  group('Section links', () {
    // Link, route, route argument, and the title beside the link.
    const Map<String, (String, Object?, String)> links = {
      'See all': (AppRoutes.personnelDashboard, null, 'Latest submitted'),
      'Review all': (AppRoutes.reportDetail, 'ITP-2026-0124', 'Evidence (4)'),
    };

    links.forEach((label, link) {
      final (String route, Object? arguments, String title) = link;

      testWidgets('$label can be tapped 44 tall, and its text stays put', (
        tester,
      ) async {
        await open(tester, route, arguments: arguments);
        final Finder area = find.widgetWithText(SectionLink, label);
        expect(tester.getSize(area).height, greaterThanOrEqualTo(44));
        expect(tester.getSize(area).width, greaterThanOrEqualTo(44));

        // Title and link text stay centered on the same line.
        expect(
          tester.getCenter(find.text(label)).dy,
          closeTo(tester.getCenter(find.text(title)).dy, 0.5),
        );

        // A tap near the top of the area opens the page once.
        await tester.ensureVisible(area);
        await tester.pumpAndSettle();
        final Rect rect = tester.getRect(area);
        final Offset edge = Offset(rect.center.dx, rect.top + 2);
        await tester.tapAt(edge);
        await tester.tapAt(edge);
        await tester.pumpAndSettle();
        expect(find.byType(SectionLink), findsNothing);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.widgetWithText(SectionLink, label), findsOneWidget);
      });
    });
  });

  group('Content width', () {
    screens.forEach((name, screen) {
      testWidgets('$name is at most 600 wide and centered in landscape', (
        tester,
      ) async {
        await open(
          tester,
          screen.$1,
          arguments: screen.$2,
          size: const Size(844, 390),
        );
        expect(tester.takeException(), isNull);
        final Rect content = tester.getRect(
          find
              .descendant(
                of: find.byType(PersonnelContentWidth),
                matching: find.byType(Column),
              )
              .first,
        );
        expect(content.width, 600);
        expect(content.center.dx, closeTo(844 / 2, 0.5));

        // The navigation stays full width.
        expect(tester.getSize(find.byType(PersonnelBottomNav)).width, 844);
      });

      testWidgets('$name keeps its full width in portrait', (tester) async {
        await open(tester, screen.$1, arguments: screen.$2);
        final Rect content = tester.getRect(
          find
              .descendant(
                of: find.byType(PersonnelContentWidth),
                matching: find.byType(Column),
              )
              .first,
        );
        expect(content.left, 16);
        expect(content.width, 358);
      });
    });

    testWidgets('A fixed bar lines up with the content in landscape', (
      tester,
    ) async {
      await open(
        tester,
        AppRoutes.verifyReport,
        arguments: 'ITP-2026-0124',
        size: const Size(844, 390),
      );
      final Finder bar = find.byType(BottomActionBar);
      expect(bar, findsOneWidget);
      final Rect button = tester.getRect(
        find.descendant(of: bar, matching: find.byType(ActionButton)),
      );
      expect(button.width, 600);
      expect(button.center.dx, closeTo(844 / 2, 0.5));
    });
  });
}
