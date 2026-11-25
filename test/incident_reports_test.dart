import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_router.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/app/app_theme.dart';
import 'package:itraceph/shared/constants/app_colors.dart';
import 'package:itraceph/shared/widgets/personnel_bottom_nav.dart';
import 'package:itraceph/slot5_incident_management/views/incident_reports_view.dart';
import 'package:itraceph/slot5_incident_management/views/personnel_dashboard_view.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/report_card.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/report_filter_chip.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/report_list_card.dart';

const List<String> allIds = ['0124', '0123', '0122', '0121', '0119', '0115'];

final Finder searchField = find.byType(TextField);
final Finder empty = find.text('No reports found');
final Finder reports = find.byType(IncidentReportsView);

Finder inNav(String label) => find.descendant(
  of: find.byType(PersonnelBottomNav),
  matching: find.text(label),
);

Finder chip(String label) => find.widgetWithText(ReportFilterChip, label);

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

Future<void> openReports(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  await openDashboard(tester, size: size, textScale: textScale);
  await tester.tap(inNav('Reports'));
  await tester.pumpAndSettle();
  expect(reports, findsOneWidget);
}

Future<void> back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

Future<void> tapAndSettle(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> search(WidgetTester tester, String text) async {
  await tester.enterText(searchField, text);
  await tester.pumpAndSettle();
}

/// Last four digits of each report shown, in order.
List<String> shownIds(WidgetTester tester) => [
  for (final card in tester.widgetList<ReportListCard>(
    find.byType(ReportListCard),
  ))
    card.report.reference.split('-').last,
];

List<String> selectedChips(WidgetTester tester) => [
  for (final chip in tester.widgetList<ReportFilterChip>(
    find.byType(ReportFilterChip),
  ))
    if (chip.isSelected) chip.label,
];

void expectResults(WidgetTester tester, List<String> ids) {
  expect(shownIds(tester), ids);
  expect(empty, ids.isEmpty ? findsOneWidget : findsNothing);
}

/// There must be exactly one dashboard and no reports page.
void expectOnDashboard() {
  expect(find.byType(PersonnelDashboardView), findsOneWidget);
  expect(
    find.byType(PersonnelDashboardView, skipOffstage: false),
    findsOneWidget,
  );
  expect(find.byType(IncidentReportsView, skipOffstage: false), findsNothing);
}

void main() {
  group('Navigation', () {
    final Map<String, Finder> entries = {
      'Reports tab': inNav('Reports'),
      'View & Review Reports': find.text('View & Review Reports'),
      'See all': find.text('See all'),
    };

    entries.forEach((name, target) {
      testWidgets('$name opens the reports once, and back returns', (
        tester,
      ) async {
        await openDashboard(tester);
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.tap(target, warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(reports, findsOneWidget);

        await back(tester);
        expectOnDashboard();
      });
    });

    testWidgets('Home returns to the one dashboard, which still responds', (
      tester,
    ) async {
      await openReports(tester);
      await tester.tap(inNav('Home'));
      await tester.tap(inNav('Home'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expectOnDashboard();

      await tester.tap(inNav('Reports'));
      await tester.pumpAndSettle();
      expect(reports, findsOneWidget);
    });

    testWidgets('Reports tab is selected and stays here', (tester) async {
      await openReports(tester);
      expect(
        tester
            .widget<PersonnelBottomNav>(find.byType(PersonnelBottomNav))
            .selectedTab,
        PersonnelTab.reports,
      );
      await tester.tap(inNav('Reports'));
      await tester.pumpAndSettle();
      expect(reports, findsOneWidget);
    });

    const Map<String, String> tabs = {
      'Records': 'Incident Records',
      'Related': 'Related Incidents',
      'Access': 'Manage Evidence & Access',
    };

    tabs.forEach((label, title) {
      testWidgets('$label replaces this tab, with the dashboard underneath', (
        tester,
      ) async {
        await openReports(tester);
        await tester.tap(inNav(label));
        await tester.tap(inNav(label), warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(find.widgetWithText(AppBar, title), findsOneWidget);
        expect(find.text('Not implemented yet'), findsOneWidget);

        await back(tester);
        expectOnDashboard();

        // The dashboard must still open tabs afterwards.
        await tester.tap(inNav('Reports'));
        await tester.pumpAndSettle();
        expect(reports, findsOneWidget);
      });
    });

    // The first report has a real detail screen, tested separately.
    for (int i = 1; i < allIds.length; i++) {
      testWidgets('Review Report opens the placeholder once: ${allIds[i]}', (
        tester,
      ) async {
        await openReports(tester);
        final Finder link = find.text('Review Report').at(i);
        await tester.ensureVisible(link);
        await tester.pumpAndSettle();
        await tester.tap(link);
        await tester.tap(link, warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(find.widgetWithText(AppBar, 'Report Detail'), findsOneWidget);
        expect(find.text('Not implemented yet'), findsOneWidget);

        await back(tester);
        expect(reports, findsOneWidget);
      });
    }

    testWidgets('Only Review Report is tappable in a card', (tester) async {
      await openReports(tester);
      expect(
        find.descendant(
          of: find.byType(ReportListCard),
          matching: find.bySubtype<InkResponse>(),
        ),
        findsNWidgets(allIds.length),
      );
    });

    testWidgets('Filter and search stay after Report Detail', (tester) async {
      await openReports(tester);
      await tapAndSettle(tester, chip('Verified'));
      await search(tester, 'identity');
      await tapAndSettle(tester, find.text('Review Report'));
      await back(tester);

      expect(selectedChips(tester), ['Verified']);
      expect(find.text('identity'), findsOneWidget);
      expectResults(tester, ['0122']);
    });

    testWidgets('Filter and search reset when opened again', (tester) async {
      await openReports(tester);
      await tapAndSettle(tester, chip('Verified'));
      await search(tester, 'identity');
      await back(tester);

      await tester.tap(inNav('Reports'));
      await tester.pumpAndSettle();
      expect(selectedChips(tester), ['All']);
      expect(find.text('identity'), findsNothing);
      expectResults(tester, allIds);
    });
  });

  group('Content', () {
    const List<List<String>> cards = [
      [
        'Online selling scam',
        'New',
        'Online selling scam',
        'Paid ₱4,800 via e-wallet for a pre-loved camera. Seller blocked me '
            'right after payment and stopped replying.',
        'ITP-2026-0124 · Nov 21, 2026 · Gabrielle Lim',
        '4 files · Priority: High',
        'Review Report',
      ],
      [
        'Phishing or fake link',
        'Needs information',
        'Phishing link',
        'Received an SMS saying my bank account was locked and clicked the '
            'link. Entered my login details.',
        'ITP-2026-0123 · Nov 20, 2026 · Marco Dela Cruz',
        '2 files',
        'Review Report',
      ],
      [
        'Identity theft',
        'Verified',
        'Identity theft',
        'Someone opened a loan app account using my name and government ID.',
        'ITP-2026-0122 · Nov 19, 2026 · Ana Reyes',
        '3 files · Priority: High',
        'Review Report',
      ],
      [
        'Investment scam',
        'Verified',
        'Investment scam',
        'Invited into a crypto group promising 30% weekly returns. Lost '
            '₱25,000.',
        'ITP-2026-0121 · Nov 18, 2026 · Paolo Santos',
        '5 files',
        'Review Report',
      ],
      [
        'Online selling scam',
        'Rejected',
        'Duplicate scam report',
        'Same incident as an earlier report. No new details.',
        'ITP-2026-0119 · Nov 15, 2026 · Liza Tan',
        '0 files',
        'Review Report',
      ],
      [
        'Identity theft',
        'Closed',
        'Hacked social account',
        'Account taken over after a fake login page.',
        'ITP-2026-0115 · Nov 10, 2026 · Jon Bautista',
        '2 files',
        'Review Report',
      ],
    ];

    testWidgets('Matches the Figma text in order', (tester) async {
      await openReports(tester);
      for (final text in [
        'Incident Reports',
        'Review and manage submitted reports',
        'Search ID, title, user or category',
      ]) {
        expect(find.text(text), findsOneWidget);
      }
      expect(
        [
          for (final chip in tester.widgetList<ReportFilterChip>(
            find.byType(ReportFilterChip),
          ))
            chip.label,
        ],
        [
          'All',
          'New',
          'Needs information',
          'Under review',
          'Verified',
          'Resolved',
          'Rejected',
          'Closed',
        ],
      );
      for (int i = 0; i < cards.length; i++) {
        final Iterable<Text> texts = tester.widgetList<Text>(
          find.descendant(
            of: find.byType(ReportListCard).at(i),
            matching: find.byType(Text),
          ),
        );
        expect([for (final text in texts) text.data], cards[i]);
      }
    });

    testWidgets('Dashboard keeps its four reports and short category', (
      tester,
    ) async {
      await openDashboard(tester);
      expect(find.byType(ReportCard), findsNWidgets(4));
      expect(
        find.text('Phishing · Nov 20, 2026 · Marco Dela Cruz'),
        findsOneWidget,
      );
      expect(find.textContaining('0119'), findsNothing);
    });

    testWidgets('Search box matches the Figma size', (tester) async {
      await openReports(tester);
      final Rect box = tester.getRect(searchField);
      expect(box.width, closeTo(358, 0.1));
      expect(box.height, closeTo(42, 0.5));
      expect(
        tester.getRect(find.byType(EditableText)).left,
        closeTo(52.5, 0.5),
      );
    });
  });

  group('Filters', () {
    const Map<String, List<String>> filters = {
      'New': ['0124'],
      'Needs information': ['0123'],
      'Under review': [],
      'Verified': ['0122', '0121'],
      'Resolved': [],
      'Rejected': ['0119'],
      'Closed': ['0115'],
    };

    testWidgets('All is selected first', (tester) async {
      await openReports(tester);
      expect(selectedChips(tester), ['All']);
      expectResults(tester, allIds);
    });

    filters.forEach((label, ids) {
      testWidgets('$label shows its reports, and All restores them', (
        tester,
      ) async {
        await openReports(tester);
        await tapAndSettle(tester, chip(label));
        expect(selectedChips(tester), [label]);
        expectResults(tester, ids);

        await tapAndSettle(tester, chip('All'));
        expect(selectedChips(tester), ['All']);
        expectResults(tester, allIds);
      });
    });

    testWidgets('Switches directly between filters', (tester) async {
      await openReports(tester);
      for (final MapEntry(key: label, value: ids) in filters.entries) {
        await tapAndSettle(tester, chip(label));
        expectResults(tester, ids);
      }
    });

    testWidgets('Only the selected chip has the active colors', (tester) async {
      await openReports(tester);
      await tapAndSettle(tester, chip('New'));
      Color? color(String label) => tester
          .widget<Material>(
            find.descendant(of: chip(label), matching: find.byType(Material)),
          )
          .color;
      expect(color('New'), AppColors.blushPink);
      expect(color('All'), AppColors.pureWhite);
    });
  });

  group('Search', () {
    const Map<String, List<String>> searches = {
      'ITP-2026-0119': ['0119'],
      '0115': ['0115'],
      'hacked social': ['0115'],
      'gabrielle': ['0124'],
      'LIZA TAN': ['0119'],
      'fake link': ['0123'],
      'identity theft': ['0122', '0115'],
      'online selling': ['0124', '0119'],
      '  investment  ': ['0121'],
      // Only the four fields are searched, not the description.
      'camera': [],
      'no such report': [],
      // Symbols are plain text, not patterns.
      '.*': [],
      '   ': allIds,
    };

    searches.forEach((text, ids) {
      testWidgets('"$text" finds ${ids.length}', (tester) async {
        await openReports(tester);
        await search(tester, text);
        expectResults(tester, ids);

        await search(tester, '');
        expectResults(tester, allIds);
      });
    });

    testWidgets('Combines with the filter, in either order', (tester) async {
      await openReports(tester);
      await search(tester, 'identity');
      expectResults(tester, ['0122', '0115']);

      await tapAndSettle(tester, chip('Closed'));
      expectResults(tester, ['0115']);
      await tapAndSettle(tester, chip('New'));
      expectResults(tester, []);

      await search(tester, 'online');
      expectResults(tester, ['0124']);
      await tapAndSettle(tester, chip('All'));
      expectResults(tester, ['0124', '0119']);
      await search(tester, '');
      expectResults(tester, allIds);
    });

    testWidgets('Has no clear button', (tester) async {
      await openReports(tester);
      await search(tester, 'identity');
      expect(
        find.descendant(
          of: searchField,
          matching: find.bySubtype<InkResponse>(),
        ),
        findsNothing,
      );
    });
  });

  group('Layout', () {
    testWidgets('Usable with the keyboard open', (tester) async {
      await openReports(tester, size: const Size(360, 640));
      await tester.tap(searchField);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await search(tester, 'identity');
      expect(tester.getRect(searchField).bottom, lessThan(640 - 300));

      final Finder last = find.text('Review Report').last;
      await tester.ensureVisible(last);
      await tester.pumpAndSettle();
      expect(tester.getRect(last).bottom, lessThanOrEqualTo(640 - 300));
      await tester.tap(last);
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Report Detail'), findsOneWidget);
    });

    testWidgets('The whole page scrolls, and the chips scroll sideways', (
      tester,
    ) async {
      await openReports(tester);
      final double titleTop = tester
          .getTopLeft(find.text('Incident Reports'))
          .dy;
      await tester.drag(
        find.byType(ReportListCard).first,
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('Incident Reports')).dy,
        lessThan(titleTop),
      );

      await tester.ensureVisible(chip('All'));
      await tester.pumpAndSettle();
      await tester.drag(chip('New'), const Offset(-1000, 0));
      await tester.pumpAndSettle();
      expect(tester.getRect(chip('Closed')).right, lessThanOrEqualTo(374.1));
    });

    const Map<String, (Size, double)> screens = {
      '390x844': (Size(390, 844), 1),
      '412x915': (Size(412, 915), 1),
      '360x640': (Size(360, 640), 1),
      '320x568': (Size(320, 568), 1),
      'large text': (Size(390, 844), 1.5),
    };

    screens.forEach((name, screen) {
      testWidgets('No overflow, and the last card clears the nav: $name', (
        tester,
      ) async {
        await openReports(tester, size: screen.$1, textScale: screen.$2);
        for (final label in ['Under review', 'Verified', 'Closed', 'All']) {
          await tapAndSettle(tester, chip(label));
          expect(tester.takeException(), isNull);
        }

        await tester.ensureVisible(find.byType(ReportListCard).last);
        await tester.pumpAndSettle();
        expect(
          tester.getRect(find.byType(ReportListCard).last).bottom,
          lessThanOrEqualTo(
            tester.getRect(find.byType(PersonnelBottomNav)).top,
          ),
        );
      });
    });
  });
}
