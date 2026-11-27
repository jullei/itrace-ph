import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_router.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/app/app_theme.dart';
import 'package:itraceph/shared/constants/app_colors.dart';
import 'package:itraceph/shared/widgets/demo_note.dart';
import 'package:itraceph/shared/widgets/personnel_bottom_nav.dart';
import 'package:itraceph/shared/widgets/personnel_top_bar.dart';
import 'package:itraceph/shared/widgets/route_placeholder.dart';
import 'package:itraceph/slot5_incident_management/views/personnel_dashboard_view.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/action_button.dart';
import 'package:itraceph/slot6_access_control_connection_detection/controllers/related_links_session.dart';
import 'package:itraceph/slot6_access_control_connection_detection/models/match_confidence.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/compare_reports_view.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/related_incidents_view.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/widgets/comparison_table.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/widgets/confidence_pill.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/widgets/dismiss_reason_sheet.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/widgets/report_pair_tiles.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/widgets/suggestion_card.dart';

import 'slot6_test_helpers.dart';

final Finder sheet = find.byType(DismissReasonSheet);

/// Figma 6.2's rows: label, verdict text, both values, and whether they
/// are highlighted as a match.
const List<(String, String, String, String, bool)> rows = [
  ('Name', 'Partial', '“Kuya Jun”', '“Jun”', false),
  ('Account', 'Match', '@fastloan.ph', '@fastloan.ph', true),
  ('Link', 'Match', 'fastloan-ph.example', 'fastloan-ph.example', true),
  ('Date', 'Close · 2 days', 'Nov 12, 2026', 'Nov 10, 2026', true),
  ('Amount', 'Different', '₱1,500', '₱2,000', false),
  (
    'Description',
    'Similar',
    'Loan offer, fee asked before release.',
    'Loan approved, “insurance fee” first, then blocked.',
    false,
  ),
];

Finder rowOf(String label) => find.byWidgetPredicate(
  (widget) => widget is ComparisonRow && widget.field.label == label,
);

/// The Cream highlight behind a value, if any.
Color? highlightOf(WidgetTester tester, Finder value) {
  final Finder box = find.ancestor(
    of: value,
    matching: find.byType(DecoratedBox),
  );
  return (tester.widget<DecoratedBox>(box.first).decoration as BoxDecoration)
      .color;
}

