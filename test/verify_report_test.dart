import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_router.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/app/app_theme.dart';
import 'package:itraceph/shared/constants/app_colors.dart';
import 'package:itraceph/shared/models/report_status.dart';
import 'package:itraceph/shared/widgets/personnel_bottom_nav.dart';
import 'package:itraceph/shared/widgets/status_pill.dart';
import 'package:itraceph/slot5_incident_management/models/sample_personnel_data.dart';
import 'package:itraceph/slot5_incident_management/models/verification_check.dart';
import 'package:itraceph/slot5_incident_management/views/incident_records_view.dart';
import 'package:itraceph/slot5_incident_management/views/incident_reports_view.dart';
import 'package:itraceph/slot5_incident_management/views/personnel_dashboard_view.dart';
import 'package:itraceph/slot5_incident_management/views/report_detail_view.dart';
import 'package:itraceph/slot5_incident_management/views/verify_report_view.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/checklist_row.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/action_button.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/bottom_action_bar.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/hifi_colors.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/report_list_card.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/report_summary_card.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/stat_tile.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/verify_confirm_sheet.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/verify_success_sheet.dart';
import 'package:itraceph/slot5_incident_management/views/personnel_access_view.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/related_incidents_view.dart';

const List<String> labels = [
  'Submitted information reviewed',
  'Evidence examined',
  'Details are complete',
  'Incident is legitimate',
  'Report is relevant and valid',
];
const String helperText = 'Complete all 5 checks to continue';
const String doneText = 'All checks complete';
const String demoNote =
    'Demo only. No findings were saved, the report status was not changed, '
    'and no notification was sent.';
const String confirmMessage =
    'This is a demonstration. No findings will be saved and no notification '
    'will be sent.';

/// Wording that would claim something really happened or will happen.
final List<RegExp> falseClaims = [
  RegExp('successful', caseSensitive: false),
  RegExp('findings (recorded|will be recorded)', caseSensitive: false),
  RegExp('status changed', caseSensitive: false),
  RegExp('will be notified', caseSensitive: false),
  RegExp('^sent to', caseSensitive: false),
];

void expectNoFalseClaims(WidgetTester tester, Finder sheet) {
  for (final String? text in textsIn(tester, sheet)) {
    for (final RegExp claim in falseClaims) {
      expect(claim.hasMatch(text!), isFalse, reason: text);
    }
  }
}

final Finder screen = find.byType(VerifyReportView);
final Finder confirmSheet = find.byType(VerifyConfirmSheet);
final Finder successSheet = find.byType(VerifySuccessSheet);
final Finder placeholder = find.widgetWithText(AppBar, 'Incident Management');
final Finder verifyButton = find.widgetWithText(
  ActionButton,
  'Verify Incident',
);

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

