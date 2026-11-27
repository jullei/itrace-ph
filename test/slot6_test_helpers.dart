import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_router.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/app/app_theme.dart';
import 'package:itraceph/shared/widgets/personnel_bottom_nav.dart';
import 'package:itraceph/shared/widgets/personnel_top_bar.dart';
import 'package:itraceph/slot5_incident_management/views/personnel_dashboard_view.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/action_button.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/shadow_card.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/small_button.dart';
import 'package:itraceph/slot6_access_control_connection_detection/controllers/related_links_scope.dart';
import 'package:itraceph/slot6_access_control_connection_detection/controllers/related_links_session.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/compare_reports_view.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/related_incidents_view.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/widgets/grouped_reports_card.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/widgets/suggestion_card.dart';

// Shared by the Slot 6 tests from Batch S2 on.

final Finder relatedScreen = find.byType(RelatedIncidentsView);
final Finder compareScreen = find.byType(CompareReportsView);

Finder inNav(String label) => find.descendant(
  of: find.byType(PersonnelBottomNav),
  matching: find.text(label),
);

Finder compareIn(String reference) => find.descendant(
  of: find.widgetWithText(SuggestionCard, reference),
  matching: find.byType(SmallButton),
);

/// Opens the dashboard with a fresh session shared through
/// RelatedLinksScope, as ITraceApp does.
Future<RelatedLinksSession> openDashboard(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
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
      builder: (context, child) =>
          RelatedLinksScope(session: session, child: child!),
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

/// Dashboard → Related → Compare on ITP-2026-0098.
Future<RelatedLinksSession> openCompare(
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
  await doubleTap(tester, compareIn('ITP-2026-0098'));
  expect(compareScreen, findsOneWidget);
  return session;
}

/// 6.2's Dismiss button.
final Finder dismissButton = find.widgetWithText(ActionButton, 'Dismiss');

/// 6.4's main button.
final Finder confirmDismissButton = find.widgetWithText(
  ActionButton,
  'Dismiss and record reason',
);

/// 6.2's Confirm link button.
final Finder confirmLinkButton = find.widgetWithText(
  ActionButton,
  'Confirm link',
);

/// 6.3's main button.
final Finder confirmCaseButton = find.widgetWithText(
  ActionButton,
  'Confirm and update case',
);

/// Confirm link, then Confirm and update case.
Future<void> confirmLinkVia(WidgetTester tester) async {
  await doubleTap(tester, confirmLinkButton);
  await tester.ensureVisible(confirmCaseButton);
  await tester.pumpAndSettle();
  await tester.tap(confirmCaseButton);
  await tester.pumpAndSettle();
}

/// Dashboard → Related → Compare 0098 → Confirm link → 6.6 Case Details.
Future<RelatedLinksSession> openLinkedCase(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  final RelatedLinksSession session = await openCompare(
    tester,
    size: size,
    textScale: textScale,
  );
  await confirmLinkVia(tester);
  return session;
}

/// A grouped report row in 6.6, by reference.
Finder caseRowOf(String reference) => find.byWidgetPredicate(
  (widget) =>
      widget is GroupedReportRow && widget.report.reference == reference,
);

/// Dismiss, type [reason], then confirm.
Future<void> dismissWithReason(WidgetTester tester, String reason) async {
  await doubleTap(tester, dismissButton);
  await tester.enterText(find.byType(TextField), reason);
  await tester.pumpAndSettle();
  await tester.ensureVisible(confirmDismissButton);
  await tester.pumpAndSettle();
  await tester.tap(confirmDismissButton);
  await tester.pumpAndSettle();
}

void expectOnlyDashboard() {
  expect(
    find.byType(PersonnelDashboardView, skipOffstage: false),
    findsOneWidget,
  );
  expect(find.byType(PersonnelDashboardView), findsOneWidget);
  expect(relatedScreen.evaluate().isEmpty, isTrue);
  expect(find.byType(RelatedIncidentsView, skipOffstage: false), findsNothing);
  expect(find.byType(CompareReportsView, skipOffstage: false), findsNothing);
}

/// The top bar's Home icon.
Finder homeIcon() => find.descendant(
  of: find.byType(PersonnelTopBar),
  matching: find.bySemanticsLabel('Back to dashboard'),
);

/// No text inside [scope] runs past the screen's edges: nothing is cut
/// off, even where no overflow is reported (for example inside a Wrap).
void expectNothingClipped(WidgetTester tester, Finder scope) {
  final double width =
      tester.view.physicalSize.width / tester.view.devicePixelRatio;
  for (final element
      in find
          .descendant(of: scope, matching: find.byType(RichText))
          .evaluate()) {
    final RenderBox box = element.renderObject! as RenderBox;
    if (!box.hasSize || !box.attached) continue;
    final Rect rect = box.localToGlobal(Offset.zero) & box.size;
    final String text = (element.widget as RichText).text.toPlainText();
    expect(
      rect.left,
      greaterThanOrEqualTo(-0.5),
      reason: '"$text" starts off screen',
    );
    expect(
      rect.right,
      lessThanOrEqualTo(width + 0.5),
      reason: '"$text" runs off screen',
    );
    // Nor past the card it is in, which would hide it.
    final Finder card = find.ancestor(
      of: find.byWidget(element.widget),
      matching: find.byType(ShadowCard),
    );
    if (card.evaluate().isNotEmpty) {
      final Rect cardRect = tester.getRect(card.first);
      expect(
        rect.right,
        lessThanOrEqualTo(cardRect.right + 0.5),
        reason: '"$text" runs past its card',
      );
    }
    // The text's own box is as wide as the text needs, so nothing is cut.
    final RenderParagraph paragraph = element.renderObject! as RenderParagraph;
    expect(paragraph.didExceedMaxLines, isFalse, reason: '"$text" is cut');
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

/// No word inside [scope] is split across two lines, except in the shared
/// top bar. A reference may wrap after a hyphen, but each part stays whole.
void expectNoBrokenWords(WidgetTester tester, Finder scope) {
  final Iterable<Element> paragraphs = find
      .descendant(of: scope, matching: find.byType(RichText))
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
