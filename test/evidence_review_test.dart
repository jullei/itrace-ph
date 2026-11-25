import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_router.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/app/app_theme.dart';
import 'package:itraceph/shared/constants/app_colors.dart';
import 'package:itraceph/shared/widgets/personnel_bottom_nav.dart';
import 'package:itraceph/shared/widgets/personnel_top_bar.dart';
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
import 'package:itraceph/slot5_incident_management/views/widgets/personnel_button.dart';

const Map<String, String> files = {
  'Chat_screenshot.png': 'PNG',
  'Payment_receipt.jpg': 'JPG',
  'Seller_profile.png': 'PNG',
  'Transaction_record.pdf': 'PDF',
};

final Finder review = find.byType(EvidenceReviewView);
final Finder sheet = find.byType(EvidencePreviewSheet);
final Finder backArrow = find.descendant(
  of: find.byType(PersonnelTopBar),
  matching: find.byType(InkResponse),
);

Finder inNav(String label) => find.descendant(
  of: find.byType(PersonnelBottomNav),
  matching: find.text(label),
);

Finder viewOf(String name) => find.descendant(
  of: find.widgetWithText(EvidenceRow, name),
  matching: find.text('View'),
);

Finder sheetButton(String label) => find.descendant(
  of: sheet,
  matching: find.widgetWithText(PersonnelButton, label),
);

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
  await doubleTap(tester, find.text('Review all'));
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

      await doubleTap(tester, find.text('Review all'));
      expect(review, findsOneWidget);
      await back(tester);
      expect(find.byType(ReportDetailView), findsOneWidget);
    });

    testWidgets('Matches the Figma text in order', (tester) async {
      await openReview(tester);
      expect(find.text('Evidence Review'), findsOneWidget);
      final Iterable<Text> texts = tester.widgetList<Text>(
        find.descendant(
          of: find.byType(EvidenceRow),
          matching: find.byType(Text),
        ),
      );
      expect(
        [for (final text in texts) text.data],
        [
          for (final MapEntry(key: name, value: type) in files.entries) ...[
            type,
            name,
            '$type · Uploaded Nov 21, 2026',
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

    testWidgets('Only the arrow and View are tappable', (tester) async {
      await openReview(tester);
      expect(
        find.descendant(
          of: find.byType(SingleChildScrollView),
          matching: find.bySubtype<InkResponse>(),
        ),
        findsNWidgets(1 + files.length),
      );
      for (final tile in find.byType(EvidenceTile).evaluate()) {
        expect(
          find.ancestor(
            of: find.byWidget(tile.widget),
            matching: find.bySubtype<InkResponse>(),
          ),
          findsNothing,
        );
      }
    });

    testWidgets('Each View tells screen readers its file', (tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await openReview(tester);
      for (final name in files.keys) {
        expect(find.bySemanticsLabel('View $name'), findsOneWidget);
      }
      handle.dispose();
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
          [for (final text in texts) text.data],
          [name, 'Evidence preview', 'Download', 'Cancel'],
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

      // It looks the same as Cancel, as in Figma.
      Material look(String label) => tester.widget<Material>(
        find.descendant(
          of: sheetButton(label),
          matching: find.byType(Material),
        ),
      );
      expect(look('Download').color, look('Cancel').color);
      expect(look('Download').shape, look('Cancel').shape);
      handle.dispose();
    });

    testWidgets('Matches the Figma sizes', (tester) async {
      await openReview(tester);
      await openPreview(tester);
      final Rect rect = tester.getRect(sheet);
      expect(rect.height, closeTo(391, 0.5));
      expect(rect.bottom, 844);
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
    const Map<String, String> tabs = {
      'Records': 'Incident Records',
      'Related': 'Related Incidents',
      'Access': 'Manage Evidence & Access',
    };

    for (final fromList in [false, true]) {
      final String from = fromList ? 'list' : 'dashboard';

      tabs.forEach((label, title) {
        testWidgets('$label, opened from the $from, clears to the dashboard', (
          tester,
        ) async {
          await openReview(tester, fromList: fromList);
          await doubleTap(tester, inNav(label));
          expect(find.widgetWithText(AppBar, title), findsOneWidget);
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

    testWidgets('Reports is selected and stays here', (tester) async {
      await openReview(tester);
      expect(
        tester
            .widget<PersonnelBottomNav>(find.byType(PersonnelBottomNav))
            .selectedTab,
        PersonnelTab.reports,
      );
      await doubleTap(tester, inNav('Reports'));
      expect(review, findsOneWidget);
    });
  });

  group('Layout', () {
    const Map<String, (Size, double)> screens = {
      '390x844': (Size(390, 844), 1),
      '412x915': (Size(412, 915), 1),
      '360x640': (Size(360, 640), 1),
      '320x568': (Size(320, 568), 1),
      'large text': (Size(390, 844), 1.5),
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
