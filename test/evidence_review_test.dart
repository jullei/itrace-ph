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
import 'package:itraceph/slot5_incident_management/models/evidence_file.dart';
import 'package:itraceph/slot5_incident_management/models/sample_personnel_data.dart';
import 'package:itraceph/slot5_incident_management/models/sample_report_details.dart';
import 'package:itraceph/slot5_incident_management/views/evidence_review_view.dart';
import 'package:itraceph/slot5_incident_management/views/incident_reports_view.dart';
import 'package:itraceph/slot5_incident_management/views/personnel_dashboard_view.dart';
import 'package:itraceph/slot5_incident_management/views/report_detail_view.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/evidence_preview_sheet.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/evidence_row.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/evidence_tile.dart';
import 'package:itraceph/shared/widgets/demo_note.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/action_button.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/related_incidents_view.dart';
import 'package:itraceph/slot5_incident_management/views/personnel_access_view.dart';

const Map<String, String> files = {
  'Chat_screenshot.png': 'PNG',
  'Payment_receipt.jpg': 'JPG',
  'Seller_profile.png': 'PNG',
  'Transaction_record.pdf': 'PDF',
};

final Finder review = find.byType(EvidenceReviewView);
final Finder sheet = find.byType(EvidencePreviewSheet);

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

const String demoNote = 'Demo only. Files cannot be downloaded.';

/// The row for one file. The whole row opens its preview.
Finder viewOf(String name) => find.byWidgetPredicate(
  (widget) => widget is EvidenceRow && widget.file.name == name,
);

Finder sheetButton(String label) => find.descendant(
  of: sheet,
  matching: find.widgetWithText(ActionButton, label),
);

/// Text as read, without the invisible break and no-break characters.
String plain(String text) =>
    text.replaceAll('\u200B', '').replaceAll('\u00A0', ' ');

double contrast(Color a, Color b) {
  final List<double> l = [a.computeLuminance(), b.computeLuminance()]..sort();
  return (l.last + 0.05) / (l.first + 0.05);
}

/// The test font is much wider than Inter, so line breaks are checked with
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

