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
import 'package:itraceph/shared/widgets/personnel_top_bar.dart';
import 'package:itraceph/slot5_incident_management/models/report_details.dart';
import 'package:itraceph/slot5_incident_management/models/sample_personnel_data.dart';
import 'package:itraceph/slot5_incident_management/models/sample_report_details.dart';
import 'package:itraceph/slot5_incident_management/views/incident_records_view.dart';
import 'package:itraceph/slot5_incident_management/views/incident_reports_view.dart';
import 'package:itraceph/slot5_incident_management/views/personnel_dashboard_view.dart';
import 'package:itraceph/slot5_incident_management/views/report_detail_view.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/action_button.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/bottom_action_bar.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/evidence_tile.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/report_filter_chip.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/report_list_card.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/report_summary_card.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/reporter_card.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/related_incidents_view.dart';
import 'package:itraceph/slot5_incident_management/views/personnel_access_view.dart';

final Finder detail = find.byType(ReportDetailView);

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
          const RouteSettings(name: AppRoutes.personnelDashboard),
        ),
      ],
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

/// Opens ITP-2026-0124 from the dashboard.
Future<void> openDetail(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  await openDashboard(tester, size: size, textScale: textScale);
  await doubleTap(tester, find.text('Review Report').first);
  expect(detail, findsOneWidget);
}

/// Opens ITP-2026-0124 from the report list.
Future<void> openDetailFromList(WidgetTester tester) async {
  await openDashboard(tester);
  await doubleTap(tester, inNav('Reports'));
  await doubleTap(tester, find.text('Review Report').first);
  expect(detail, findsOneWidget);
}

/// Exactly one dashboard, with nothing left above or hidden.
void expectOnlyDashboard() {
  expect(find.byType(PersonnelDashboardView), findsOneWidget);
  for (final Type page in [IncidentReportsView, ReportDetailView]) {
    expect(find.byType(page, skipOffstage: false), findsNothing);
  }
  expect(
    find.byType(PersonnelDashboardView, skipOffstage: false),
    findsOneWidget,
  );
}

/// The dashboard must still open its tabs and reports.
Future<void> expectDashboardResponds(WidgetTester tester) async {
  await doubleTap(tester, inNav('Records'));
  expect(find.byType(IncidentRecordsView), findsOneWidget);
  await back(tester);
  await doubleTap(tester, find.text('Review Report').first);
  expect(detail, findsOneWidget);
  await back(tester);
  expectOnlyDashboard();
}

double contrast(Color a, Color b) {
  final List<double> l = [a.computeLuminance(), b.computeLuminance()]..sort();
  return (l.last + 0.05) / (l.first + 0.05);
}

/// The test font is much wider than Inter, so word widths are measured with
/// the bundled Inter font.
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

