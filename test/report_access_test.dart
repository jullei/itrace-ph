import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/app/app_theme.dart';
import 'package:itraceph/shared/constants/app_colors.dart';
import 'package:itraceph/shared/models/report_status.dart';
import 'package:itraceph/shared/widgets/demo_note.dart';
import 'package:itraceph/shared/widgets/personnel_bottom_nav.dart';
import 'package:itraceph/shared/widgets/personnel_top_bar.dart';
import 'package:itraceph/shared/widgets/route_placeholder.dart';
import 'package:itraceph/shared/widgets/status_pill.dart';
import 'package:itraceph/slot5_incident_management/views/incident_records_view.dart';
import 'package:itraceph/slot5_incident_management/views/personnel_dashboard_view.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/action_button.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/evidence_preview_sheet.dart';
import 'package:itraceph/slot6_access_control_connection_detection/controllers/related_links_session.dart';
import 'package:itraceph/slot6_access_control_connection_detection/controllers/report_access_controller.dart';
import 'package:itraceph/slot6_access_control_connection_detection/services/report_access_source.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/case_details_view.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/report_access_view.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/widgets/case_updated_banner.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/widgets/evidence_viewer_card.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/widgets/tag_pill.dart';

import 'slot6_test_helpers.dart';

final Finder reportScreen = find.byType(ReportAccessView);
final Finder caseScreen = find.byType(CaseDetailsView);
final Finder viewer = find.byType(EvidenceViewerCard);

/// 6.6 → ITP-2026-0098.
Future<RelatedLinksSession> open67(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  final RelatedLinksSession session = await openLinkedCase(
    tester,
    size: size,
    textScale: textScale,
  );
  await doubleTap(tester, caseRowOf('ITP-2026-0098'));
  expect(reportScreen, findsOneWidget);
  return session;
}

