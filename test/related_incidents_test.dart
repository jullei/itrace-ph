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
import 'package:itraceph/shared/widgets/personnel_content_width.dart';
import 'package:itraceph/shared/widgets/personnel_top_bar.dart';
import 'package:itraceph/shared/widgets/route_placeholder.dart';
import 'package:itraceph/slot5_incident_management/views/incident_history_view.dart';
import 'package:itraceph/slot5_incident_management/views/incident_management_view.dart';
import 'package:itraceph/slot5_incident_management/views/incident_records_view.dart';
import 'package:itraceph/slot5_incident_management/views/incident_reports_view.dart';
import 'package:itraceph/slot5_incident_management/views/personnel_dashboard_view.dart';
import 'package:itraceph/slot5_incident_management/views/report_detail_view.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/small_button.dart';
import 'package:itraceph/slot6_access_control_connection_detection/controllers/related_links_scope.dart';
import 'package:itraceph/slot6_access_control_connection_detection/controllers/related_links_session.dart';
import 'package:itraceph/slot6_access_control_connection_detection/models/match_confidence.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/related_incidents_view.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/widgets/confidence_pill.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/widgets/link_summary_card.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/widgets/no_links_card.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/widgets/suggestion_card.dart';

import 'earlier_management_helpers.dart';

final Finder screen = find.byType(RelatedIncidentsView);

Finder inNav(String label) => find.descendant(
  of: find.byType(PersonnelBottomNav),
  matching: find.text(label),
);

/// Every Slot 5 page that could be left hidden under 6.1.
const List<Type> slot5Pages = [
  IncidentReportsView,
  IncidentRecordsView,
  ReportDetailView,
  IncidentManagementView,
  IncidentHistoryView,
];

/// Opens the dashboard. Unless [withScope] is false, a fresh session is
/// shared through RelatedLinksScope, as ITraceApp does.
Future<RelatedLinksSession> openDashboard(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
  bool withScope = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  final RelatedLinksSession session = RelatedLinksSession();
  addTearDown(session.dispose);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      onGenerateRoute: AppRouter.onGenerateRoute,
      onGenerateInitialRoutes: (_) => [
        AppRouter.onGenerateRoute(
          const RouteSettings(name: AppRoutes.personnelDashboard),
        ),
      ],
      builder: withScope
          ? (context, child) =>
                RelatedLinksScope(session: session, child: child!)
          : null,
    ),
  );
  await tester.pumpAndSettle();
  return session;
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

Future<RelatedLinksSession> openRelated(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  final RelatedLinksSession session = await openDashboard(
    tester,
    size: size,
    textScale: textScale,
  );
  await doubleTap(tester, inNav('Related'));
  expect(screen, findsOneWidget);
  return session;
}

/// One dashboard, with 6.1 open above it and no Slot 5 page hidden between.
void expectRelatedAboveOneDashboard() {
  expect(screen, findsOneWidget);
  expect(
    find.byType(PersonnelDashboardView, skipOffstage: false),
    findsOneWidget,
  );
  for (final Type page in slot5Pages) {
    expect(find.byType(page, skipOffstage: false), findsNothing);
  }
}

void expectOnlyDashboard() {
  expect(find.byType(PersonnelDashboardView), findsOneWidget);
  expect(
    find.byType(PersonnelDashboardView, skipOffstage: false),
    findsOneWidget,
  );
  expect(find.byType(RelatedIncidentsView, skipOffstage: false), findsNothing);
  for (final Type page in slot5Pages) {
    expect(find.byType(page, skipOffstage: false), findsNothing);
  }
}

Finder cardOf(String reference) =>
    find.widgetWithText(SuggestionCard, reference);

Finder compareIn(String reference) =>
    find.descendant(of: cardOf(reference), matching: find.byType(SmallButton));

/// The button's fill: Burgundy when filled, white when outlined.
Color compareFill(WidgetTester tester, String reference) => tester
    .widget<Material>(
      find
          .descendant(of: compareIn(reference), matching: find.byType(Material))
          .first,
    )
    .color!;

String headline(WidgetTester tester) {
  for (final text in [
    '3 possible links found',
    '2 possible links left',
    '1 possible link left',
    '0 possible links left',
  ]) {
    if (find.text(text).evaluate().isNotEmpty) return text;
  }
  return 'none';
}

