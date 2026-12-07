import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/shared/constants/personnel_sizes.dart';
import 'package:itraceph/shared/widgets/personnel_content_width.dart';
import 'package:itraceph/shared/widgets/responsive_grid.dart';

/// Pumps [child] in a window of [size].
Future<void> pumpIn(WidgetTester tester, Size size, Widget child) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));
}

Widget card(String label) => SizedBox(height: 80, child: Text(label));

void main() {
  group('Officer tab pages use the width on wider windows', () {
    const Key content = Key('content');
    double contentWidth(WidgetTester tester) =>
        tester.getSize(find.byKey(content)).width;

    testWidgets('a tab page is as wide as the Admin pages in a browser', (
      tester,
    ) async {
      await pumpIn(
        tester,
        const Size(1440, 900),
        const PersonnelContentWidth(
          wide: true,
          child: SizedBox.expand(key: content),
        ),
      );
      expect(contentWidth(tester), PersonnelSizes.maxWideContentWidth);
    });

    testWidgets('detail pages and phones keep the 600 width', (tester) async {
      await pumpIn(
        tester,
        const Size(1440, 900),
        const PersonnelContentWidth(child: SizedBox.expand(key: content)),
      );
      expect(contentWidth(tester), PersonnelSizes.maxContentWidth);

      // A phone turned sideways keeps the phone layout.
      await pumpIn(
        tester,
        const Size(844, 390),
        const PersonnelContentWidth(
          wide: true,
          child: SizedBox.expand(key: content),
        ),
      );
      expect(contentWidth(tester), PersonnelSizes.maxContentWidth);
    });

    testWidgets('cards are a list on phones', (tester) async {
      await pumpIn(
        tester,
        const Size(390, 844),
        ResponsiveGrid(
          spacing: 8,
          children: [card('one'), card('two'), card('three')],
        ),
      );
      expect(tester.getTopLeft(find.text('one')).dx, 0);
      expect(tester.getTopLeft(find.text('two')).dx, 0);
      expect(
        tester.getTopLeft(find.text('two')).dy,
        greaterThan(tester.getTopLeft(find.text('one')).dy),
      );
    });

    testWidgets('cards sit side by side when there is room', (tester) async {
      await pumpIn(
        tester,
        const Size(1100, 900),
        ResponsiveGrid(
          spacing: 8,
          children: [card('one'), card('two'), card('three')],
        ),
      );
      // 1100 wide fits three 360 cards.
      expect(
        tester.getTopLeft(find.text('two')).dy,
        tester.getTopLeft(find.text('one')).dy,
      );
      expect(
        tester.getTopLeft(find.text('three')).dy,
        tester.getTopLeft(find.text('one')).dy,
      );
      expect(
        tester.getTopLeft(find.text('two')).dx,
        greaterThan(tester.getTopLeft(find.text('one')).dx),
      );
    });

    testWidgets('a two-column grid wraps the third card', (tester) async {
      await pumpIn(
        tester,
        const Size(800, 900),
        ResponsiveGrid(
          spacing: 8,
          maxColumns: 2,
          children: [card('one'), card('two'), card('three')],
        ),
      );
      expect(
        tester.getTopLeft(find.text('two')).dy,
        tester.getTopLeft(find.text('one')).dy,
      );
      expect(
        tester.getTopLeft(find.text('three')).dy,
        greaterThan(tester.getTopLeft(find.text('one')).dy),
      );
    });
  });
}
