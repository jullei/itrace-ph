import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_router.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/app/app_theme.dart';
import 'package:itraceph/shared/constants/app_colors.dart';
import 'package:itraceph/shared/widgets/personnel_bottom_nav.dart';
import 'package:itraceph/slot5_incident_management/models/sample_progress_events.dart';
import 'package:itraceph/slot5_incident_management/views/incident_history_view.dart';
import 'package:itraceph/slot5_incident_management/views/incident_management_view.dart';
import 'package:itraceph/slot5_incident_management/views/incident_records_view.dart';
import 'package:itraceph/slot5_incident_management/views/incident_reports_view.dart';
import 'package:itraceph/slot5_incident_management/views/personnel_dashboard_view.dart';
import 'package:itraceph/slot5_incident_management/views/progress_monitoring_view.dart';
import 'package:itraceph/slot5_incident_management/views/report_detail_view.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/action_button.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/bottom_action_bar.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/progress_timeline.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/related_incidents_view.dart';
import 'package:itraceph/slot5_incident_management/views/personnel_access_view.dart';

/// The four Figma events, newest first.
const List<List<String>> events = [
  [
    'Investigation started',
    'Requested records from the loan provider.',
    'Officer J. Reyes · Nov 21, 2026 · 10:25 AM',
  ],
  [
    'Assigned to personnel',
    'Insp. M. Villanueva, PNP-ACG',
    'Officer J. Reyes · Nov 21, 2026 · 10:21 AM',
  ],
  [
    'Incident verified',
    'Evidence consistent with report.',
    'Officer J. Reyes · Nov 21, 2026 · 10:17 AM',
  ],
  [
    'Report submitted',
    'Submitted by Ana Reyes',
    'Ana Reyes · Nov 21, 2026 · 9:53 AM',
  ],
];

final Finder screen = find.byType(IncidentHistoryView);
final Finder page = find.descendant(
  of: screen,
  matching: find.byType(SingleChildScrollView),
);
final Finder bar = find.byType(BottomActionBar);
final Finder returnButton = find.widgetWithText(
  ActionButton,
  'Return to dashboard',
);

/// The back arrow, found by its icon: the top bar also has a Home icon.
final Finder backArrow = find.ancestor(
  of: find.byWidgetPredicate(
    (widget) =>
        widget is Image &&
        widget.image is AssetImage &&
        (widget.image as AssetImage).assetName ==
            'assets/icons/arrow_left_32.png',
  ),
  matching: find.byType(InkResponse),
);

Finder inNav(String label) => find.descendant(
  of: find.byType(PersonnelBottomNav),
  matching: find.text(label),
);

Future<void> openRoute(
  WidgetTester tester,
  RouteSettings settings, {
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
      key: UniqueKey(),
      theme: AppTheme.light,
      onGenerateRoute: AppRouter.onGenerateRoute,
      onGenerateInitialRoutes: (_) => [AppRouter.onGenerateRoute(settings)],
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> doubleTap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.tap(target, warnIfMissed: false);
  await tester.pumpAndSettle();
}

Future<void> back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

/// Opens 5.9 the way a user does: Records, INC-00122, Incident history.
Future<void> openHistory(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  await openRoute(
    tester,
    const RouteSettings(name: AppRoutes.personnelDashboard),
    size: size,
    textScale: textScale,
  );
  await doubleTap(tester, inNav('Records'));
  await doubleTap(tester, find.text('Open record').at(1));
  expect(find.byType(IncidentManagementView), findsOneWidget);
  await doubleTap(tester, find.text('Incident history'));
  expect(screen, findsOneWidget);
}

/// The test font is much wider than Inter, so wrapping is checked with the
/// bundled Inter font.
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

void expectOnlyDashboard() {
  expect(find.byType(PersonnelDashboardView), findsOneWidget);
  for (final Type type in [
    IncidentHistoryView,
    ProgressMonitoringView,
    IncidentManagementView,
    ReportDetailView,
    IncidentRecordsView,
    IncidentReportsView,
  ]) {
    expect(find.byType(type, skipOffstage: false), findsNothing);
  }
}

double contrast(Color a, Color b) {
  final List<double> l = [a.computeLuminance(), b.computeLuminance()]..sort();
  return (l.last + 0.05) / (l.first + 0.05);
}

/// Dots of the timeline, top to bottom.
List<Rect> dots(WidgetTester tester) => [
  for (final element
      in find
          .descendant(
            of: find.byType(ProgressTimeline),
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is Container &&
                  widget.decoration is BoxDecoration &&
                  (widget.decoration! as BoxDecoration).shape ==
                      BoxShape.circle,
            ),
          )
          .evaluate())
    tester.getRect(find.byWidget(element.widget)),
];

Rect rail(WidgetTester tester) => tester.getRect(
  find.descendant(
    of: find.byType(ProgressTimeline),
    matching: find.byType(ColoredBox),
  ),
);

