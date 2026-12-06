import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/shared/widgets/personnel_bottom_nav.dart';
import 'package:itraceph/slot1_public_access/views/explore_view.dart';
import 'package:itraceph/slot1_public_access/views/guide_view.dart';
import 'package:itraceph/slot1_public_access/views/public_dashboard_view.dart';
import 'package:itraceph/slot1_public_access/views/widgets/public_bottom_nav.dart';
import 'package:itraceph/slot5_incident_management/views/incident_reports_view.dart';
import 'package:itraceph/slot5_incident_management/views/personnel_dashboard_view.dart';

import 'slot1_test_helpers.dart' show openRoutes, useFreshAccounts;
import 'slot6_test_helpers.dart' show inNav, openDashboard;

/// Android and iPhone animate pages differently, so both are checked.
const TargetPlatformVariant androidAndIos = TargetPlatformVariant({
  TargetPlatform.android,
  TargetPlatform.iOS,
});

/// Taps [tab] and checks, while the new tab fades in, that every bottom bar
/// on screen (the old one and the new one) is exactly where the bar was:
/// apps switch tabs in place, they do not slide a new page in.
Future<void> switchTabInPlace(
  WidgetTester tester, {
  required Finder bar,
  required Finder tab,
}) async {
  final Rect before = tester.getRect(bar.last);
  await tester.tap(tab);
  for (int step = 0; step < 4; step++) {
    await tester.pump(const Duration(milliseconds: 30));
    final int bars = bar.evaluate().length;
    for (int i = 0; i < bars; i++) {
      expect(tester.getRect(bar.at(i)), before);
    }
  }
  await tester.pumpAndSettle();
}

Finder inPublicNav(String label) => find.descendant(
  of: find.byType(PublicBottomNav),
  matching: find.text(label),
);

void main() {
  setUp(useFreshAccounts);

  testWidgets('Officer tabs switch in place, the bottom bar stays put', (
    tester,
  ) async {
    await openDashboard(tester);
    final Finder bar = find.byType(PersonnelBottomNav);

    await switchTabInPlace(tester, bar: bar, tab: inNav('Reports'));
    expect(find.byType(IncidentReportsView), findsOneWidget);

    await switchTabInPlace(tester, bar: bar, tab: inNav('Home'));
    expect(find.byType(PersonnelDashboardView), findsOneWidget);
    expect(find.byType(IncidentReportsView), findsNothing);
  }, variant: androidAndIos);

  testWidgets('Guest tabs switch in place, the bottom bar stays put', (
    tester,
  ) async {
    await openRoutes(tester, [AppRoutes.publicDashboard]);
    final Finder bar = find.byType(PublicBottomNav);

    await switchTabInPlace(tester, bar: bar, tab: inPublicNav('Explore'));
    expect(find.byType(ExploreView), findsOneWidget);

    await switchTabInPlace(tester, bar: bar, tab: inPublicNav('Guide'));
    expect(find.byType(GuideView), findsOneWidget);

    await switchTabInPlace(tester, bar: bar, tab: inPublicNav('Home'));
    expect(find.byType(PublicDashboardView), findsOneWidget);
  }, variant: androidAndIos);
}