void main() {
  group('Navigation', () {
    testWidgets('Compare on 0098 opens 6.2 once, above 6.1', (tester) async {
      await openCompare(tester);
      expect(compareScreen, findsOneWidget);
      expect(find.byType(CompareReportsView, skipOffstage: false), findsOne);
      expect(
        find.byType(RelatedIncidentsView, skipOffstage: false),
        findsOneWidget,
      );
      expect(
        find.byType(PersonnelDashboardView, skipOffstage: false),
        findsOneWidget,
      );
      final RouteSettings settings = ModalRoute.of(
        tester.element(compareScreen),
      )!.settings;
      expect(settings.name, AppRoutes.compareReports);
      expect(settings.arguments, 'ITP-2026-0098');
    });

    testWidgets('There is no bottom navigation, as in Figma', (tester) async {
      await openCompare(tester);
      expect(
        find.descendant(
          of: compareScreen,
          matching: find.byType(PersonnelBottomNav),
        ),
        findsNothing,
      );
    });

    testWidgets('Back returns to 6.1 with nothing dismissed', (tester) async {
      final RelatedLinksSession session = await openCompare(tester);
      await back(tester);
      expect(relatedScreen, findsOneWidget);
      expect(compareScreen, findsNothing);
      expect(find.byType(SuggestionCard), findsNWidgets(3));
      expect(find.text('3 possible links found'), findsOneWidget);
      expect(find.text('Suggestion dismissed'), findsNothing);
      expect(session.isDismissed('ITP-2026-0098'), isFalse);
    });

    testWidgets('The back arrow also returns to 6.1', (tester) async {
      await openCompare(tester);
      final PersonnelTopBar bar = tester.widget(find.byType(PersonnelTopBar));
      expect(bar.title, 'Compare Reports');
      bar.onBack();
      await tester.pumpAndSettle();
      expect(relatedScreen, findsOneWidget);
      expect(find.text('Suggestion dismissed'), findsNothing);
    });

    testWidgets('Home, tapped twice, leaves exactly one dashboard', (
      tester,
    ) async {
      await openCompare(tester);
      final PersonnelTopBar bar = tester.widget(find.byType(PersonnelTopBar));
      expect(bar.onHome, isNotNull);
      await doubleTap(tester, homeIcon());
      expectOnlyDashboard();
      expect(
        tester
            .widget<PersonnelBottomNav>(find.byType(PersonnelBottomNav))
            .selectedTab,
        PersonnelTab.home,
      );
    });

    testWidgets('Without comparison data, a placeholder opens', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final reference in ['ITP-2026-0071', 'ITP-2026-0044', null]) {
        await tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            theme: AppTheme.light,
            onGenerateRoute: AppRouter.onGenerateRoute,
            onGenerateInitialRoutes: (_) => [
              AppRouter.onGenerateRoute(
                RouteSettings(
                  name: AppRoutes.compareReports,
                  arguments: reference,
                ),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(RoutePlaceholder), findsOneWidget);
        expect(compareScreen, findsNothing);
      }
    });
  });

  group('Content', () {
    testWidgets('The header shows High, the computed count and the key', (
      tester,
    ) async {
      await openCompare(tester);
      final ConfidencePill pill = tester.widget(find.byType(ConfidencePill));
      expect(pill.confidence, MatchConfidence.high);
      expect(find.text('3 of 6 fields match'), findsOneWidget);
      expect(find.text('Highlighted = match'), findsOneWidget);
    });

    testWidgets('Both reports are named, for screen readers too', (
      tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await loadInter(tester);
      await openCompare(tester);
      for (final label in ['This report', 'Suggested match']) {
        expect(
          find.descendant(
            of: find.byType(ReportPairTiles),
            matching: find.text(label),
          ),
          findsOneWidget,
        );
      }
      expect(
        find.bySemanticsLabel('This report: ITP-2026-0131'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('Suggested match: ITP-2026-0098'),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('Each row shows Figma text, colors and highlights', (
      tester,
    ) async {
      await openCompare(tester);
      const Map<String, Color> verdictColors = {
        'Partial': AppColors.warningText,
        'Match': AppColors.successGreen,
        'Close · 2 days': AppColors.successGreen,
        'Different': AppColors.textMuted,
        'Similar': AppColors.warningText,
      };

      for (final (label, verdict, mine, theirs, isMatch) in rows) {
        final Finder row = rowOf(label);
        expect(row, findsOneWidget, reason: label);
        final Finder verdictText = find.descendant(
          of: row,
          matching: find.text(verdict),
        );
        expect(verdictText, findsOneWidget);
        expect(
          tester.widget<Text>(verdictText).style!.color,
          verdictColors[verdict],
        );

        final List<Finder> values = mine == theirs
            ? [find.descendant(of: row, matching: find.text(mine))]
            : [
                find.descendant(of: row, matching: find.text(mine)),
                find.descendant(of: row, matching: find.text(theirs)),
              ];
        for (final value in values) {
          expect(value, findsAtLeastNWidgets(1));
          for (final element in value.evaluate()) {
            final Finder one = find.byWidget(element.widget);
            expect(
              highlightOf(tester, one),
              isMatch ? AppColors.cream : isNull,
              reason: '$label highlight',
            );
            expect(
              tester.widget<Text>(one).style!.fontWeight,
              isMatch ? FontWeight.w700 : FontWeight.w400,
            );
          }
        }
      }
    });

    testWidgets('Each row is read as one sentence', (tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await openCompare(tester);
      expect(
        find.bySemanticsLabel(
          'Account, Match. This report: @fastloan.ph. '
          'Suggested match: @fastloan.ph.',
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          'Date, Close · 2 days. This report: Nov 12, 2026. '
          'Suggested match: Nov 10, 2026.',
        ),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('The honest demo note replaces the audit-trail claim', (
      tester,
    ) async {
      await openCompare(tester);
      expect(
        find.widgetWithText(DemoNote, 'Demo only. Decisions are not saved.'),
        findsOneWidget,
      );
      expect(
        find.text('Your decision is saved to the audit trail.'),
        findsNothing,
      );
    });

    testWidgets('Dismiss and Confirm link sit side by side; Confirm is off', (
      tester,
    ) async {
      await loadInter(tester);
      await openCompare(tester);
      final Finder confirm = find.widgetWithText(ActionButton, 'Confirm link');
      expect(tester.widget<ActionButton>(confirm).onTap, isNull);
      expect(tester.widget<ActionButton>(dismissButton).onTap, isNotNull);
      expect(tester.getCenter(dismissButton).dy, tester.getCenter(confirm).dy);
      expect(
        tester.getCenter(dismissButton).dx,
        lessThan(tester.getCenter(confirm).dx),
      );
      for (final button in [dismissButton, confirm]) {
        expect(tester.getSize(button).height, greaterThanOrEqualTo(44));
      }

      // Tapping the disabled button changes nothing.
      await tester.ensureVisible(confirm);
      await tester.tap(confirm, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(compareScreen, findsOneWidget);
      expect(sheet, findsNothing);
    });
  });

  group('Dismiss sheet (6.4)', () {
    testWidgets('Opens once, with Figma text and the honest note', (
      tester,
    ) async {
      await openCompare(tester);
      await doubleTap(tester, dismissButton);
      expect(sheet, findsOneWidget);

      final Text title = tester.widget(find.text('Dismiss this suggestion'));
      expect(title.style!.fontSize, 18);
      expect(title.style!.fontWeight, FontWeight.w700);
      expect(find.text('Reason (required)'), findsOneWidget);
      expect(
        find.text(
          'Example: Same account name, but a different person and a '
          'different scam type.',
        ),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(DemoNote, 'Demo only. Your reason is not saved.'),
        findsOneWidget,
      );
      expect(
        find.text('Your reason is saved to the audit trail.'),
        findsNothing,
      );
      expect(find.widgetWithText(ActionButton, 'Cancel'), findsOneWidget);
    });

    testWidgets('A reason is required: spaces do not count', (tester) async {
      await openCompare(tester);
      await doubleTap(tester, dismissButton);
      ActionButton confirm() => tester.widget(confirmDismissButton);

      expect(confirm().onTap, isNull);
      await tester.enterText(find.byType(TextField), '   \n  ');
      await tester.pump();
      expect(confirm().onTap, isNull);
      await tester.enterText(find.byType(TextField), 'Different person');
      await tester.pump();
      expect(confirm().onTap, isNotNull);
      await tester.enterText(find.byType(TextField), '');
      await tester.pump();
      expect(confirm().onTap, isNull);
    });

    final Map<String, Future<void> Function(WidgetTester)> closes = {
      'Cancel': (tester) async {
        await tester.ensureVisible(find.text('Cancel'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
      },
      'Back': back,
      'A tap outside': (tester) async {
        await tester.tapAt(const Offset(195, 20));
        await tester.pumpAndSettle();
      },
    };

    closes.forEach((name, close) {
      testWidgets('$name closes the sheet without dismissing', (tester) async {
        final RelatedLinksSession session = await openCompare(tester);
        int notified = 0;
        session.addListener(() => notified++);
        await doubleTap(tester, dismissButton);
        await tester.enterText(find.byType(TextField), 'Typed, not sent');
        await tester.pumpAndSettle();

        await close(tester);
        expect(sheet, findsNothing);
        expect(compareScreen, findsOneWidget);
        expect(session.isDismissed('ITP-2026-0098'), isFalse);
        expect(session.reasonFor('ITP-2026-0098'), isNull);
        expect(notified, 0);

        // Back on 6.1 there is no banner and all three are there.
        await back(tester);
        expect(find.text('Suggestion dismissed'), findsNothing);
        expect(find.byType(SuggestionCard), findsNWidgets(3));
      });
    });

    testWidgets('Confirming stores the trimmed reason and returns to 6.1', (
      tester,
    ) async {
      final RelatedLinksSession session = await openCompare(tester);
      await dismissWithReason(tester, '  Different person, different scam  ');
      expect(compareScreen, findsNothing);
      expect(relatedScreen, findsOneWidget);
      expect(session.isDismissed('ITP-2026-0098'), isTrue);
      expect(
        session.reasonFor('ITP-2026-0098'),
        'Different person, different scam',
      );
    });

    testWidgets('A double tap on confirm dismisses once and closes once', (
      tester,
    ) async {
      final RelatedLinksSession session = await openCompare(tester);
      int notified = 0;
      session.addListener(() => notified++);
      await doubleTap(tester, dismissButton);
      await tester.enterText(find.byType(TextField), 'Not related');
      await tester.pumpAndSettle();
      await doubleTap(tester, confirmDismissButton);

      expect(notified, 1);
      // Only 6.2 closed: 6.1 and the dashboard are still there.
      expect(relatedScreen, findsOneWidget);
      expect(
        find.byType(PersonnelDashboardView, skipOffstage: false),
        findsOneWidget,
      );
    });

    testWidgets('The sheet stays above the keyboard', (tester) async {
      await openCompare(tester);
      await doubleTap(tester, dismissButton);
      tester.view.viewInsets = const FakeViewPadding(bottom: 320);
      await tester.pumpAndSettle();
      await tester.ensureVisible(confirmDismissButton);
      await tester.pumpAndSettle();
      expect(
        tester.getRect(confirmDismissButton).bottom,
        lessThanOrEqualTo(844 - 320),
      );
      expect(
        tester.getRect(find.byType(TextField)).bottom,
        lessThanOrEqualTo(844 - 320),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('Layout', () {
    const Map<String, (Size, double)> layouts = {
      '320x568 at 2x': (Size(320, 568), 2),
      '320x568 at 3x': (Size(320, 568), 3),
      '390x844 at 3x': (Size(390, 844), 3),
      'landscape': (Size(844, 390), 1),
    };

    layouts.forEach((name, layout) {
      testWidgets('No overflow or broken words: $name', (tester) async {
        await loadInter(tester);
        await openCompare(tester, size: layout.$1, textScale: layout.$2);
        expect(tester.takeException(), isNull);
        expectNoBrokenWords(tester, compareScreen);
        await tester.drag(
          find.byType(Scrollable).first,
          const Offset(0, -4000),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.tap(dismissButton);
        await tester.pumpAndSettle();
        expect(sheet, findsOneWidget);
        expect(tester.takeException(), isNull);
        expectNoBrokenWords(tester, sheet);
      });
    });

    testWidgets('At 390, values sit in two columns', (tester) async {
      await loadInter(tester);
      await openCompare(tester);
      final Finder row = rowOf('Account');
      final List<Offset> values = [
        for (final element
            in find
                .descendant(of: row, matching: find.text('@fastloan.ph'))
                .evaluate())
          tester.getCenter(find.byWidget(element.widget)),
      ];
      expect(values, hasLength(2));
      expect(values[0].dy, values[1].dy);
      // No stacked labels inside the table.
      expect(
        find.descendant(
          of: find.byType(ComparisonTable),
          matching: find.text('This report'),
        ),
        findsNothing,
      );
    });

    testWidgets('With very large text, values stack with labels', (
      tester,
    ) async {
      await loadInter(tester);
      await openCompare(tester, size: const Size(320, 568), textScale: 3);
      final Finder link = rowOf('Link');
      await tester.ensureVisible(link);
      await tester.pumpAndSettle();
      final List<Element> values = find
          .descendant(of: link, matching: find.text('fastloan-ph.example'))
          .evaluate()
          .toList();
      expect(values, hasLength(2));
      expect(
        tester.getCenter(find.byWidget(values[0].widget)).dy,
        lessThan(tester.getCenter(find.byWidget(values[1].widget)).dy),
      );
      expect(
        find.descendant(of: link, matching: find.text('This report')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: link, matching: find.text('Suggested match')),
        findsOneWidget,
      );

      // The buttons stack too, in the same order.
      final Finder confirm = find.widgetWithText(ActionButton, 'Confirm link');
      await tester.ensureVisible(confirm);
      await tester.pumpAndSettle();
      expect(
        tester.getCenter(dismissButton).dy,
        lessThan(tester.getCenter(confirm).dy),
      );
    });
  });
}
