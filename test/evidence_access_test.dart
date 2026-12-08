import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_router.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/app/app_theme.dart';
import 'package:itraceph/shared/constants/app_colors.dart';
import 'package:itraceph/shared/widgets/demo_note.dart';
import 'package:itraceph/shared/widgets/personnel_bottom_nav.dart';
import 'package:itraceph/slot5_incident_management/views/personnel_access_view.dart';
import 'package:itraceph/shared/widgets/personnel_top_bar.dart';
import 'package:itraceph/shared/widgets/route_placeholder.dart';
import 'package:itraceph/slot5_incident_management/views/personnel_dashboard_view.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/action_button.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/evidence_preview_sheet.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/small_button.dart';
import 'package:itraceph/slot6_access_control_connection_detection/controllers/evidence_access_controller.dart';
import 'package:itraceph/slot6_access_control_connection_detection/models/access_log_entry.dart';
import 'package:itraceph/slot6_access_control_connection_detection/models/evidence_access.dart';
import 'package:itraceph/slot6_access_control_connection_detection/services/evidence_access_source.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/evidence_access_view.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/report_access_view.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/widgets/access_switch.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/widgets/evidence_files_card.dart';

import 'slot6_test_helpers.dart';

final Finder screen = find.byType(EvidenceAccessView);

/// A fixed "now" for the log's "Today".
final DateTime now = DateTime(2026, 11, 28, 15, 30);

EvidenceAccess sample() =>
    SampleEvidenceAccessSource(clock: () => now).find('ITP-2026-0131')!;

/// 6.10 alone, with the fixed clock.
Future<void> pump610(
  WidgetTester tester, {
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
      theme: AppTheme.light,
      onGenerateRoute: AppRouter.onGenerateRoute,
      home: EvidenceAccessView(access: sample(), clock: () => now),
    ),
  );
  await tester.pumpAndSettle();
}

Finder rowOf(String name) => find.bySemanticsLabel(RegExp('^$name, '));

AccessSwitch switchIn(WidgetTester tester, String name) => tester.widget(
  find.descendant(of: rowOf(name), matching: find.byType(AccessSwitch)),
);

