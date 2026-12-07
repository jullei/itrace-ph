import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/shared/widgets/personnel_bottom_nav.dart';
import 'package:itraceph/shared/widgets/personnel_scaffold.dart';

/// Pumps a PersonnelScaffold at [size] and records the tabs that are chosen.
Future<List<PersonnelTab>> pump(
  WidgetTester tester,
  Size size, {
  bool isSelectedTappable = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final List<PersonnelTab> chosen = [];
  await tester.pumpWidget(
    MaterialApp(
      home: PersonnelScaffold(
        selectedTab: PersonnelTab.reports,
        isSelectedTappable: isSelectedTappable,
        onSelect: chosen.add,
        body: const Center(child: Text('page body')),
      ),
    ),
  );
  return chosen;
}

void main() {
  group('Personnel layout follows the window', () {
    testWidgets('a phone keeps the bottom bar', (tester) async {
      await pump(tester, const Size(390, 844));

      expect(find.byType(PersonnelBottomNav), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);
      expect(find.text('page body'), findsOneWidget);
    });

    testWidgets('a phone turned sideways keeps the bottom bar', (tester) async {
      await pump(tester, const Size(844, 390));

      expect(find.byType(PersonnelBottomNav), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);
    });

    for (final MapEntry<String, Size> window in {
      'tablet portrait 768x1024': const Size(768, 1024),
      'tablet landscape 1024x768': const Size(1024, 768),
      'laptop 1280x720': const Size(1280, 720),
      'desktop 1440x900': const Size(1440, 900),
    }.entries) {
      testWidgets('${window.key} shows the side rail', (tester) async {
        await pump(tester, window.value);

        expect(find.byType(NavigationRail), findsOneWidget);
        expect(find.byType(PersonnelBottomNav), findsNothing);
        expect(find.text('page body'), findsOneWidget);
        for (final PersonnelTab tab in PersonnelTab.values) {
          expect(find.text(tab.label), findsOneWidget, reason: tab.label);
        }
      });
    }

    testWidgets('a page starts at the top of a wide window', (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: PersonnelScaffold(
            selectedTab: PersonnelTab.records,
            onSelect: (_) {},
            body: const SafeArea(
              bottom: false,
              child: SingleChildScrollView(child: Text('Incident Records')),
            ),
          ),
        ),
      );

      // Not centered in the window: the title sits at the top.
      expect(tester.getTopLeft(find.text('Incident Records')).dy, lessThan(60));
    });

    testWidgets('choosing another tab in the rail reports it', (tester) async {
      final List<PersonnelTab> chosen = await pump(
        tester,
        const Size(1280, 720),
      );

      await tester.tap(find.text('Records'));
      await tester.pump();

      expect(chosen, [PersonnelTab.records]);
    });

    testWidgets('the selected tab does nothing, as in the bottom bar', (
      tester,
    ) async {
      final List<PersonnelTab> chosen = await pump(
        tester,
        const Size(1280, 720),
      );

      await tester.tap(find.text('Reports'));
      await tester.pump();

      expect(chosen, isEmpty);
    });

    testWidgets('a tab that is tappable while selected returns', (
      tester,
    ) async {
      final List<PersonnelTab> chosen = await pump(
        tester,
        const Size(1280, 720),
        isSelectedTappable: true,
      );

      await tester.tap(find.text('Reports'));
      await tester.pump();

      expect(chosen, [PersonnelTab.reports]);
    });
  });
}