/// No word on 6.1's content is split across two lines. A reference such as
/// ITP-2026-0098 may wrap after a hyphen, but each part stays whole.
///
/// The top bar is left out: the shared PersonnelTopBar can break a long
/// title word at 3x on narrow screens, on Slot 5 screens too.
void expectNoBrokenWords(WidgetTester tester) {
  final Iterable<Element> paragraphs = find
      .descendant(
        of: find.byType(PersonnelContentWidth),
        matching: find.byType(RichText),
      )
      .evaluate()
      .where(
        (element) => find
            .descendant(
              of: find.byType(PersonnelTopBar),
              matching: find.byWidget(element.widget),
            )
            .evaluate()
            .isEmpty,
      );
  expect(paragraphs, isNotEmpty);
  for (final element in paragraphs) {
    final RenderParagraph paragraph = element.renderObject! as RenderParagraph;
    final String text = paragraph.text.toPlainText();
    for (final match in RegExp(r'[^\s -]+').allMatches(text)) {
      final Set<double> tops = {
        for (final box in paragraph.getBoxesForSelection(
          TextSelection(baseOffset: match.start, extentOffset: match.end),
        ))
          box.top,
      };
      expect(
        tops,
        hasLength(1),
        reason: '"${match.group(0)}" broke across lines in "$text"',
      );
    }
  }
}

