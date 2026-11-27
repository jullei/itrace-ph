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
import 'package:itraceph/slot5_incident_management/views/widgets/small_button.dart';
import 'package:itraceph/slot6_access_control_connection_detection/controllers/related_links_scope.dart';
import 'package:itraceph/slot6_access_control_connection_detection/controllers/related_links_session.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/compare_reports_view.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/related_incidents_view.dart';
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