void main() {
  group('Opening', () {
    testWidgets('Once from 5.6; both backs return there, then to Records', (
      tester,
    ) async {
      await openHistory(tester);
      expect(
        ModalRoute.of(tester.element(screen))!.settings.arguments,
        'INC-00122',
      );
      await tester.tap(backArrow);
      await tester.pumpAndSettle();
      expect(find.byType(IncidentManagementView), findsOneWidget);
      expect(
        find.byType(IncidentHistoryView, skipOffstage: false),
        findsNothing,
      );

      await doubleTap(tester, find.text('Incident history'));
      expect(screen, findsOneWidget);
      await back(tester);
      expect(find.byType(IncidentManagementView), findsOneWidget);
      await back(tester);
      expect(find.byType(IncidentRecordsView), findsOneWidget);
      await back(tester);
      expectOnlyDashboard();
    });

    testWidgets('Missing or unknown incidents show a safe placeholder', (
      tester,
    ) async {
      for (final Object? argument in [
        null,
        42,
        'INC-00000',
        'INC-00131',
        'ITP-2026-0122',
      ]) {
        await openRoute(
          tester,
          RouteSettings(name: AppRoutes.incidentHistory, arguments: argument),
        );
        expect(tester.takeException(), isNull);
        expect(screen, findsNothing);
        expect(find.widgetWithText(AppBar, 'Incident History'), findsOneWidget);
        expect(find.text('Not implemented yet'), findsOneWidget);
      }
    });

    testWidgets("5.3's View incident history still opens the placeholder", (
      tester,
    ) async {
      await openRoute(
        tester,
        const RouteSettings(
          name: AppRoutes.reportDetail,
          arguments: 'ITP-2026-0124',
        ),
      );
      await doubleTap(tester, find.text('View incident history'));
      expect(screen, findsNothing);
      expect(find.widgetWithText(AppBar, 'Incident History'), findsOneWidget);
      expect(find.text('Not implemented yet'), findsOneWidget);
    });

    testWidgets('5.8 still opens from 5.6 with its own screen', (tester) async {
      await openHistory(tester);
      await back(tester);
      await doubleTap(tester, find.text('Monitor progress'));
      expect(find.byType(ProgressMonitoringView), findsOneWidget);
      expect(screen, findsNothing);
    });
  });

  testWidgets('Shows the Figma 5.9 text in order, without extras', (
    tester,
  ) async {
    await openHistory(tester);
    final Iterable<Text> texts = tester.widgetList<Text>(
      find.descendant(of: page, matching: find.byType(Text)),
    );
    expect(
      [for (final text in texts) text.data],
      [
        'Incident History',
        'Identity theft',
        'ITP-2026-0122 · Ana Reyes',
        for (final event in events) ...event,
      ],
    );
    // 5.9 has no heading, INC number or status pill.
    expect(find.text('Timeline'), findsNothing);
    expect(find.text('INC-00122'), findsNothing);
    expect(find.text('Verified'), findsNothing);
    expect(find.descendant(of: bar, matching: returnButton), findsOneWidget);
  });

  test('It reuses the 5.8 events, unchanged', () {
    expect(sampleProgressEvents.keys, ['INC-00122']);
    expect([
      for (final event in sampleProgressEvents['INC-00122']!)
        [event.title, event.description, event.detailsLabel],
    ], events);
  });

  testWidgets('Event titles are 13 px semibold', (tester) async {
    await openHistory(tester);
    for (final event in events) {
      final TextStyle style = tester
          .widget<Text>(find.text(event.first))
          .style!;
      expect(style.fontSize, 13);
      expect(style.fontWeight, FontWeight.w600);
    }
  });

  group('Return to dashboard', () {
    testWidgets('Is an enabled, readable Secondary button', (tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await openHistory(tester);
      final ActionButton button = tester.widget<ActionButton>(returnButton);
      expect(button.kind, ActionKind.secondary);
      expect(button.onTap, isNotNull);
      final Material surface = tester.widget<Material>(
        find.descendant(of: returnButton, matching: find.byType(Material)),
      );
      expect(surface.color, AppColors.pureWhite);
      expect(
        contrast(
          tester.widget<Text>(find.text('Return to dashboard')).style!.color!,
          AppColors.pureWhite,
        ),
        greaterThan(4.5),
      );
      expect(
        tester.getSemantics(returnButton),
        isSemantics(
          label: 'Return to dashboard',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      // 51 tall with Inter; the wider test font may wrap the label.
      expect(tester.getSize(returnButton).width, 358);
      expect(tester.getSize(returnButton).height, greaterThanOrEqualTo(51));
      handle.dispose();
    });

    testWidgets('A double tap leaves exactly one dashboard', (tester) async {
      await openHistory(tester);
      await doubleTap(tester, returnButton);
      expectOnlyDashboard();
      expect(
        find.byType(PersonnelDashboardView, skipOffstage: false),
        findsOneWidget,
      );
      // The dashboard still works afterwards.
      await doubleTap(tester, inNav('Records'));
      expect(find.byType(IncidentRecordsView), findsOneWidget);
      await back(tester);
      expectOnlyDashboard();
    });
  });

  testWidgets('Screen readers hear the header, each event and the bar', (
    tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await openHistory(tester);
    final SemanticsNode header = tester.getSemantics(
      find.text('Identity theft'),
    );
    expect(header.label, contains('ITP-2026-0122 · Ana Reyes'));
    for (final event in events) {
      final SemanticsNode node = tester.getSemantics(find.text(event.first));
      for (final String part in event) {
        expect(node.label, contains(part));
      }
    }
    expect(tester.getSemantics(bar), isSemantics(label: 'History actions'));
    handle.dispose();
  });

  testWidgets('The bar is fixed above the nav, and the page ends at it', (
    tester,
  ) async {
    await openHistory(tester);
    expect(find.descendant(of: page, matching: bar), findsNothing);
    expect(
      tester.getRect(bar).bottom,
      tester.getRect(find.byType(PersonnelBottomNav)).top,
    );
    expect(tester.getRect(page).bottom, tester.getRect(bar).top);
  });

  group('Tabs', () {
    final Map<String, Finder> tabs = {
      'Related': find.byType(RelatedIncidentsView),
      // The Access tab opens Figma 5.12 Personnel Access, not 6.10.
      'Access': find.byType(PersonnelAccessView),
    };

    tabs.forEach((label, page) {
      testWidgets('$label clears to the dashboard', (tester) async {
        await openHistory(tester);
        await doubleTap(tester, inNav(label));
        expect(page, findsOneWidget);
        await back(tester);
        expectOnlyDashboard();
      });
    });

    testWidgets('Reports clears to the dashboard', (tester) async {
      await openHistory(tester);
      await doubleTap(tester, inNav('Reports'));
      expect(find.byType(IncidentReportsView), findsOneWidget);
      await back(tester);
      expectOnlyDashboard();
    });

    testWidgets('Home returns to the dashboard', (tester) async {
      await openHistory(tester);
      await doubleTap(tester, inNav('Home'));
      expectOnlyDashboard();
    });

    testWidgets('Records is selected and stays here', (tester) async {
      await openHistory(tester);
      expect(
        tester
            .widget<PersonnelBottomNav>(find.byType(PersonnelBottomNav))
            .selectedTab,
        PersonnelTab.records,
      );
      await doubleTap(tester, inNav('Records'));
      expect(screen, findsOneWidget);
    });
  });

  group('Layout', () {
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

    screens.forEach((name, screenSize) {
      testWidgets('No overflow, and the last event is reachable: $name', (
        tester,
      ) async {
        await openHistory(
          tester,
          size: screenSize.$1,
          textScale: screenSize.$2,
        );
        expect(tester.takeException(), isNull);

        final Finder last = find.text(events.last.last);
        await tester.ensureVisible(last);
        await tester.pumpAndSettle();
        final double limit =
            find.descendant(of: page, matching: bar).evaluate().isEmpty
            ? tester.getRect(bar).top
            : tester.getRect(find.byType(PersonnelBottomNav)).top;
        expect(tester.getRect(last).bottom, lessThanOrEqualTo(limit));

        expect(tester.takeException(), isNull);
      });
    });

    for (final (Size size, double scale) in [
      (const Size(390, 844), 1.0),
      (const Size(320, 568), 2.0),
    ]) {
      testWidgets('The rail and dots stay aligned and no word breaks: '
          '${size.width} at ${scale}x', (tester) async {
        await loadInter(tester);
        await openHistory(tester, size: size, textScale: scale);
        expect(tester.takeException(), isNull);

        final List<Rect> dotRects = dots(tester);
        expect(dotRects, hasLength(events.length));
        final Rect railRect = rail(tester);
        for (int i = 0; i < events.length; i++) {
          final Rect dot = dotRects[i];
          // The rail runs through the middle of every dot.
          expect(railRect.center.dx, closeTo(dot.center.dx, 0.01));
          expect(railRect.top, lessThanOrEqualTo(dot.center.dy));
          expect(railRect.bottom, greaterThanOrEqualTo(dot.center.dy));
          // Each dot sits beside its own title, even when text wraps.
          expect(
            dot.top,
            closeTo(tester.getRect(find.text(events[i].first)).top + 3, 0.5),
          );
        }

        for (final element
            in find
                .descendant(
                  of: find.byType(ProgressTimeline),
                  matching: find.byType(Text),
                )
                .evaluate()) {
          final RenderParagraph paragraph =
              element.renderObject! as RenderParagraph;
          for (final word in (element.widget as Text).data!.split(' ')) {
            final TextPainter painter = TextPainter(
              text: TextSpan(text: word, style: paragraph.text.style),
              textScaler: paragraph.textScaler,
              textDirection: TextDirection.ltr,
            )..layout();
            expect(
              painter.width,
              lessThanOrEqualTo(paragraph.size.width + 0.01),
              reason: word,
            );
            painter.dispose();
          }
        }
      });
    }
  });
}