/// The test font is wider than Inter, so layout checks use the real font.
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
  group('Navigation', () {
    testWidgets('The Related tab opens 6.1 once, above one dashboard', (
      tester,
    ) async {
      await openRelated(tester);
      expectRelatedAboveOneDashboard();
      expect(
        tester
            .widget<PersonnelBottomNav>(find.byType(PersonnelBottomNav))
            .selectedTab,
        PersonnelTab.related,
      );

      await back(tester);
      expectOnlyDashboard();
    });

    testWidgets('"Identify Related Incidents" opens 6.1 once', (tester) async {
      await openDashboard(tester);
      await doubleTap(tester, find.text('Identify Related Incidents'));
      expectRelatedAboveOneDashboard();

      // Back with the arrow returns to the dashboard.
      await tester.tap(
        find.descendant(
          of: find.byType(PersonnelTopBar),
          matching: find.byType(InkResponse),
        ),
      );
      await tester.pumpAndSettle();
      expectOnlyDashboard();
    });

    final Map<String, Future<void> Function(WidgetTester)> deepPages = {
      '5.3 Report Detail': (tester) async {
        await doubleTap(tester, inNav('Reports'));
        await doubleTap(tester, find.text('Review Report').first);
        expect(find.byType(ReportDetailView), findsOneWidget);
      },
      '5.6 Incident Management': (tester) async {
        await doubleTap(tester, inNav('Records'));
        await openEarlierManagement(tester);
        expect(find.byType(IncidentManagementView), findsOneWidget);
      },
      '5.9 Incident History': (tester) async {
        await doubleTap(tester, inNav('Records'));
        await openEarlierManagement(tester);
        await doubleTap(tester, find.text('Incident history'));
        expect(find.byType(IncidentHistoryView), findsOneWidget);
      },
    };

    deepPages.forEach((name, open) {
      testWidgets('From $name, Related leaves only the dashboard below', (
        tester,
      ) async {
        await openDashboard(tester);
        await open(tester);
        await doubleTap(tester, inNav('Related'));
        expectRelatedAboveOneDashboard();

        await back(tester);
        expectOnlyDashboard();

        // The dashboard still responds.
        await doubleTap(tester, inNav('Related'));
        expectRelatedAboveOneDashboard();
      });
    });

    testWidgets('Related does nothing while 6.1 is open', (tester) async {
      await openRelated(tester);
      await doubleTap(tester, inNav('Related'));
      expectRelatedAboveOneDashboard();
      await back(tester);
      expectOnlyDashboard();
    });

    testWidgets('Other tabs clear to the dashboard', (tester) async {
      await openRelated(tester);
      await doubleTap(tester, inNav('Reports'));
      expect(find.byType(IncidentReportsView), findsOneWidget);
      expect(
        find.byType(RelatedIncidentsView, skipOffstage: false),
        findsNothing,
      );
      await back(tester);
      expectOnlyDashboard();

      await doubleTap(tester, inNav('Related'));
      await doubleTap(tester, inNav('Home'));
      expectOnlyDashboard();
    });

    testWidgets('It has a back arrow and no Home icon', (tester) async {
      await openRelated(tester);
      final PersonnelTopBar bar = tester.widget(find.byType(PersonnelTopBar));
      expect(bar.title, 'Related Incidents');
      expect(bar.onHome, isNull);
    });

    // ITP-2026-0098 has comparison data and opens the real Figma 6.2 screen,
    // tested in compare_reports_test.dart. The others keep a placeholder.
    const List<String> references = ['ITP-2026-0071', 'ITP-2026-0044'];

    for (final reference in references) {
      testWidgets('Compare on $reference opens the placeholder once', (
        tester,
      ) async {
        await openRelated(tester);
        await doubleTap(tester, compareIn(reference));

        expect(find.widgetWithText(AppBar, 'Compare Reports'), findsOneWidget);
        expect(find.text('Not implemented yet'), findsOneWidget);
        expect(find.byType(RoutePlaceholder), findsOneWidget);
        final RouteSettings settings = ModalRoute.of(
          tester.element(find.byType(RoutePlaceholder)),
        )!.settings;
        expect(settings.name, AppRoutes.compareReports);
        expect(settings.arguments, reference);

        await back(tester);
        expectRelatedAboveOneDashboard();
      });
    }
  });

  group('Content', () {
    testWidgets('The summary shows Figma 6.1 text', (tester) async {
      await openRelated(tester);
      expect(find.text('3 possible links found'), findsOneWidget);
      expect(find.text('For ITP-2026-0131 · Fake loan app'), findsOneWidget);
      // "Same link" is also a reason on a card, so look inside the summary.
      for (final chip in ['Same account', 'Same link', 'Nov 12']) {
        expect(
          find.descendant(
            of: find.byType(LinkSummaryCard),
            matching: find.text(chip),
          ),
          findsOneWidget,
        );
      }
      expect(find.text('Suggested related reports'), findsOneWidget);
      expect(find.text('By confidence'), findsOneWidget);
      // The designer's label is not part of the screen.
      expect(find.text('EMPTY STATE'), findsNothing);
      expect(find.byType(NoLinksCard), findsNothing);
    });

    testWidgets('Three suggestions, most likely first, with Figma text', (
      tester,
    ) async {
      await openRelated(tester);
      const expected = [
        (
          'ITP-2026-0098',
          'Instant loan fee scam · Nov 10',
          MatchConfidence.high,
          'Same account · Same link',
        ),
        (
          'ITP-2026-0071',
          'Loan app “release fee” · Nov 3',
          MatchConfidence.medium,
          'Same link',
        ),
        (
          'ITP-2026-0044',
          'Fake lender text message · Oct 21',
          MatchConfidence.low,
          'Similar name',
        ),
      ];

      expect(find.byType(SuggestionCard), findsNWidgets(3));
      double previousTop = -1;
      for (final (reference, meta, confidence, reasons) in expected) {
        final Finder card = cardOf(reference);
        expect(card, findsOneWidget);
        final double top = tester.getTopLeft(card).dy;
        expect(top, greaterThan(previousTop));
        previousTop = top;

        for (final text in [meta, reasons]) {
          expect(
            find.descendant(of: card, matching: find.text(text)),
            findsOneWidget,
          );
        }
        final ConfidencePill pill = tester.widget(
          find.descendant(of: card, matching: find.byType(ConfidencePill)),
        );
        expect(pill.confidence, confidence);
      }
    });

    testWidgets('Pill colors match Figma', (tester) async {
      await openRelated(tester);
      const colors = {
        'High': (AppColors.paleBlush, AppColors.deepBurgundy),
        'Medium': (AppColors.cream, AppColors.warningText),
        'Low': (AppColors.softGrey, AppColors.textMuted),
      };
      colors.forEach((label, pair) {
        final Finder pill = find.widgetWithText(ConfidencePill, label);
        final Container box = tester.widget(
          find.descendant(of: pill, matching: find.byType(Container)),
        );
        expect((box.decoration! as ShapeDecoration).color, pair.$1);
        expect(tester.widget<Text>(find.text(label)).style!.color, pair.$2);
      });
    });

    testWidgets('At normal size, references are not shrunk', (tester) async {
      await loadInter(tester);
      await openRelated(tester);
      for (final reference in [
        'ITP-2026-0098',
        'ITP-2026-0071',
        'ITP-2026-0044',
      ]) {
        final Finder text = find.descendant(
          of: cardOf(reference),
          matching: find.text(reference),
        );
        final Finder box = find.ancestor(
          of: text,
          matching: find.byType(FittedBox),
        );
        // The box is at least as wide as the text: no scaling.
        expect(
          tester.getSize(box).width,
          greaterThanOrEqualTo(tester.getSize(text).width),
        );
      }
    });

    testWidgets('Only High confidence has a filled Compare', (tester) async {
      await openRelated(tester);
      expect(compareFill(tester, 'ITP-2026-0098'), AppColors.burgundy);
      expect(compareFill(tester, 'ITP-2026-0071'), AppColors.pureWhite);
      expect(compareFill(tester, 'ITP-2026-0044'), AppColors.pureWhite);
    });
  });

  group('Session', () {
    testWidgets('Dismissed suggestions disappear, and come back on restore', (
      tester,
    ) async {
      final RelatedLinksSession session = await openRelated(tester);

      session.dismiss('ITP-2026-0098');
      await tester.pumpAndSettle();
      expect(headline(tester), '2 possible links left');
      expect(cardOf('ITP-2026-0098'), findsNothing);
      expect(find.byType(SuggestionCard), findsNWidgets(2));
      // As in Figma 6.5: the Medium suggestion is first, still outlined.
      expect(compareFill(tester, 'ITP-2026-0071'), AppColors.pureWhite);

      session.dismiss('ITP-2026-0071');
      await tester.pumpAndSettle();
      expect(headline(tester), '1 possible link left');

      session.restore('ITP-2026-0071');
      session.restore('ITP-2026-0098');
      await tester.pumpAndSettle();
      expect(headline(tester), '3 possible links found');
      expect(find.byType(SuggestionCard), findsNWidgets(3));
    });

    testWidgets('With none left, Figma 6.1 empty state is shown', (
      tester,
    ) async {
      final RelatedLinksSession session = await openRelated(tester);
      for (final reference in [
        'ITP-2026-0098',
        'ITP-2026-0071',
        'ITP-2026-0044',
      ]) {
        session.dismiss(reference);
      }
      await tester.pumpAndSettle();

      expect(headline(tester), '0 possible links left');
      expect(find.byType(SuggestionCard), findsNothing);
      expect(find.byType(SmallButton), findsNothing);
      expect(find.byType(NoLinksCard), findsOneWidget);
      expect(find.text('No related reports found'), findsOneWidget);
      expect(
        find.text(
          'Kept as a standalone report. It is checked again when new reports '
          'arrive.',
        ),
        findsOneWidget,
      );
      expect(find.text('EMPTY STATE'), findsNothing);
    });

    testWidgets('The shared session survives leaving and reopening 6.1', (
      tester,
    ) async {
      final RelatedLinksSession session = await openRelated(tester);
      session.dismiss('ITP-2026-0044');
      await tester.pumpAndSettle();

      await doubleTap(tester, inNav('Home'));
      expectOnlyDashboard();
      await doubleTap(tester, find.text('Identify Related Incidents'));
      expect(headline(tester), '2 possible links left');
      expect(cardOf('ITP-2026-0044'), findsNothing);

      // Closing 6.1 did not dispose the shared session: it still works.
      await back(tester);
      session.restore('ITP-2026-0044');
      expect(session.isDismissed('ITP-2026-0044'), isFalse);
    });

    testWidgets('Without a scope, each 6.1 uses its own fresh session', (
      tester,
    ) async {
      await openDashboard(tester, withScope: false);
      await doubleTap(tester, inNav('Related'));
      expect(headline(tester), '3 possible links found');
      await back(tester);
      expectOnlyDashboard();
      // Its own session was disposed with it, without errors.
      expect(tester.takeException(), isNull);
      await doubleTap(tester, inNav('Related'));
      expect(headline(tester), '3 possible links found');
    });
  });

  group('Layout', () {
    testWidgets('Each Compare can be tapped 44 x 44', (tester) async {
      await openRelated(tester);
      for (final element in find.byType(SmallButton).evaluate()) {
        final Size size = tester.getSize(find.byWidget(element.widget));
        expect(size.height, greaterThanOrEqualTo(44));
        expect(size.width, greaterThanOrEqualTo(44));
      }
    });

    testWidgets('Each card is read as one group with a Compare button', (
      tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await openRelated(tester);
      for (final reference in [
        'ITP-2026-0098',
        'ITP-2026-0071',
        'ITP-2026-0044',
      ]) {
        final SemanticsNode button = tester.getSemantics(compareIn(reference));
        expect(
          button,
          isSemantics(label: 'Compare', isButton: true, hasTapAction: true),
        );

        // The button is inside its own card's group.
        final SemanticsNode card = tester.getSemantics(cardOf(reference));
        expect(card, isNot(same(button)));
        SemanticsNode? parent = button.parent;
        while (parent != null && parent != card) {
          parent = parent.parent;
        }
        expect(parent, same(card));
      }
      handle.dispose();
    });

    const Map<String, (Size, double)> layouts = {
      '320x568 at 2x': (Size(320, 568), 2),
      '320x568 at 3x': (Size(320, 568), 3),
      '390x844 at 3x': (Size(390, 844), 3),
      'landscape': (Size(844, 390), 1),
    };

    layouts.forEach((name, layout) {
      testWidgets('No overflow: $name, with and without suggestions', (
        tester,
      ) async {
        await loadInter(tester);
        final RelatedLinksSession session = await openRelated(
          tester,
          size: layout.$1,
          textScale: layout.$2,
        );
        await tester.drag(
          find.byType(Scrollable).first,
          const Offset(0, -4000),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expectNoBrokenWords(tester);

        for (final reference in [
          'ITP-2026-0098',
          'ITP-2026-0071',
          'ITP-2026-0044',
        ]) {
          session.dismiss(reference);
        }
        await tester.pumpAndSettle();
        expect(find.byType(NoLinksCard), findsOneWidget);
        expect(tester.takeException(), isNull);
        expectNoBrokenWords(tester);
      });
    });
  });
}