/// Opens the evidence the way a user does.
Future<void> openReview(
  WidgetTester tester, {
  bool fromList = false,
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  await openRoute(
    tester,
    const RouteSettings(name: AppRoutes.personnelDashboard),
    size: size,
    textScale: textScale,
  );
  if (fromList) await doubleTap(tester, inNav('Reports'));
  await doubleTap(tester, find.text('Review Report').first);
  await doubleTap(tester, find.text('Review All'));
  expect(review, findsOneWidget);
}

Future<void> openPreview(
  WidgetTester tester, [
  String name = 'Chat_screenshot.png',
]) async {
  await doubleTap(tester, viewOf(name));
  expect(sheet, findsOneWidget);
}

/// The sheet closed, and the user is still on a working Evidence Review.
Future<void> expectBackOnReview(WidgetTester tester) async {
  expect(sheet, findsNothing);
  expect(review, findsOneWidget);
  await openPreview(tester, 'Seller_profile.png');
  await tester.tap(sheetButton('Cancel'));
  await tester.pumpAndSettle();
  expect(sheet, findsNothing);
  expect(review, findsOneWidget);
}

void expectOnlyDashboard() {
  expect(find.byType(PersonnelDashboardView), findsOneWidget);
  for (final Type page in [
    IncidentReportsView,
    ReportDetailView,
    EvidenceReviewView,
    EvidencePreviewSheet,
  ]) {
    expect(find.byType(page, skipOffstage: false), findsNothing);
  }
}

void main() {
  group('Screen', () {
    testWidgets('Opens once from Review all, and both back actions return', (
      tester,
    ) async {
      await openReview(tester);
      await tester.tap(backArrow);
      await tester.pumpAndSettle();
      expect(find.byType(ReportDetailView), findsOneWidget);
      expect(
        find.byType(EvidenceReviewView, skipOffstage: false),
        findsNothing,
      );

      await doubleTap(tester, find.text('Review All'));
      expect(review, findsOneWidget);
      await back(tester);
      expect(find.byType(ReportDetailView), findsOneWidget);
    });

    testWidgets('Shows each file in order', (tester) async {
      await openReview(tester);
      expect(find.text('Evidence Review'), findsOneWidget);
      final Iterable<Text> texts = tester.widgetList<Text>(
        find.descendant(
          of: find.byType(EvidenceRow),
          matching: find.byType(Text),
        ),
      );
      expect(
        [for (final text in texts) plain(text.data!)],
        [
          // The type is only in the tile now, not repeated below the name.
          for (final MapEntry(key: name, value: type) in files.entries) ...[
            type,
            name,
            '$type · Uploaded Nov 21, 2026',
            if (name == 'Transaction_record.pdf') 'Added after request',
            'View',
          ],
        ],
      );
    });

    test('The file list matches the report count', () {
      final details = sampleReportDetails['ITP-2026-0124']!;
      final report = sampleReports.firstWhere(
        (report) => report.reference == details.reference,
      );
      expect(details.evidenceFiles, hasLength(report.fileCount));
    });

    testWidgets('Only the arrow, Home and the rows are tappable', (
      tester,
    ) async {
      await openReview(tester);
      expect(
        find.descendant(
          of: find.byType(SingleChildScrollView),
          matching: find.bySubtype<InkResponse>(),
        ),
        findsNWidgets(2 + files.length),
      );
      // Tiles have no tap of their own; only their row's.
      for (final tile in find.byType(EvidenceTile).evaluate()) {
        expect(
          find.ancestor(
            of: find.byWidget(tile.widget),
            matching: find.bySubtype<InkResponse>(),
          ),
          findsOneWidget,
        );
      }
    });

    testWidgets('Each row is one button that names its file and type', (
      tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await openReview(tester);
      for (final MapEntry(key: name, value: type) in files.entries) {
        expect(
          tester.getSemantics(viewOf(name)),
          isSemantics(
            label:
                'View $name, $type, uploaded Nov 21, 2026'
                '${name == 'Transaction_record.pdf' ? ', added after request' : ''}',
            isButton: true,
            hasTapAction: true,
          ),
        );
      }
      handle.dispose();
    });

    // Edges and corners, not only the View label.
    const Map<String, Alignment> spots = {
      'top left': Alignment(-0.9, -0.8),
      'center': Alignment.center,
      'bottom right': Alignment(0.9, 0.8),
    };

    spots.forEach((spot, alignment) {
      testWidgets('Tapping a row at the $spot opens one preview', (
        tester,
      ) async {
        await openReview(tester);
        final Offset point = alignment.withinRect(
          tester.getRect(viewOf('Payment_receipt.jpg')),
        );
        await tester.tapAt(point);
        await tester.tapAt(point);
        await tester.pumpAndSettle();
        expect(sheet, findsOneWidget);
        expect(
          tester.widget<EvidencePreviewSheet>(sheet).file.name,
          'Payment_receipt.jpg',
        );
        await tester.tap(sheetButton('Cancel'));
        await tester.pumpAndSettle();
        expect(sheet, findsNothing);
      });
    });

    testWidgets('Dragging from a row opens nothing', (tester) async {
      await openReview(tester);
      await tester.drag(viewOf('Seller_profile.png'), const Offset(0, -100));
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
    });

    testWidgets('Rows are at least 48 tall, and tiles are readable', (
      tester,
    ) async {
      await openReview(tester);
      for (final name in files.keys) {
        expect(tester.getSize(viewOf(name)).height, greaterThanOrEqualTo(48));
      }
      for (final element
          in find
              .descendant(
                of: find.byType(EvidenceTile),
                matching: find.byType(Text),
              )
              .evaluate()) {
        expect(
          contrast((element.widget as Text).style!.color!, AppColors.blushPink),
          greaterThan(4.5),
        );
      }
    });

    testWidgets('Missing or unknown reports show a safe placeholder', (
      tester,
    ) async {
      for (final Object? argument in [null, 'ITP-0000', 42, 'ITP-2026-0123']) {
        await openRoute(
          tester,
          RouteSettings(name: AppRoutes.evidenceReview, arguments: argument),
        );
        expect(tester.takeException(), isNull);
        expect(review, findsNothing);
        expect(find.widgetWithText(AppBar, 'Evidence Review'), findsOneWidget);
        expect(find.text('Not implemented yet'), findsOneWidget);
      }
    });
  });

  group('Preview', () {
    for (final name in files.keys) {
      testWidgets('View opens one preview for $name', (tester) async {
        await openReview(tester);
        await openPreview(tester, name);
        final Iterable<Text> texts = tester.widgetList<Text>(
          find.descendant(of: sheet, matching: find.byType(Text)),
        );
        // The same layout for every file. Only the name changes.
        expect(
          [for (final text in texts) plain(text.data!)],
          [name, 'Evidence preview', 'Download', demoNote, 'Cancel'],
        );
        expect(
          find.descendant(of: sheet, matching: find.byType(Image)),
          findsNothing,
        );
      });
    }

    testWidgets('Cancel closes only the preview, even when tapped twice', (
      tester,
    ) async {
      await openReview(tester);
      await openPreview(tester);
      await tester.tap(sheetButton('Cancel'));
      await tester.tap(sheetButton('Cancel'), warnIfMissed: false);
      await tester.pumpAndSettle();
      await expectBackOnReview(tester);
    });

    testWidgets('Phone back closes only the preview', (tester) async {
      await openReview(tester);
      await openPreview(tester);
      await back(tester);
      await expectBackOnReview(tester);

      await back(tester);
      expect(find.byType(ReportDetailView), findsOneWidget);
    });

    testWidgets('Scrim tap closes only the preview', (tester) async {
      await openReview(tester);
      await openPreview(tester);
      await tester.tapAt(const Offset(195, 100));
      await tester.tapAt(const Offset(195, 100));
      await tester.pumpAndSettle();
      await expectBackOnReview(tester);
    });

    testWidgets('Swipe down closes only the preview', (tester) async {
      await openReview(tester);
      await openPreview(tester);
      await tester.fling(
        find.descendant(of: sheet, matching: find.byType(EvidenceTile)),
        const Offset(0, 300),
        1500,
      );
      await tester.pumpAndSettle();
      await expectBackOnReview(tester);
    });

    testWidgets('A small drag keeps the preview open', (tester) async {
      await openReview(tester);
      await openPreview(tester);
      await tester.drag(
        find.descendant(of: sheet, matching: find.byType(EvidenceTile)),
        const Offset(0, 40),
      );
      await tester.pumpAndSettle();
      expect(sheet, findsOneWidget);
    });

    testWidgets('Scrim has the Figma color and covers the page and nav', (
      tester,
    ) async {
      await openReview(tester);
      await openPreview(tester);
      final ModalBarrier barrier = tester.widget<ModalBarrier>(
        find.byType(ModalBarrier).last,
      );
      expect(barrier.color, AppColors.textDark.withValues(alpha: 0.45));

      // A tap over the nav or arrow closes the sheet but does not go through.
      for (final Finder covered in [backArrow, viewOf('Chat_screenshot.png')]) {
        await tester.tapAt(tester.getCenter(covered));
        await tester.pumpAndSettle();
        expect(sheet, findsNothing);
        expect(review, findsOneWidget);
        await openPreview(tester);
      }
    });

    testWidgets('Download is disabled and changes nothing', (tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await openReview(tester);
      await openPreview(tester);

      expect(
        tester.getSemantics(sheetButton('Download')),
        isSemantics(
          label: 'Download',
          isButton: true,
          hasEnabledState: true,
          isEnabled: false,
          hasTapAction: false,
        ),
      );
      expect(
        tester.getSemantics(sheetButton('Cancel')),
        isSemantics(
          label: 'Cancel',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );

      await tester.tap(sheetButton('Download'));
      await tester.pumpAndSettle();
      expect(sheet, findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.byType(Dialog), findsNothing);

      // Unlike Figma, it looks disabled: grey, and different from Cancel.
      Material look(String label) => tester.widget<Material>(
        find.descendant(
          of: sheetButton(label),
          matching: find.byType(Material),
        ),
      );
      expect(look('Download').color, AppColors.softGrey);
      expect(look('Download').color, isNot(look('Cancel').color));
      expect(
        contrast(
          tester.widget<Text>(find.text('Download')).style!.color!,
          AppColors.softGrey,
        ),
        greaterThan(4.5),
      );

      // The demo note sits between Download and Cancel.
      final Rect note = tester.getRect(find.byType(DemoNote));
      expect(
        note.top,
        greaterThan(tester.getRect(sheetButton('Download')).bottom),
      );
      expect(note.bottom, lessThan(tester.getRect(sheetButton('Cancel')).top));
      handle.dispose();
    });

    testWidgets('Keeps the Figma preview size, and fits on screen', (
      tester,
    ) async {
      await openReview(tester);
      await openPreview(tester);
      final Rect rect = tester.getRect(sheet);
      // Taller than Figma's 391 because of the demo note.
      expect(rect.height, greaterThan(391));
      expect(rect.top, greaterThan(0));
      expect(rect.bottom, 844);
      for (final label in ['Download', 'Cancel']) {
        expect(
          tester.getSize(sheetButton(label)).height,
          greaterThanOrEqualTo(48),
        );
      }
      expect(
        tester.getSize(
          find.descendant(of: sheet, matching: find.byType(EvidenceTile)),
        ),
        const Size(358, 200),
      );
    });

    testWidgets('Keeps clear of the phone gesture bar', (tester) async {
      await openReview(tester);
      tester.view.padding = const FakeViewPadding(bottom: 34);
      tester.view.viewPadding = const FakeViewPadding(bottom: 34);
      await tester.pumpAndSettle();
      await openPreview(tester);
      expect(
        tester.getRect(sheetButton('Cancel')).bottom,
        closeTo(844 - 34 - 22, 0.5),
      );
    });
  });

  group('Tabs', () {
    final Map<String, Finder> tabs = {
      'Related': find.byType(RelatedIncidentsView),
      // The Access tab opens Figma 5.12 Personnel Access, not 6.10.
      'Access': find.byType(PersonnelAccessView),
    };

    for (final fromList in [false, true]) {
      final String from = fromList ? 'list' : 'dashboard';

      tabs.forEach((label, page) {
        testWidgets('$label, opened from the $from, clears to the dashboard', (
          tester,
        ) async {
          await openReview(tester, fromList: fromList);
          await doubleTap(tester, inNav(label));
          expect(page, findsOneWidget);
          await back(tester);
          expectOnlyDashboard();

          // The dashboard must still respond.
          await doubleTap(tester, find.text('Review Report').first);
          expect(find.byType(ReportDetailView), findsOneWidget);
        });
      });

      testWidgets('Home, opened from the $from, returns to the dashboard', (
        tester,
      ) async {
        await openReview(tester, fromList: fromList);
        await doubleTap(tester, inNav('Home'));
        expectOnlyDashboard();
        await doubleTap(tester, inNav('Reports'));
        expect(find.byType(IncidentReportsView), findsOneWidget);
      });
    }

    testWidgets('Tabs still work after closing a preview', (tester) async {
      await openReview(tester);
      await openPreview(tester);
      await back(tester);
      await doubleTap(tester, inNav('Home'));
      expectOnlyDashboard();
    });

    testWidgets('Reports is selected and returns to the list', (tester) async {
      await openReview(tester);
      expect(
        tester
            .widget<PersonnelBottomNav>(find.byType(PersonnelBottomNav))
            .selectedTab,
        PersonnelTab.reports,
      );
      await doubleTap(tester, inNav('Reports'));
      expect(find.byType(IncidentReportsView), findsOneWidget);
      expect(review, findsNothing);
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

    screens.forEach((name, screen) {
      testWidgets('No overflow, and Cancel is reachable: $name', (
        tester,
      ) async {
        await openReview(tester, size: screen.$1, textScale: screen.$2);
        expect(tester.takeException(), isNull);

        final Finder last = find.byType(EvidenceRow).last;
        await tester.ensureVisible(last);
        await tester.pumpAndSettle();
        expect(
          tester.getRect(last).bottom,
          lessThanOrEqualTo(
            tester.getRect(find.byType(PersonnelBottomNav)).top,
          ),
        );

        await openPreview(tester, 'Transaction_record.pdf');
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(sheetButton('Cancel'));
        await tester.pumpAndSettle();
        await tester.tap(sheetButton('Cancel'));
        await tester.pumpAndSettle();
        expect(sheet, findsNothing);
        expect(review, findsOneWidget);
      });
    });

    for (final (Size size, double scale) in [
      (const Size(320, 568), 1.5),
      (const Size(320, 568), 2.0),
      (const Size(360, 640), 2.0),
    ]) {
      testWidgets('Names break only at _ or the dot, dates never: '
          '${size.width} at ${scale}x', (tester) async {
        await loadInter(tester);
        await openReview(tester, size: size, textScale: scale);
        expect(tester.takeException(), isNull);
        for (final element
            in find
                .descendant(
                  of: find.byType(EvidenceRow),
                  matching: find.byType(Text),
                )
                .evaluate()) {
          final RenderParagraph paragraph =
              element.renderObject! as RenderParagraph;
          final String text = (element.widget as Text).data!;
          final TextPainter painter = TextPainter(
            text: TextSpan(text: text, style: paragraph.text.style),
            textScaler: paragraph.textScaler,
            textDirection: TextDirection.ltr,
          )..layout(maxWidth: paragraph.size.width);
          // Every line must end where a break is allowed.
          for (final line in painter.computeLineMetrics().skip(1)) {
            final int start = painter
                .getPositionForOffset(
                  Offset(0, line.baseline - line.ascent + 1),
                )
                .offset;
            final String before = text.substring(0, start);
            expect(
              before.endsWith('\u200B') || before.endsWith(' '),
              isTrue,
              reason: 'Broke "${plain(text)}" after "${plain(before)}"',
            );
          }
          painter.dispose();
        }
      });
    }

    testWidgets('Long file names wrap without overflow', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      const EvidenceFile file = EvidenceFile(
        name: 'A_very_long_file_name_that_keeps_going_and_going_2026.png',
        type: 'PNG',
        uploadedLabel: 'Nov 21, 2026',
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => EvidenceRow(
                file: file,
                onView: () => EvidencePreviewSheet.show(context, file),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('View'));
      await tester.pumpAndSettle();
      expect(sheet, findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