/// 6.7 alone, with a fixed clock.
Future<void> pump67(WidgetTester tester, DateTime now) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      // A new app each time, so the screen reads the clock again.
      key: UniqueKey(),
      theme: AppTheme.light,
      home: ReportAccessView(
        report: reportAccessSource.find('ITP-2026-0098')!,
        clock: () => now,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// The asset shown in the large preview.
String previewIcon(WidgetTester tester) {
  final Image image = tester.widget(
    find
        .descendant(
          of: find.bySemanticsLabel(RegExp('Tap to open full size')),
          matching: find.byType(Image),
        )
        .first,
  );
  return (image.image as AssetImage).assetName;
}

void main() {
  group('Navigation', () {
    testWidgets('0098 opens 6.7 once, above 6.6', (tester) async {
      await open67(tester);
      expect(find.byType(ReportAccessView, skipOffstage: false), findsOne);
      expect(find.byType(CaseDetailsView, skipOffstage: false), findsOne);
      expect(
        find.byType(PersonnelDashboardView, skipOffstage: false),
        findsOneWidget,
      );
      final RouteSettings settings = ModalRoute.of(
        tester.element(reportScreen),
      )!.settings;
      expect(settings.name, AppRoutes.reportAccess);
      expect(settings.arguments, 'ITP-2026-0098');
    });

    testWidgets('0071 has no details: its placeholder opens once', (
      tester,
    ) async {
      await openLinkedCase(tester);
      await doubleTap(tester, caseRowOf('ITP-2026-0071'));
      expect(find.widgetWithText(AppBar, 'Report Details'), findsOneWidget);
      expect(find.byType(RoutePlaceholder), findsOneWidget);
      expect(reportScreen, findsNothing);
      await back(tester);
      expect(caseScreen, findsOneWidget);
    });

    testWidgets('Back returns to 6.6 with the link still shown', (
      tester,
    ) async {
      final RelatedLinksSession session = await open67(tester);
      await back(tester);
      expect(caseScreen, findsOneWidget);
      expect(find.byType(CaseUpdatedBanner), findsOneWidget);
      expect(find.text('Link confirmed · J. Reyes'), findsOneWidget);
      expect(session.isLinked('ITP-2026-0098'), isTrue);
    });

    testWidgets('The back arrow also returns to 6.6', (tester) async {
      await open67(tester);
      final PersonnelTopBar bar = tester.widget(find.byType(PersonnelTopBar));
      expect(bar.title, 'Report Details');
      bar.onBack();
      await tester.pumpAndSettle();
      expect(caseScreen, findsOneWidget);
    });

    testWidgets('Home, tapped twice, leaves exactly one dashboard', (
      tester,
    ) async {
      await open67(tester);
      await doubleTap(tester, homeIcon());
      expectOnlyDashboard();
      expect(find.byType(ReportAccessView, skipOffstage: false), findsNothing);
      expect(find.byType(CaseDetailsView, skipOffstage: false), findsNothing);
    });

    testWidgets('Reports is selected; another tab clears to the dashboard', (
      tester,
    ) async {
      await open67(tester);
      expect(
        tester
            .widget<PersonnelBottomNav>(find.byType(PersonnelBottomNav))
            .selectedTab,
        PersonnelTab.reports,
      );
      await doubleTap(tester, inNav('Records'));
      expect(find.byType(IncidentRecordsView), findsOneWidget);
      expect(find.byType(ReportAccessView, skipOffstage: false), findsNothing);
      await back(tester);
      expectOnlyDashboard();
    });
  });

  group('Content', () {
    testWidgets('Header: title, reference, Verified, Viewing as Officer', (
      tester,
    ) async {
      await open67(tester);
      expect(find.text('Instant loan fee scam'), findsOneWidget);
      expect(find.text('ITP-2026-0098 · Nov 10'), findsOneWidget);
      final StatusPill status = tester.widget(find.byType(StatusPill));
      expect(status.status, ReportStatus.verified);
      expect(find.widgetWithText(TagPill, 'Viewing as Officer'), findsOne);
    });

    testWidgets('Incident details and the authorized reporter', (tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await open67(tester);
      for (final text in [
        'INCIDENT DETAILS',
        '@fastloan.ph',
        'Nov 10, 2026',
        'Asked for a ₱2,000 “insurance fee” before release.',
        'REPORTER · UNMASKED FOR YOUR ROLE',
        'Ana R.',
        '+63 917 ••• 4821',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(find.bySemanticsLabel('Account: @fastloan.ph'), findsOneWidget);
      expect(find.bySemanticsLabel('Name: Ana R.'), findsOneWidget);
      // The masked digits are read as words, not as dots.
      expect(
        find.bySemanticsLabel('Phone: +63 917 hidden digits 4821'),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('Honest wording replaces the encryption and audit claims', (
      tester,
    ) async {
      await open67(tester);
      for (final text in [
        'EVIDENCE · SAMPLE FILES',
        '3 files · sample previews only',
        'ACCESS · THIS SESSION',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(
        find.widgetWithText(DemoNote, ReportAccessView.demoNote),
        findsOneWidget,
      );
      expect(
        ReportAccessView.demoNote,
        'Demo only. Nothing is encrypted, and this view is not logged or '
        'saved.',
      );
      for (final text in [
        'EVIDENCE · DECRYPTED FOR THIS SESSION',
        '3 files · stored encrypted, opened only with access',
        'ACCESS LOGGED',
        'Who, what and when are saved to the audit trail.',
      ]) {
        expect(find.text(text), findsNothing, reason: text);
      }
    });

    testWidgets('The access note uses the clock, as "Today HH:MM"', (
      tester,
    ) async {
      await pump67(tester, DateTime(2026, 11, 27, 10, 42));
      expect(
        find.text('J. Reyes viewed this report · Today 10:42'),
        findsOneWidget,
      );
      await pump67(tester, DateTime(2026, 11, 27, 9, 5));
      expect(
        find.text('J. Reyes viewed this report · Today 09:05'),
        findsOneWidget,
      );
    });
  });

  group('Evidence', () {
    testWidgets('Chips change the preview; the PDF shows the document icon', (
      tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await open67(tester);
      await tester.ensureVisible(viewer);
      await tester.pumpAndSettle();

      expect(
        find.descendant(of: viewer, matching: find.text('screenshot-1.png')),
        findsOneWidget,
      );
      expect(previewIcon(tester), 'assets/icons/image.png');
      expect(
        tester.getSemantics(find.bySemanticsLabel('Show screenshot-1.png')),
        isSemantics(
          isButton: true,
          isSelected: true,
          isInMutuallyExclusiveGroup: true,
        ),
      );

      await tester.tap(find.text('screenshot-2'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: viewer, matching: find.text('screenshot-2.png')),
        findsOneWidget,
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Show screenshot-1.png')),
        isSemantics(
          isButton: true,
          isSelected: false,
          isInMutuallyExclusiveGroup: true,
        ),
      );

      // receipt.pdf is both a chip and the preview's title now.
      await tester.tap(find.bySemanticsLabel('Show receipt.pdf'));
      await tester.pumpAndSettle();
      expect(previewIcon(tester), 'assets/icons/tip_document.png');
      expect(
        find.bySemanticsLabel('receipt.pdf. Tap to open full size'),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('Images use the picture icon; receipt.pdf the document icon', (
      tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await open67(tester);
      await tester.ensureVisible(viewer);
      await tester.pumpAndSettle();

      const Map<String, String> icons = {
        'screenshot-1.png': 'assets/icons/image.png',
        'screenshot-2.png': 'assets/icons/image.png',
        'receipt.pdf': 'assets/icons/tip_document.png',
      };
      for (final MapEntry(key: file, value: asset) in icons.entries) {
        await tester.tap(find.bySemanticsLabel('Show $file'));
        await tester.pumpAndSettle();

        final Image icon = tester.widget(
          find
              .descendant(
                of: find.bySemanticsLabel('$file. Tap to open full size'),
                matching: find.byType(Image),
              )
              .first,
        );
        expect((icon.image as AssetImage).assetName, asset, reason: file);
        // Both tinted Text Muted, both 22 tall, and neither read out.
        expect(icon.color, AppColors.textMuted, reason: file);
        expect(icon.height, 22, reason: file);
        expect(icon.excludeFromSemantics, isTrue, reason: file);
      }
      handle.dispose();
    });

    testWidgets('The preview opens Slot 5 sheet once; Download stays off', (
      tester,
    ) async {
      await open67(tester);
      final Finder preview = find.text('Tap to open full size');
      await tester.ensureVisible(preview);
      await tester.pumpAndSettle();
      await tester.tap(preview);
      await tester.tap(preview, warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(find.byType(EvidencePreviewSheet), findsOneWidget);
      final Finder sheet = find.byType(EvidencePreviewSheet);
      // Slot 5's sheet adds invisible line-break points to file names.
      expect(
        find.descendant(
          of: sheet,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Text &&
                widget.data?.replaceAll('\u200B', '') == 'screenshot-1.png',
          ),
        ),
        findsOneWidget,
      );
      final ActionButton download = tester.widget(
        find.widgetWithText(ActionButton, 'Download'),
      );
      expect(download.onTap, isNull);
      expect(find.text('Demo only. Files cannot be downloaded.'), findsOne);

      await tester.tap(find.widgetWithText(ActionButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(EvidencePreviewSheet), findsNothing);
      expect(reportScreen, findsOneWidget);
    });

    testWidgets('Decorative icons are not read out', (tester) async {
      await open67(tester);
      // S4's own icons: the page content, without the shared top bar.
      final Iterable<Element> images = find
          .descendant(
            of: find.byType(EvidenceViewerCard),
            matching: find.byType(Image),
          )
          .evaluate();
      expect(images, isNotEmpty);
      for (final element in images) {
        final Image image = element.widget as Image;
        expect(
          image.excludeFromSemantics,
          isTrue,
          reason: (image.image as AssetImage).assetName,
        );
      }
    });
  });

  group('Controller and data source', () {
    testWidgets('Selecting, previewing once, and the clock', (tester) async {
      final GlobalKey<NavigatorState> key = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(navigatorKey: key, home: const SizedBox()),
      );
      final ReportAccessController controller = ReportAccessController(
        key.currentState!,
        reportAccessSource.find('ITP-2026-0098')!,
        clock: () => DateTime(2026, 11, 27, 23, 7),
      );
      addTearDown(controller.dispose);

      expect(
        controller.accessNote,
        'J. Reyes viewed this report · Today 23:07',
      );
      expect(controller.selectedEvidence!.fileName, 'screenshot-1.png');
      controller.select(2);
      expect(controller.selectedEvidence!.fileName, 'receipt.pdf');
      controller.select(9);
      expect(controller.selectedIndex, 2);

      // While the first preview is open, a second request is ignored.
      int shown = 0;
      final Completer<void> closed = Completer<void>();
      Future<void> show(_) {
        shown++;
        return closed.future;
      }

      final Future<void> first = controller.openPreview(show: show);
      await controller.openPreview(show: show);
      expect(shown, 1);
      closed.complete();
      await first;
      // Once closed, it can open again.
      final Future<void> again = controller.openPreview(
        show: (_) async {
          shown++;
        },
      );
      await again;
      expect(shown, 2);
    });

    test('The app uses the sample source; unknown references are null', () {
      expect(reportAccessSource, isA<SampleReportAccessSource>());
      expect(reportAccessSource.find('ITP-2026-0071'), isNull);
      expect(reportAccessSource.find('ITP-2026-0098')!.fileCount, 3);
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
        await open67(tester, size: layout.$1, textScale: layout.$2);
        expect(tester.takeException(), isNull);
        expectNoBrokenWords(tester, reportScreen);
        expectNothingClipped(tester, reportScreen);
        await tester.drag(
          find.byType(Scrollable).first,
          const Offset(0, -4000),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expectNoBrokenWords(tester, reportScreen);
        expectNothingClipped(tester, reportScreen);
      });
    });

    testWidgets('Chips and the preview can be tapped 44 tall', (tester) async {
      await open67(tester);
      for (final label in ['screenshot-1', 'screenshot-2', 'receipt.pdf']) {
        final Finder chip = find.ancestor(
          of: find.descendant(of: viewer, matching: find.text(label)),
          matching: find.byType(InkWell),
        );
        expect(tester.getSize(chip.first).height, greaterThanOrEqualTo(44));
      }
    });
  });
}