void main() {
  group('Entry paths', () {
    // The Access tab now routes to Personnel Access (5.12), not 6.10.
    // Full tab-routing coverage lives in personnel_access_test.dart.
    testWidgets('The Access tab opens PersonnelAccessView, not 6.10', (
      tester,
    ) async {
      await openDashboard(tester);
      await doubleTap(tester, inNav('Access'));
      // PersonnelAccessView (5.12) is shown, not EvidenceAccessView (6.10).
      expect(
        find.byType(PersonnelAccessView, skipOffstage: false),
        findsOneWidget,
      );
      expect(screen, findsNothing);
      expect(
        tester
            .widget<PersonnelBottomNav>(find.byType(PersonnelBottomNav))
            .selectedTab,
        PersonnelTab.access,
      );
    });

    testWidgets('The dashboard row opens 6.10; the back arrow returns', (
      tester,
    ) async {
      await openDashboard(tester);
      await doubleTap(tester, find.text('Manage Evidence & Access'));
      expect(screen, findsOneWidget);
      final PersonnelTopBar bar = tester.widget(find.byType(PersonnelTopBar));
      expect(bar.title, 'Manage Evidence & Access');
      // A tab page: no Home icon.
      expect(bar.onHome, isNull);
      bar.onBack();
      await tester.pumpAndSettle();
      expect(find.byType(PersonnelDashboardView), findsOneWidget);
      expect(
        find.byType(EvidenceAccessView, skipOffstage: false),
        findsNothing,
      );
    });

    testWidgets('6.8 View evidence opens 6.10; Back returns to 6.8', (
      tester,
    ) async {
      await openLinkedCase(tester);
      await doubleTap(tester, caseRowOf('ITP-2026-0131'));
      await doubleTap(tester, find.text('View evidence · 3 files'));
      expect(screen, findsOneWidget);
      expect(
        find.text('ITP-2026-0131 · Fake loan app: upfront fee'),
        findsOneWidget,
      );
      await back(tester);
      expect(find.byType(ReportAccessView), findsOneWidget);
      expect(find.text('Reporter chose to stay anonymous'), findsOneWidget);
    });

    // The Access tab now goes to PersonnelAccessView (5.12). Double-tapping
    // while already on that screen does nothing (PersonnelTabs guard).
    testWidgets('Access does nothing while PersonnelAccessView is open', (
      tester,
    ) async {
      await openDashboard(tester);
      await doubleTap(tester, inNav('Access'));
      await doubleTap(tester, inNav('Access'));
      // Still on Personnel Access; not duplicated.
      expect(
        find.byType(PersonnelAccessView, skipOffstage: false),
        findsOneWidget,
      );
    });

    testWidgets('An unknown report keeps the placeholder', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          onGenerateRoute: AppRouter.onGenerateRoute,
          onGenerateInitialRoutes: (_) => [
            AppRouter.onGenerateRoute(
              const RouteSettings(
                name: AppRoutes.evidenceAccess,
                arguments: 'ITP-2026-0098',
              ),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(RoutePlaceholder), findsOneWidget);
      expect(screen, findsNothing);
    });
  });

  group('Evidence files', () {
    testWidgets('Names, sizes and types, with no encryption claim', (
      tester,
    ) async {
      await pump610(tester);
      expect(
        find.text('ITP-2026-0131 · Fake loan app: upfront fee'),
        findsOneWidget,
      );
      expect(find.text('EVIDENCE FILES · SAMPLE FILES'), findsOneWidget);
      for (final (name, details) in [
        ('screenshot-1.png', '1.2 MB · PNG'),
        ('screenshot-2.png', '980 KB · PNG'),
        ('payment-receipt.pdf', '340 KB · PDF'),
      ]) {
        expect(find.text(name), findsOneWidget, reason: name);
        expect(find.text(details), findsOneWidget, reason: details);
      }
      expect(find.textContaining('ncrypt'), findsNothing);
    });

    testWidgets('Picture icons for images, the document icon for the PDF', (
      tester,
    ) async {
      await pump610(tester);
      final List<Image> icons = [
        for (final element
            in find
                .descendant(
                  of: find.byType(EvidenceFilesCard),
                  matching: find.byType(Image),
                )
                .evaluate())
          element.widget as Image,
      ];
      expect(
        [for (final icon in icons) (icon.image as AssetImage).assetName],
        [
          'assets/icons/image.png',
          'assets/icons/image.png',
          'assets/icons/tip_document.png',
        ],
      );
      for (final icon in icons) {
        expect(icon.color, AppColors.burgundy);
        expect(icon.excludeFromSemantics, isTrue);
      }
    });

    testWidgets('The first Open is filled; the others are outlined', (
      tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await pump610(tester);
      final List<Color?> fills = [
        for (final element in find.byType(SmallButton).evaluate())
          tester
              .widget<Material>(
                find
                    .descendant(
                      of: find.byWidget(element.widget),
                      matching: find.byType(Material),
                    )
                    .first,
              )
              .color,
      ];
      expect(fills, [
        AppColors.burgundy,
        AppColors.pureWhite,
        AppColors.pureWhite,
      ]);
      for (final name in [
        'screenshot-1.png',
        'screenshot-2.png',
        'payment-receipt.pdf',
      ]) {
        final Finder open = find.bySemanticsLabel('Open $name');
        expect(
          tester.getSemantics(open),
          isSemantics(isButton: true, hasTapAction: true),
          reason: name,
        );
        expect(tester.getSize(open).height, greaterThanOrEqualTo(44));
      }
      handle.dispose();
    });

    testWidgets('Open shows Slot 5 sheet once; the log does not change', (
      tester,
    ) async {
      await pump610(tester);
      List<String> logTexts() => [
        for (final element
            in find.bySemanticsLabel(RegExp(r'\d\d:\d\d\.$')).evaluate())
          element.toString(),
      ];
      final int entriesBefore = find
          .textContaining(RegExp('opened|viewed|blocked'))
          .evaluate()
          .length;
      logTexts();

      final Finder open = find.bySemanticsLabel('Open screenshot-2.png');
      await tester.tap(open);
      await tester.tap(open, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byType(EvidencePreviewSheet), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(EvidencePreviewSheet),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Text &&
                widget.data?.replaceAll('\u200B', '') == 'screenshot-2.png',
          ),
        ),
        findsOneWidget,
      );
      final ActionButton download = tester.widget(
        find.widgetWithText(ActionButton, 'Download'),
      );
      expect(download.onTap, isNull);
      await tester.tap(find.widgetWithText(ActionButton, 'Cancel'));
      await tester.pumpAndSettle();

      expect(find.byType(EvidencePreviewSheet), findsNothing);
      expect(
        find.textContaining(RegExp('opened|viewed|blocked')).evaluate().length,
        entriesBefore,
      );
      expect(sample().log, hasLength(3));
    });
  });

  group('Who can open', () {
    testWidgets('Reporter and Admins are fixed; officers can change', (
      tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await pump610(tester);
      expect(find.text('WHO CAN OPEN THIS EVIDENCE'), findsOneWidget);
      // Figma 5.13: "Fixed" beside the two switches that the role sets.
      expect(find.text('Fixed'), findsNWidgets(2));

      for (final (name, scope, fixed) in [
        ('Reporter', 'Own report only', true),
        ('J. Reyes', 'Officer · assigned', false),
        ('L. Cruz', 'Officer · assigned', false),
        ('Admins', 'All reports', true),
      ]) {
        final Finder row = find.bySemanticsLabel('$name, $scope');
        expect(row, findsOneWidget, reason: name);
        expect(
          tester.getSemantics(row),
          isSemantics(
            isToggled: true,
            hasToggledState: true,
            isEnabled: !fixed,
            hasEnabledState: true,
            hasTapAction: !fixed,
            hint: fixed ? 'Set by role' : null,
          ),
          reason: name,
        );
        expect(tester.getSize(row).height, greaterThanOrEqualTo(44));
        final AccessSwitch toggle = switchIn(tester, name);
        expect(toggle.isOn, isTrue);
        expect(toggle.isFixed, fixed);
        expect(
          find.descendant(of: row, matching: find.text('Fixed')),
          fixed ? findsOneWidget : findsNothing,
          reason: name,
        );
      }
      handle.dispose();
    });

    testWidgets('Officer switches change on screen only; fixed ones not', (
      tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await pump610(tester);

      await tester.tap(rowOf('J. Reyes'));
      await tester.pumpAndSettle();
      expect(switchIn(tester, 'J. Reyes').isOn, isFalse);
      expect(
        tester.getSemantics(rowOf('J. Reyes')),
        isSemantics(isToggled: false, hasToggledState: true),
      );
      expect(switchIn(tester, 'L. Cruz').isOn, isTrue);

      await tester.tap(rowOf('J. Reyes'));
      await tester.pumpAndSettle();
      expect(switchIn(tester, 'J. Reyes').isOn, isTrue);

      await tester.tap(rowOf('Reporter'), warnIfMissed: false);
      await tester.tap(rowOf('Admins'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(switchIn(tester, 'Reporter').isOn, isTrue);
      expect(switchIn(tester, 'Admins').isOn, isTrue);

      // The source data never changes.
      expect(sample().permissions.every((p) => p.canOpen), isTrue);
      handle.dispose();
    });

    testWidgets('Fixed switches are muted, as in Figma', (tester) async {
      await pump610(tester);
      Color track(String name) {
        final Finder box = find.descendant(
          of: find.descendant(
            of: rowOf(name),
            matching: find.byType(AccessSwitch),
          ),
          matching: find.byType(AnimatedContainer),
        );
        final RenderBox render = tester.renderObject(box);
        expect(render.hasSize, isTrue);
        final AnimatedContainer widget = tester.widget(box);
        return (widget.decoration! as BoxDecoration).color!;
      }

      expect(track('Reporter'), AppColors.burgundy.withValues(alpha: 0.55));
      expect(track('Admins'), AppColors.burgundy.withValues(alpha: 0.55));
      expect(track('J. Reyes'), AppColors.burgundy);
    });

    // The Access tab now goes to 5.12, so this test uses the dashboard row
    // (Manage Evidence & Access) to reach 6.10 as the report-specific flow.
    testWidgets('A switch change is dropped after leaving 6.10', (
      tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await openDashboard(tester);
      // Dashboard row → Manage Evidence & Access (6.10).
      await doubleTap(tester, find.text('Manage Evidence & Access'));
      expect(screen, findsOneWidget);
      expect(switchIn(tester, 'J. Reyes').isOn, isTrue);

      await tester.tap(rowOf('J. Reyes'));
      await tester.pumpAndSettle();
      expect(switchIn(tester, 'J. Reyes').isOn, isFalse);
      expect(
        tester.getSemantics(rowOf('J. Reyes')),
        isSemantics(isToggled: false, hasToggledState: true),
      );

      await back(tester);
      expect(find.byType(PersonnelDashboardView), findsOneWidget);
      expect(
        find.byType(EvidenceAccessView, skipOffstage: false),
        findsNothing,
      );

      // Nothing was saved: the sample state is back.
      await doubleTap(tester, find.text('Manage Evidence & Access'));
      expect(screen, findsOneWidget);
      expect(switchIn(tester, 'J. Reyes').isOn, isTrue);
      expect(
        tester.getSemantics(rowOf('J. Reyes')),
        isSemantics(isToggled: true, hasToggledState: true),
      );
      handle.dispose();
    });
  });

  group('Access log', () {
    testWidgets('Sample entries, with "Today" from the clock', (tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await pump610(tester);
      expect(find.text('ACCESS LOG · SAMPLE ENTRIES'), findsOneWidget);
      for (final (text, time) in [
        ('J. Reyes opened screenshot-1.png', 'Today, 10:40'),
        ('L. Cruz viewed the report', 'Nov 20, 16:12'),
        ('J. Tan · blocked: not authorized', 'Nov 20, 09:03'),
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
        expect(find.text(time), findsOneWidget, reason: time);
      }
      final Text denied = tester.widget(
        find.text('J. Tan · blocked: not authorized'),
      );
      expect(denied.style!.color, AppColors.burgundy);
      expect(
        find.bySemanticsLabel(
          'J. Tan, blocked, not authorized. Nov 20, 09:03.',
        ),
        findsOneWidget,
      );
      handle.dispose();
    });

    test('Entries are typed records; the first is today at 10:40', () {
      final List<AccessLogEntry> log = sample().log;
      expect(log.first.at, DateTime(2026, 11, 28, 10, 40));
      expect(log.first.action, AccessAction.openedFile);
      expect(log[1].at, DateTime(2026, 11, 20, 16, 12));
      expect(log.last.isDenied, isTrue);
    });
  });

  group('Save access and wording', () {
    testWidgets('Save access stays off, and the note explains why', (
      tester,
    ) async {
      await pump610(tester);
      final ActionButton save = tester.widget(
        find.widgetWithText(ActionButton, 'Save access'),
      );
      expect(save.onTap, isNull);
      expect(
        find.widgetWithText(DemoNote, EvidenceAccessView.demoNote),
        findsOneWidget,
      );
      expect(
        EvidenceAccessView.demoNote,
        'Demo only. Access changes cannot be saved, and nothing is logged.',
      );
      // Even after changing a switch.
      await tester.tap(rowOf('L. Cruz'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ActionButton>(
              find.widgetWithText(ActionButton, 'Save access'),
            )
            .onTap,
        isNull,
      );
      expect(find.text('ENCRYPTED AT REST'), findsNothing);
    });

    testWidgets('Screen readers: Save access is a disabled button', (
      tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await pump610(tester);
      final Finder save = find.widgetWithText(ActionButton, 'Save access');
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();

      // Named, a button, disabled, and with no action to perform.
      expect(
        tester.getSemantics(save),
        isSemantics(
          label: 'Save access',
          isButton: true,
          hasEnabledState: true,
          isEnabled: false,
          hasTapAction: false,
        ),
      );

      // A tap changes nothing.
      await tester.tap(save, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(screen, findsOneWidget);
      expect(
        tester.getSemantics(save),
        isSemantics(isEnabled: false, hasTapAction: false),
      );

      // The reason stays readable.
      expect(
        find.bySemanticsLabel(EvidenceAccessView.demoNote),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('No reporter identity on the screen', (tester) async {
      await pump610(tester);
      const Set<String> allowed = {
        'Manage Evidence & Access',
        'ITP-2026-0131 · Fake loan app: upfront fee',
        'EVIDENCE FILES · SAMPLE FILES',
        'screenshot-1.png',
        '1.2 MB · PNG',
        'screenshot-2.png',
        '980 KB · PNG',
        'payment-receipt.pdf',
        '340 KB · PDF',
        'Open',
        'WHO CAN OPEN THIS EVIDENCE',
        'Fixed',
        'Reporter',
        'Own report only',
        'J. Reyes',
        'Officer · assigned',
        'L. Cruz',
        'Admins',
        'All reports',
        'ACCESS LOG · SAMPLE ENTRIES',
        'J. Reyes opened screenshot-1.png',
        'Today, 10:40',
        'L. Cruz viewed the report',
        'Nov 20, 16:12',
        'J. Tan · blocked: not authorized',
        'Nov 20, 09:03',
        EvidenceAccessView.demoNote,
        'Save access',
      };
      final Set<String> texts = {
        for (final element
            in find
                .descendant(
                  of: find.byType(Scrollable).first,
                  matching: find.byType(RichText),
                )
                .evaluate())
          (element.widget as RichText).text.toPlainText(),
      };
      expect(texts.difference(allowed), isEmpty);
    });
  });

  group('Controller', () {
    testWidgets('Fixed toggles do nothing; Open is double-tap safe', (
      tester,
    ) async {
      final GlobalKey<NavigatorState> key = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(navigatorKey: key, home: const SizedBox()),
      );
      final EvidenceAccessController controller = EvidenceAccessController(
        key.currentState!,
        sample(),
        clock: () => now,
      );
      addTearDown(controller.dispose);

      final reporter = controller.access.permissions.first;
      controller.toggle(reporter);
      expect(controller.canOpen(reporter), isTrue);
      final reyes = controller.access.permissions[1];
      controller.toggle(reyes);
      expect(controller.canOpen(reyes), isFalse);

      int shown = 0;
      final Completer<void> closed = Completer<void>();
      final Future<void> first = controller.openFile(
        controller.access.files.first,
        show: (_) {
          shown++;
          return closed.future;
        },
      );
      await controller.openFile(
        controller.access.files.first,
        show: (_) async {
          shown++;
        },
      );
      expect(shown, 1);
      closed.complete();
      await first;

      expect(controller.timeLabel(controller.access.log.first), 'Today, 10:40');
      expect(controller.subtitle, 'ITP-2026-0131 · Fake loan app: upfront fee');
    });

    test('The app uses the sample source', () {
      expect(evidenceAccessSource, isA<SampleEvidenceAccessSource>());
      expect(evidenceAccessSource.find('ITP-2026-0098'), isNull);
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
      testWidgets('No overflow, broken words or clipping: $name', (
        tester,
      ) async {
        await loadInter(tester);
        await pump610(tester, size: layout.$1, textScale: layout.$2);
        expect(tester.takeException(), isNull);
        expectNoBrokenWords(tester, screen);
        expectNothingClipped(tester, screen);
        await tester.drag(
          find.byType(Scrollable).first,
          const Offset(0, -4000),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expectNoBrokenWords(tester, screen);
        expectNothingClipped(tester, screen);
      });
    });
  });
}