void main() {
  group('Opening', () {
    testWidgets('From the dashboard, and both back actions return', (
      tester,
    ) async {
      await openDetail(tester);
      await tester.tap(backArrow);
      await tester.pumpAndSettle();
      expectOnlyDashboard();

      await doubleTap(tester, find.text('Review Report').first);
      expect(detail, findsOneWidget);
      await back(tester);
      expectOnlyDashboard();
    });

    testWidgets('From the list, and back keeps its filter and search', (
      tester,
    ) async {
      await openDashboard(tester);
      await doubleTap(tester, inNav('Reports'));
      await tester.tap(find.widgetWithText(ReportFilterChip, 'New'));
      await tester.enterText(find.byType(TextField), 'gabrielle');
      await tester.pumpAndSettle();
      await doubleTap(tester, find.text('Review Report'));
      expect(detail, findsOneWidget);

      // The arrow is Figma's Back to Home; the system Back returns here.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(IncidentReportsView), findsOneWidget);
      expect(find.text('gabrielle'), findsOneWidget);
      expect(find.byType(ReportListCard), findsOneWidget);
      expect(
        tester
            .widgetList<ReportFilterChip>(find.byType(ReportFilterChip))
            .singleWhere((chip) => chip.isSelected)
            .label,
        'New',
      );
    });

    testWidgets('Missing or unknown reports show a safe placeholder', (
      tester,
    ) async {
      for (final Object? argument in [null, 'ITP-0000', 42, 'ITP-2026-0123']) {
        await tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            onGenerateRoute: AppRouter.onGenerateRoute,
            onGenerateInitialRoutes: (_) => [
              AppRouter.onGenerateRoute(
                RouteSettings(
                  name: AppRoutes.reportDetail,
                  arguments: argument,
                ),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(detail, findsNothing);
        expect(find.widgetWithText(AppBar, 'Report Detail'), findsOneWidget);
      }
    });

    test('Sample details exist only for 0124, which is a real report', () {
      expect(sampleReportDetails.keys, ['ITP-2026-0124']);
      for (final MapEntry(key: key, value: value)
          in sampleReportDetails.entries) {
        expect(value.reference, key);
        expect(
          sampleReports.where((report) => report.reference == key),
          hasLength(1),
        );
      }
    });
  });

  testWidgets('Matches the Figma text', (tester) async {
    await openDetail(tester);
    List<String?> textsIn(Type type) => [
      for (final text in tester.widgetList<Text>(
        find.descendant(of: find.byType(type), matching: find.byType(Text)),
      ))
        text.data,
    ];

    expect(textsIn(PersonnelTopBar), ['ITP-2026-0124']);
    expect(textsIn(ReportSummaryCard), [
      'Online selling scam',
      'New',
      'Online selling scam · Submitted Nov 21, 2026',
      'Paid ₱4,800 via e-wallet for a pre-loved camera. Seller blocked me '
          'right after payment and stopped replying.',
      'When',
      'Nov 21, 2026, 8:15 PM',
      'Where',
      'Facebook Marketplace, Quezon City',
    ]);
    expect(textsIn(ReporterCard), [
      'Gabrielle Lim',
      'gabrielle.lim@email.com',
      '+63 917 123 4567',
      'Reporting User · Verified email',
    ]);
    expect(textsIn(EvidenceTile), [
      'Chat screenshot',
      'Payment receipt',
      'Seller profile',
      '+1 more',
    ]);
    // The main action first.
    expect(
      [
        for (final button in tester.widgetList<ActionButton>(
          find.byType(ActionButton),
        ))
          (button.label, button.kind),
      ],
      [
        ('Verify Report', ActionKind.primary),
        ('Request Additional Information', ActionKind.secondary),
        ('Reject Report', ActionKind.destructive),
        ('View incident history', ActionKind.quiet),
      ],
    );
    for (final text in ['Reporting user', 'Evidence (4)', 'Review all']) {
      expect(find.text(text), findsOneWidget);
    }
    // The heading is gone; screen readers get it from the action group.
    expect(find.text('Review actions'), findsNothing);
  });

  const Map<String, String> actions = {
    'Request Additional Information': 'Request Additional Information',
    'Reject Report': 'Reject Report',
    'View incident history': 'Incident History',
  };

  actions.forEach((label, title) {
    testWidgets('$label opens its placeholder once, and back returns', (
      tester,
    ) async {
      await openDetail(tester);
      await doubleTap(tester, find.text(label));
      expect(find.widgetWithText(AppBar, title), findsOneWidget);
      expect(find.text('Not implemented yet'), findsOneWidget);

      await back(tester);
      expect(detail, findsOneWidget);
    });
  });

  testWidgets('Only the arrow, link and buttons are tappable', (
    tester,
  ) async {
    await openDetail(tester);
    for (final Type type in [ReportSummaryCard, ReporterCard, EvidenceTile]) {
      expect(
        find.descendant(
          of: find.byType(type),
          matching: find.bySubtype<InkResponse>(),
        ),
        findsNothing,
      );
    }
    // The Back to Home arrow and "Review all" in the page, four actions in
    // the bar. Figma 5.3 has no separate Home icon. The nav is counted
    // separately.
    final int all = find
        .descendant(
          of: find.byType(ReportDetailView),
          matching: find.bySubtype<InkResponse>(),
        )
        .evaluate()
        .length;
    final int nav = find
        .descendant(
          of: find.byType(PersonnelBottomNav),
          matching: find.bySubtype<InkResponse>(),
        )
        .evaluate()
        .length;
    expect(all - nav, 6);
  });

  group('Action bar', () {
    final Finder bar = find.byType(BottomActionBar);
    final Finder page = find.descendant(
      of: find.byType(ReportDetailView),
      matching: find.byType(SingleChildScrollView),
    );

    bool isFixed(WidgetTester tester) =>
        find.descendant(of: page, matching: bar).evaluate().isEmpty;

    testWidgets('Is fixed above the nav on a tall phone, in order', (
      tester,
    ) async {
      await openDetail(tester);
      expect(bar, findsOneWidget);
      expect(isFixed(tester), isTrue);
      final Rect barRect = tester.getRect(bar);
      expect(
        barRect.bottom,
        tester.getRect(find.byType(PersonnelBottomNav)).top,
      );
      // The page ends where the bar starts, so the bar covers nothing.
      expect(tester.getRect(page).bottom, barRect.top);
      expect(
        [
          for (final button in tester.widgetList<ActionButton>(
            find.descendant(of: bar, matching: find.byType(ActionButton)),
          ))
            (button.label, button.kind),
        ],
        [
          ('Verify Report', ActionKind.primary),
          ('Request Additional Information', ActionKind.secondary),
          ('Reject Report', ActionKind.destructive),
          ('View incident history', ActionKind.quiet),
        ],
      );
    });

    testWidgets('Screen readers hear "Review actions" for the group', (
      tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await openDetail(tester);
      expect(tester.getSemantics(bar), isSemantics(label: 'Review actions'));
      handle.dispose();
    });

    for (final (Size size, double scale) in [
      (const Size(390, 844), 1.0),
      (const Size(320, 568), 1.0),
      (const Size(390, 844), 1.5),
      (const Size(844, 390), 1.0),
    ]) {
      testWidgets('Fixed only while the page keeps half the space: '
          '${size.width.toInt()}x${size.height.toInt()} at ${scale}x', (
        tester,
      ) async {
        await openDetail(tester, size: size, textScale: scale);
        final double available =
            tester.getRect(find.byType(PersonnelBottomNav)).top -
            tester.getTopLeft(page).dy;
        if (isFixed(tester)) {
          expect(tester.getSize(bar).height, lessThanOrEqualTo(available / 2));
        } else {
          // Inline: the same buttons follow the evidence, inside the page.
          expect(find.descendant(of: page, matching: bar), findsOneWidget);
          expect(
            tester.getTopLeft(find.byType(ActionButton).first).dy,
            tester.getRect(find.byType(EvidenceTile).last).bottom + 16,
          );
        }
      });
    }

    testWidgets('Short screens put the actions at the end of the page', (
      tester,
    ) async {
      await openDetail(tester, size: const Size(844, 390));
      expect(isFixed(tester), isFalse);
      await doubleTap(tester, find.text('Request Additional Information'));
      expect(
        find.widgetWithText(AppBar, 'Request Additional Information'),
        findsOneWidget,
      );
    });
  });

  group('Tabs', () {
    final Map<String, Future<void> Function(WidgetTester)> entries = {
      'dashboard': openDetail,
      'list': openDetailFromList,
    };
    final Map<String, Finder> tabs = {
      'Related': find.byType(RelatedIncidentsView),
      // The Access tab opens Figma 5.12 Personnel Access, not 6.10.
      'Access': find.byType(PersonnelAccessView),
    };

    entries.forEach((from, open) {
      tabs.forEach((label, page) {
        testWidgets('$label, opened from the $from, clears to the dashboard', (
          tester,
        ) async {
          await open(tester);
          await doubleTap(tester, inNav(label));
          expect(page, findsOneWidget);
          for (final Type page in [IncidentReportsView, ReportDetailView]) {
            expect(find.byType(page, skipOffstage: false), findsNothing);
          }

          await back(tester);
          expectOnlyDashboard();
          await expectDashboardResponds(tester);
        });
      });

      testWidgets('Home, opened from the $from, returns to the dashboard', (
        tester,
      ) async {
        await open(tester);
        await doubleTap(tester, inNav('Home'));
        expectOnlyDashboard();
        await expectDashboardResponds(tester);
      });
    });

    testWidgets('Reports is selected and stays here', (tester) async {
      await openDetailFromList(tester);
      expect(
        tester
            .widget<PersonnelBottomNav>(find.byType(PersonnelBottomNav))
            .selectedTab,
        PersonnelTab.reports,
      );
      await doubleTap(tester, inNav('Reports'));
      expect(detail, findsOneWidget);
    });
  });

  testWidgets('Buttons are full width and at least 48 tall', (tester) async {
    await openDetail(tester);
    for (int i = 0; i < 4; i++) {
      final Size size = tester.getSize(find.byType(ActionButton).at(i));
      expect(size.width, 358);
      expect(size.height, greaterThanOrEqualTo(48));
    }
    // Four tiles in one row (83.5 wide), or two rows of two if a word would
    // not fit. The test font is wider than Inter, so here it is two rows.
    final List<Size> tiles = [
      for (int i = 0; i < 4; i++)
        tester.getSize(find.byType(EvidenceTile).at(i)),
    ];
    expect(tiles.map((size) => size.width).toSet(), hasLength(1));
    expect(tiles.first.width, anyOf(83.5, 175));
    expect(tiles.first.height, 64);
  });

  testWidgets('Each style is readable, and Reject looks different', (
    tester,
  ) async {
    await openDetail(tester);
    final Map<String, (Color, Color)> colors = {
      for (final label in [
        'Verify Report',
        'Request Additional Information',
        'Reject Report',
        'View incident history',
      ])
        label: (
          tester
              .widget<Material>(
                find.descendant(
                  of: find.widgetWithText(ActionButton, label),
                  matching: find.byType(Material),
                ),
              )
              .color!,
          tester.widget<Text>(find.text(label)).style!.color!,
        ),
    };
    for (final MapEntry(key: label, value: (fill, text)) in colors.entries) {
      // The quiet button sits on the page background.
      final Color background = fill.a == 0 ? AppColors.mistWhite : fill;
      expect(contrast(text, background), greaterThan(4.5), reason: label);
    }
    expect(
      colors['Reject Report'],
      isNot(colors['Request Additional Information']),
    );
    expect(colors['Reject Report'], isNot(colors['Verify Report']));
  });

  testWidgets('"+1 more" counts the files without a tile', (tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await openDetail(tester);
    final ReportDetails details = sampleReportDetails['ITP-2026-0124']!;
    expect(details.evidenceFiles.length - details.evidenceLabels.length, 1);
    final Finder more = find.widgetWithText(EvidenceTile, '+1 more');
    expect(
      tester.getSemantics(more),
      isSemantics(label: '1 more file', hasTapAction: false),
    );
    // Not tappable: "Review all" is the only way to the files.
    expect(
      find.ancestor(of: more, matching: find.bySubtype<InkResponse>()),
      findsNothing,
    );
    handle.dispose();
  });

  for (final (Size size, double scale) in [
    (const Size(320, 568), 1.0),
    (const Size(320, 568), 1.5),
    (const Size(320, 568), 2.0),
    (const Size(390, 844), 1.5),
  ]) {
    testWidgets('Evidence tiles never break a word: '
        '${size.width} at ${scale}x', (tester) async {
      await loadInter(tester);
      await openDetail(tester, size: size, textScale: scale);
      expect(tester.takeException(), isNull);
      for (final element
          in find
              .descendant(
                of: find.byType(EvidenceTile),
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

  testWidgets('When and Where come from separate fields', (tester) async {
    await openDetail(tester);
    final ReportDetails details = sampleReportDetails['ITP-2026-0124']!;
    expect(details.incidentTime, 'Nov 21, 2026, 8:15 PM');
    expect(details.incidentPlace, 'Facebook Marketplace, Quezon City');
    expect(
      tester.getRect(find.text('When')).top,
      tester.getRect(find.text(details.incidentTime)).top,
    );
    expect(
      tester.getRect(find.text('Where')).top,
      tester.getRect(find.text(details.incidentPlace)).top,
    );
  });

  testWidgets('Evidence tiles use the more readable Deep Burgundy', (
    tester,
  ) async {
    await openDetail(tester);
    final Color text = tester
        .widget<Text>(find.text('Chat screenshot'))
        .style!
        .color!;
    expect(text, AppColors.deepBurgundy);
    expect(contrast(text, AppColors.blushPink), greaterThan(4.5));
  });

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

  screens.forEach((name, screen) {
    testWidgets('No overflow, and the last button clears the nav: $name', (
      tester,
    ) async {
      await openDetail(tester, size: screen.$1, textScale: screen.$2);
      expect(tester.takeException(), isNull);

      final double navTop = tester.getRect(find.byType(PersonnelBottomNav)).top;
      final Finder last = find.byType(ActionButton).last;
      await tester.ensureVisible(last);
      await tester.pumpAndSettle();
      expect(tester.getRect(last).bottom, lessThanOrEqualTo(navTop));

      // The last evidence tile can be scrolled fully into view, above the
      // bar when it is fixed.
      final Finder tile = find.byType(EvidenceTile).last;
      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
      final Finder bar = find.byType(BottomActionBar);
      final bool isInline = find
          .descendant(of: find.byType(SingleChildScrollView), matching: bar)
          .evaluate()
          .isNotEmpty;
      expect(
        tester.getRect(tile).bottom,
        lessThanOrEqualTo(isInline ? navTop : tester.getRect(bar).top),
      );
      expect(tester.takeException(), isNull);
    });
  });
}