Future<void> tapOnce(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

/// Opens the screen the way a user does.
Future<void> openVerify(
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
  await doubleTap(tester, find.text('Start Review'));
  await doubleTap(tester, find.text('Verify Report'));
  expect(screen, findsOneWidget);
}

List<String> checkedLabels(WidgetTester tester) => [
  for (final row in tester.widgetList<ChecklistRow>(find.byType(ChecklistRow)))
    if (row.isChecked) row.label,
];

bool isEnabled(WidgetTester tester) =>
    tester.widget<ActionButton>(verifyButton).onTap != null;

Future<void> checkAll(WidgetTester tester) async {
  for (final label in labels) {
    await tapOnce(tester, find.text(label));
  }
}

Future<void> openConfirm(WidgetTester tester) async {
  await checkAll(tester);
  await doubleTap(tester, verifyButton);
  expect(confirmSheet, findsOneWidget);
}

Future<void> openSuccess(WidgetTester tester) async {
  await openConfirm(tester);
  await doubleTap(tester, find.text('Confirm Verification'));
  expect(confirmSheet, findsNothing);
  expect(successSheet, findsOneWidget);
}

/// Back on the checklist, with every check kept and the flow still usable.
Future<void> expectChecksKept(WidgetTester tester) async {
  expect(confirmSheet, findsNothing);
  expect(successSheet, findsNothing);
  expect(screen, findsOneWidget);
  expect(checkedLabels(tester), labels);
  expect(isEnabled(tester), isTrue);
  await doubleTap(tester, verifyButton);
  expect(confirmSheet, findsOneWidget);
}

/// Ways to close a sheet besides its buttons.
final Map<String, Future<void> Function(WidgetTester)> dismissals = {
  'phone back': back,
  'scrim tap': (tester) async {
    await tester.tapAt(const Offset(195, 60));
    await tester.tapAt(const Offset(195, 60));
    await tester.pumpAndSettle();
  },
  'swipe down': (tester) async {
    await tester.fling(find.byType(BottomSheet), const Offset(0, 300), 1500);
    await tester.pumpAndSettle();
  },
};

void expectOnlyDashboard() {
  expect(find.byType(PersonnelDashboardView), findsOneWidget);
  for (final Type page in [
    IncidentReportsView,
    ReportDetailView,
    VerifyReportView,
  ]) {
    expect(find.byType(page, skipOffstage: false), findsNothing);
  }
}

List<String?> textsIn(WidgetTester tester, Finder parent) => [
  for (final text in tester.widgetList<Text>(
    find.descendant(of: parent, matching: find.byType(Text)),
  ))
    text.data,
];

double contrast(Color a, Color b) {
  final List<double> l = [a.computeLuminance(), b.computeLuminance()]..sort();
  return (l.last + 0.05) / (l.first + 0.05);
}

void main() {
  group('Screen', () {
    testWidgets('Opens once from Verify Report, and both backs return', (
      tester,
    ) async {
      await openVerify(tester);
      await tester.tap(backArrow);
      await tester.pumpAndSettle();
      expect(find.byType(ReportDetailView), findsOneWidget);
      expect(find.byType(VerifyReportView, skipOffstage: false), findsNothing);

      // Back from Verify lands on 5.3b, which has Verify Report.
      await doubleTap(tester, find.text('Verify Report'));
      expect(screen, findsOneWidget);
      await back(tester);
      expect(find.byType(ReportDetailView), findsOneWidget);
    });

    testWidgets('Matches the Figma text', (tester) async {
      await openVerify(tester);
      for (final text in [
        'Paid ₱4,800 via e-wallet for a pre-loved camera.…',
        'ITP-2026-0124 · Gabrielle Lim · 4 evidence files',
        'Verification checklist',
        '0 of 5',
        '* All 5 checks required',
        helperText,
      ]) {
        expect(find.text(text), findsOneWidget);
      }
      // The screen title and the button share the words "Verify Incident".
      expect(find.text('Verify Incident'), findsNWidgets(2));
      expect(find.text('Verify Report'), findsNothing);
      expect([
        for (final check in VerificationCheck.values) check.label,
      ], labels);
      expect([
        for (final row in tester.widgetList<ChecklistRow>(
          find.byType(ChecklistRow),
        ))
          row.label,
      ], labels);
    });

    testWidgets('Matches the Figma sizes', (tester) async {
      await openVerify(tester);
      expect(
        // The test font is wider than Inter, so the first label wraps here.
        tester.getSize(find.byType(ChecklistRow).at(1)),
        const Size(358, 47),
      );
      // The hi-fi's 358 x 52 button, enabled or not.
      expect(tester.getSize(verifyButton), const Size(358, 52));
      await checkAll(tester);
      expect(tester.getSize(verifyButton), const Size(358, 52));
    });

    testWidgets('Verify Incident is in a bar fixed above the nav', (
      tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await openVerify(tester);
      final Finder bar = find.byType(BottomActionBar);
      final Finder page = find.descendant(
        of: screen,
        matching: find.byType(SingleChildScrollView),
      );
      expect(find.descendant(of: bar, matching: verifyButton), findsOneWidget);
      expect(find.descendant(of: page, matching: bar), findsNothing);
      expect(
        tester.getRect(bar).bottom,
        tester.getRect(find.byType(PersonnelBottomNav)).top,
      );
      expect(tester.getRect(page).bottom, tester.getRect(bar).top);
      expect(tester.getSemantics(bar), isSemantics(label: 'Verification'));
      handle.dispose();
    });

    testWidgets('The helper sits under the button and changes when done', (
      tester,
    ) async {
      await openVerify(tester);
      expect(
        tester.getRect(find.text(helperText)).top,
        greaterThanOrEqualTo(tester.getRect(verifyButton).bottom),
      );
      expect(find.text(doneText), findsNothing);
      await checkAll(tester);
      expect(find.text(helperText), findsNothing);
      expect(
        tester.getRect(find.text(doneText)).top,
        greaterThanOrEqualTo(tester.getRect(verifyButton).bottom),
      );
    });

    testWidgets('The info banner keeps the paper wording', (tester) async {
      await openVerify(tester);
      final Finder banner = find.byWidgetPredicate(
        (widget) =>
            widget is Text &&
            widget.textSpan != null &&
            widget.textSpan!.toPlainText().startsWith("This is the officer's"),
      );
      expect(
        tester.widget<Text>(banner).textSpan!.toPlainText(),
        "This is the officer's first screening. After you confirm, the report "
        "goes to the Admin's second screening before it becomes Verified.",
      );
      expect(find.textContaining('QA'), findsNothing);
    });

    testWidgets('The counter reads "n of 5" and follows the checks', (
      tester,
    ) async {
      await openVerify(tester);
      expect(find.text('0 of 5'), findsOneWidget);
      await tapOnce(tester, find.text(labels[0]));
      await tapOnce(tester, find.text(labels[1]));
      expect(find.text('2 of 5'), findsOneWidget);
      await tapOnce(tester, find.text(labels[1]));
      expect(find.text('1 of 5'), findsOneWidget);
      for (final label in labels.skip(1)) {
        await tapOnce(tester, find.text(label));
      }
      expect(find.text('5 of 5'), findsOneWidget);
    });

    testWidgets('Every row shows the required asterisk', (tester) async {
      await openVerify(tester);
      expect(
        find.descendant(
          of: find.byType(ChecklistRow),
          matching: find.text('*'),
        ),
        findsNWidgets(5),
      );
    });

    testWidgets('Missing or unknown reports show a safe placeholder', (
      tester,
    ) async {
      for (final Object? argument in [null, 'ITP-0000', 42, 'ITP-2026-0123']) {
        await openRoute(
          tester,
          RouteSettings(name: AppRoutes.verifyReport, arguments: argument),
        );
        expect(tester.takeException(), isNull);
        expect(screen, findsNothing);
        expect(find.widgetWithText(AppBar, 'Verify Report'), findsOneWidget);
      }
    });
  });

  group('Checklist', () {
    testWidgets('Starts empty and disabled', (tester) async {
      await openVerify(tester);
      expect(checkedLabels(tester), isEmpty);
      expect(isEnabled(tester), isFalse);
    });

    for (final label in labels) {
      testWidgets('$label can be checked and unchecked', (tester) async {
        await openVerify(tester);
        await tapOnce(tester, find.text(label));
        expect(checkedLabels(tester), [label]);
        await tapOnce(tester, find.text(label));
        expect(checkedLabels(tester), isEmpty);
      });

      testWidgets('All except "$label" stays disabled', (tester) async {
        await openVerify(tester);
        await checkAll(tester);
        expect(isEnabled(tester), isTrue);
        expect(find.text(helperText), findsNothing);
        expect(find.text(doneText), findsOneWidget);

        await tapOnce(tester, find.text(label));
        expect(isEnabled(tester), isFalse);
        expect(find.text(helperText), findsOneWidget);
        await tester.tap(verifyButton);
        await tester.pumpAndSettle();
        expect(confirmSheet, findsNothing);
      });
    }

    testWidgets('Rows have the Figma colors', (tester) async {
      await openVerify(tester);
      Color? color() => tester
          .widget<Material>(
            find.descendant(
              of: find.byType(ChecklistRow).first,
              matching: find.byType(Material),
            ),
          )
          .color;
      expect(color(), AppColors.pureWhite);
      await tapOnce(tester, find.text(labels.first));
      expect(color(), HifiColors.checkedFill);
    });

    testWidgets('Disabled button is grey but readable', (tester) async {
      await openVerify(tester);
      Material surface() => tester.widget<Material>(
        find.descendant(of: verifyButton, matching: find.byType(Material)),
      );
      Color textColor() => tester
          .widget<Text>(
            find.descendant(
              of: verifyButton,
              matching: find.text('Verify Incident'),
            ),
          )
          .style!
          .color!;

      // Hi-fi colours: #EEEDEB with #A59D9B (low contrast, as specified).
      expect(surface().color, AppColors.softGrey);
      expect(textColor(), HifiColors.disabledText);

      await checkAll(tester);
      expect(surface().color, AppColors.burgundy);
      expect(textColor(), AppColors.pureWhite);
    });

    testWidgets('Screen readers hear checkboxes and the disabled button', (
      tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await openVerify(tester);
      await tapOnce(tester, find.text(labels.first));
      for (final label in labels) {
        expect(
          tester.getSemantics(find.widgetWithText(ChecklistRow, label)),
          isSemantics(
            label: label,
            hasCheckedState: true,
            isChecked: label == labels.first,
            hasTapAction: true,
          ),
        );
      }
      expect(
        tester.getSemantics(verifyButton),
        isSemantics(
          isButton: true,
          hasEnabledState: true,
          isEnabled: false,
          hasTapAction: false,
        ),
      );
      await checkAll(tester);
      await tapOnce(tester, find.text(labels.first));
      expect(
        tester.getSemantics(verifyButton),
        isSemantics(isEnabled: true, hasTapAction: true),
      );
      handle.dispose();
    });

    testWidgets('Resets when opened again', (tester) async {
      await openVerify(tester);
      await checkAll(tester);
      await back(tester);
      await doubleTap(tester, find.text('Verify Report'));
      expect(checkedLabels(tester), isEmpty);
      expect(isEnabled(tester), isFalse);
    });
  });

  group('Confirmation', () {
    testWidgets('Shows the demonstration text and opens once', (tester) async {
      await openVerify(tester);
      await openConfirm(tester);
      expect(textsIn(tester, confirmSheet), [
        'Verify this incident?',
        confirmMessage,
        'Confirm Verification',
        'Cancel',
      ]);
    });

    testWidgets('Makes no false claims, and its message is readable', (
      tester,
    ) async {
      await openVerify(tester);
      await openConfirm(tester);
      expectNoFalseClaims(tester, confirmSheet);
      expect(find.text(confirmMessage).hitTestable(), findsOneWidget);
      expect(
        contrast(
          tester.widget<Text>(find.text(confirmMessage)).style!.color!,
          AppColors.pureWhite,
        ),
        greaterThan(4.5),
      );
    });

    testWidgets('Cancel keeps the checks, even when tapped twice', (
      tester,
    ) async {
      await openVerify(tester);
      await openConfirm(tester);
      await doubleTap(tester, find.text('Cancel'));
      await expectChecksKept(tester);
    });

    dismissals.forEach((name, dismiss) {
      testWidgets('$name keeps the checks', (tester) async {
        await openVerify(tester);
        await openConfirm(tester);
        await dismiss(tester);
        await expectChecksKept(tester);
      });
    });
  });

  group('Success', () {
    testWidgets('Opens only after Confirm, with the visible demo note', (
      tester,
    ) async {
      await openVerify(tester);
      await openSuccess(tester);
      expect(textsIn(tester, successSheet), [
        'Verification demonstration complete',
        'The verification workflow has been demonstrated. The report status '
            'remains Submitted.',
        demoNote,
        'Example for Gabrielle Lim · Not sent',
        'Your report ITP-2026-0124 has been verified and is now an incident.',
        'Proceed to Incident Management',
      ]);

      expectNoFalseClaims(tester, successSheet);

      // The note must really be on screen and readable.
      final Rect note = tester.getRect(find.text(demoNote));
      expect(note.top, greaterThan(0));
      expect(note.bottom, lessThan(844));
      expect(find.text(demoNote).hitTestable(), findsOneWidget);
      expect(
        contrast(
          tester.widget<Text>(find.text(demoNote)).style!.color!,
          AppColors.cream,
        ),
        greaterThan(4.5),
      );
    });

    dismissals.forEach((name, dismiss) {
      testWidgets('$name returns to the checklist', (tester) async {
        await openVerify(tester);
        await openSuccess(tester);
        await dismiss(tester);
        await expectChecksKept(tester);
      });
    });

    for (final fromList in [false, true]) {
      testWidgets(
        'Proceed opens the placeholder once, and back reaches the dashboard, '
        'from the ${fromList ? 'list' : 'dashboard'}',
        (tester) async {
          await openVerify(tester, fromList: fromList);
          await openSuccess(tester);
          await doubleTap(tester, find.text('Proceed to Incident Management'));
          expect(placeholder, findsOneWidget);
          expect(find.text('Not implemented yet'), findsOneWidget);
          for (final Type page in [
            IncidentReportsView,
            ReportDetailView,
            VerifyReportView,
          ]) {
            expect(find.byType(page, skipOffstage: false), findsNothing);
          }

          await back(tester);
          expectOnlyDashboard();
          // The dashboard must still respond.
          await doubleTap(tester, inNav('Records'));
          expect(find.byType(IncidentRecordsView), findsOneWidget);
        },
      );
    }

    testWidgets('Changes nothing: 0124 stays New everywhere', (tester) async {
      await openVerify(tester);
      await openSuccess(tester);
      await doubleTap(tester, find.text('Proceed to Incident Management'));
      await back(tester);

      StatusPill pillIn(Finder parent) => tester.widget<StatusPill>(
        find.descendant(of: parent, matching: find.byType(StatusPill)),
      );
      expect(
        pillIn(find.byType(ReportListCard).first).status,
        ReportStatus.submitted,
      );
      expect(
        [
          for (final tile in tester.widgetList<StatTile>(find.byType(StatTile)))
            tile.statusCount.count,
        ],
        [2, 1, 2, 5, 1, 1],
      );
      expect(sampleReports.first.status, ReportStatus.submitted);

      await doubleTap(tester, inNav('Reports'));
      expect(
        pillIn(find.byType(ReportListCard).first).status,
        ReportStatus.submitted,
      );
      await doubleTap(tester, find.text('Review Report').first);
      expect(
        pillIn(find.byType(ReportSummaryCard)).status,
        ReportStatus.submitted,
      );
      await doubleTap(tester, find.text('Start Review'));
      await doubleTap(tester, find.text('Verify Report'));
      expect(checkedLabels(tester), isEmpty);
    });
  });

  group('Tabs', () {
    final Map<String, Finder> tabs = {
      'Related': find.byType(RelatedIncidentsView),
      // Access tab now navigates to Figma 5.12 Personnel Access, not 6.10.
      'Access': find.byType(PersonnelAccessView),
    };

    for (final fromList in [false, true]) {
      final String from = fromList ? 'list' : 'dashboard';

      tabs.forEach((label, page) {
        testWidgets('$label, opened from the $from, clears to the dashboard', (
          tester,
        ) async {
          await openVerify(tester, fromList: fromList);
          await doubleTap(tester, inNav(label));
          expect(page, findsOneWidget);
          await back(tester);
          expectOnlyDashboard();
        });
      });

      testWidgets('Home, opened from the $from, returns to the dashboard', (
        tester,
      ) async {
        await openVerify(tester, fromList: fromList);
        await doubleTap(tester, inNav('Home'));
        expectOnlyDashboard();
        await doubleTap(tester, inNav('Reports'));
        expect(find.byType(IncidentReportsView), findsOneWidget);
      });
    }

    testWidgets('Reports is selected and returns to the list', (tester) async {
      await openVerify(tester);
      await tapOnce(tester, find.text(labels.first));
      await doubleTap(tester, inNav('Reports'));
      expect(find.byType(IncidentReportsView), findsOneWidget);
      expect(screen, findsNothing);
    });
  });

  const Map<String, (Size, double)> screens = {
    '390x844': (Size(390, 844), 1),
    '412x915': (Size(412, 915), 1),
    '360x640': (Size(360, 640), 1),
    '320x568': (Size(320, 568), 1),
    'large text': (Size(390, 844), 1.5),
    'landscape': (Size(844, 390), 1),
  };

  screens.forEach((name, size) {
    testWidgets('No overflow through the whole flow: $name', (tester) async {
      await openVerify(tester, size: size.$1, textScale: size.$2);
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.text(helperText));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.text(helperText)).bottom,
        lessThanOrEqualTo(tester.getRect(find.byType(PersonnelBottomNav)).top),
      );

      await openConfirm(tester);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text(confirmMessage));
      await tester.pumpAndSettle();
      expect(find.text(confirmMessage).hitTestable(), findsOneWidget);
      await doubleTap(tester, find.text('Confirm Verification'));
      expect(tester.takeException(), isNull);

      // Every line of the sheet can be reached.
      for (final String? text in textsIn(tester, successSheet)) {
        await tester.ensureVisible(find.text(text!));
        await tester.pumpAndSettle();
        expect(find.text(text).hitTestable(), findsOneWidget);
      }

      await doubleTap(tester, find.text('Proceed to Incident Management'));
      expect(tester.takeException(), isNull);
      expect(placeholder, findsOneWidget);
    });
  });
}
