import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_router.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/app/app_theme.dart';
import 'package:itraceph/shared/constants/app_colors.dart';
import 'package:itraceph/shared/widgets/personnel_bottom_nav.dart';
import 'package:itraceph/shared/widgets/personnel_top_bar.dart';
import 'package:itraceph/slot5_incident_management/models/sample_incident_details.dart';
import 'package:itraceph/slot5_incident_management/models/sample_incident_records.dart';
import 'package:itraceph/slot5_incident_management/views/incident_management_view.dart';
import 'package:itraceph/slot5_incident_management/views/incident_records_view.dart';
import 'package:itraceph/slot5_incident_management/views/incident_reports_view.dart';
import 'package:itraceph/slot5_incident_management/views/personnel_dashboard_view.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/action_button.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/assignment_card.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/categorization_card.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/checklist_row.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/incident_summary_card.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/labelled_box.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/report_list_card.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/small_button.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/related_incidents_view.dart';
import 'package:itraceph/slot5_incident_management/views/personnel_access_view.dart';

const String demoNote = 'Demo only. Changes cannot be made or saved.';

const Map<String, String> fields = {
  'Incident status': 'Verified',
  'Category': 'Identity theft',
  'Subcategory': 'Loan app fraud',
  'Tags': 'id-misuse, loan-app',
};

final Finder screen = find.byType(IncidentManagementView);
final Finder saveButton = find.widgetWithText(
  SmallButton,
  'Save categorization',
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

Finder openRecordOf(String number) => find.descendant(
  of: find.byWidgetPredicate(
    (widget) => widget is ReportListCard && widget.incidentNumber == number,
  ),
  matching: find.text('Open record'),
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

Future<void> openDashboard(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) => openRoute(
  tester,
  const RouteSettings(name: AppRoutes.personnelDashboard),
  size: size,
  textScale: textScale,
);

/// Opens INC-00122 the way a user does: from the records.
Future<void> openIncident(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  await openDashboard(tester, size: size, textScale: textScale);
  await doubleTap(tester, inNav('Records'));
  await doubleTap(tester, openRecordOf('INC-00122'));
  expect(screen, findsOneWidget);
}

void expectOnlyDashboard() {
  expect(find.byType(PersonnelDashboardView), findsOneWidget);
  for (final Type page in [
    IncidentManagementView,
    IncidentRecordsView,
    IncidentReportsView,
  ]) {
    expect(find.byType(page, skipOffstage: false), findsNothing);
  }
}

List<String?> textsIn(WidgetTester tester, Type parent) => [
  for (final text in tester.widgetList<Text>(
    find.descendant(of: find.byType(parent), matching: find.byType(Text)),
  ))
    text.data,
];

double contrast(Color a, Color b) {
  final List<double> l = [a.computeLuminance(), b.computeLuminance()]..sort();
  return (l.last + 0.05) / (l.first + 0.05);
}

void main() {
  group('Opening', () {
    testWidgets('From its record once, and both back actions keep the search', (
      tester,
    ) async {
      await openDashboard(tester);
      await doubleTap(tester, inNav('Records'));
      await tester.enterText(find.byType(TextField), 'someone');
      await tester.pumpAndSettle();

      for (final bool useArrow in [true, false]) {
        await doubleTap(tester, openRecordOf('INC-00122'));
        expect(screen, findsOneWidget);
        if (useArrow) {
          await tester.tap(backArrow);
          await tester.pumpAndSettle();
        } else {
          await back(tester);
        }
        expect(find.byType(IncidentRecordsView), findsOneWidget);
        expect(screen, findsNothing);
        expect(find.text('someone'), findsOneWidget);
      }
    });

    testWidgets('Other records keep the placeholder', (tester) async {
      await openDashboard(tester);
      await doubleTap(tester, inNav('Records'));
      for (final record in sampleIncidentRecords) {
        if (record.incidentNumber == 'INC-00122') continue;

        await doubleTap(tester, openRecordOf(record.incidentNumber));
        expect(screen, findsNothing);
        expect(find.text('Not implemented yet'), findsOneWidget);
        await back(tester);
      }
    });

    testWidgets('Missing or unknown records show a safe placeholder', (
      tester,
    ) async {
      for (final Object? argument in [
        null,
        42,
        'INC-00000',
        'INC-00131',
        'ITP-2026-0122',
        'ITP-2026-0124',
      ]) {
        await openRoute(
          tester,
          RouteSettings(
            name: AppRoutes.incidentManagement,
            arguments: argument,
          ),
        );
        expect(tester.takeException(), isNull);
        expect(screen, findsNothing);
        expect(
          find.widgetWithText(AppBar, 'Incident Management'),
          findsOneWidget,
        );
      }
    });

    testWidgets('Proceed from 5.5 never opens this incident', (tester) async {
      await openDashboard(tester);
      await doubleTap(tester, find.text('Review Report').first);
      await doubleTap(tester, find.text('Start Review'));
      await doubleTap(tester, find.text('Verify Report'));
      for (int i = 0; i < 5; i++) {
        // The report title is longer now, so a row may start below the fold.
        await tester.ensureVisible(find.byType(ChecklistRow).at(i));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(ChecklistRow).at(i));
        await tester.pumpAndSettle();
      }
      await doubleTap(
        tester,
        find.widgetWithText(ActionButton, 'Verify Incident'),
      );
      await doubleTap(tester, find.text('Confirm Verification'));
      await doubleTap(tester, find.text('Proceed to Incident Management'));

      expect(screen, findsNothing);
      expect(find.text('Not implemented yet'), findsOneWidget);
      await back(tester);
      expectOnlyDashboard();
    });

    test('Sample details exist only for INC-00122, which is a record', () {
      expect(sampleIncidentDetails.keys, ['INC-00122']);
      final record = sampleIncidentRecords.singleWhere(
        (record) => record.incidentNumber == 'INC-00122',
      );
      expect(record.report.reference, 'ITP-2026-0122');
    });
  });

  testWidgets('Matches the Figma text', (tester) async {
    await openIncident(tester);
    expect(textsIn(tester, PersonnelTopBar), ['Incident Management']);
    expect(textsIn(tester, IncidentSummaryCard), [
      'Someone opened a loan app account using my name…',
      'Verified',
      'INC-00122 · ITP-2026-0122',
      'Reported Nov 19, 2026 · Ana Reyes',
    ]);
    expect({
      for (final box in tester.widgetList<LabelledBox>(
        find.byType(LabelledBox),
      ))
        box.label: box.value,
    }, fields);
    expect(textsIn(tester, AssignmentCard), [
      'Insp. M. Villanueva',
      'PNP Anti-Cybercrime Group',
      'Assigned Nov 19, 2026 · Status: Active',
      'Reassign Incident',
    ]);
    // The main action first.
    expect(
      [
        for (final button in tester.widgetList<ActionButton>(
          find.byType(ActionButton),
        ))
          (button.label, button.kind),
      ],
      [
        ('Resolve Incident', ActionKind.primary),
        ('Internal notes', ActionKind.secondary),
        ('Monitor progress', ActionKind.secondary),
        ('Incident history', ActionKind.quiet),
      ],
    );
    for (final text in [
      'Categorization',
      'Assignment',
      'Internal',
      'Save categorization',
    ]) {
      expect(find.text(text), findsOneWidget);
    }
    expect(find.textContaining('Close Incident'), findsNothing);
  });

  group('Read-only', () {
    testWidgets('Fields open and change nothing', (tester) async {
      await openIncident(tester);
      for (final box in fields.keys) {
        await doubleTap(tester, find.widgetWithText(LabelledBox, box));
        expect(screen, findsOneWidget);
      }
      expect(find.byType(EditableText), findsNothing);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byType(Dialog), findsNothing);
      expect({
        for (final box in tester.widgetList<LabelledBox>(
          find.byType(LabelledBox),
        ))
          box.label: box.value,
      }, fields);
    });

    testWidgets('Only the arrow, Home and the five actions are tappable', (
      tester,
    ) async {
      await openIncident(tester);
      final Iterable<InkResponse> tappable = tester
          .widgetList<InkResponse>(
            find.descendant(
              of: find.byType(SingleChildScrollView),
              matching: find.bySubtype<InkResponse>(),
            ),
          )
          .where((ink) => ink.onTap != null);
      expect(tappable, hasLength(7));
    });

    testWidgets('Save is grey, disabled, and does nothing', (tester) async {
      await openIncident(tester);
      expect(tester.widget<SmallButton>(saveButton).onTap, isNull);
      final Color surface = tester
          .widget<Material>(
            find.descendant(of: saveButton, matching: find.byType(Material)),
          )
          .color!;
      final Color text = tester
          .widget<Text>(find.text('Save categorization'))
          .style!
          .color!;
      expect(surface, AppColors.softGrey);
      expect(contrast(text, surface), greaterThan(4.5));

      await doubleTap(tester, saveButton);
      expect(screen, findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('The demo note is visible and readable', (tester) async {
      await openIncident(tester);
      await tester.ensureVisible(find.text(demoNote));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(CategorizationCard),
          matching: find.text(demoNote),
        ),
        findsOneWidget,
      );
      expect(find.text(demoNote).hitTestable(), findsOneWidget);
      expect(
        contrast(
          tester.widget<Text>(find.text(demoNote)).style!.color!,
          AppColors.cream,
        ),
        greaterThan(4.5),
      );
    });

    testWidgets('Screen readers hear read-only fields and disabled Save', (
      tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await openIncident(tester);
      for (final MapEntry(key: label, value: value) in fields.entries) {
        expect(
          tester.getSemantics(find.widgetWithText(LabelledBox, label)),
          isSemantics(
            label: '$label, read-only',
            value: value,
            hasTapAction: false,
          ),
        );
      }
      expect(
        tester.getSemantics(saveButton),
        isSemantics(
          label: 'Save categorization',
          isButton: true,
          hasEnabledState: true,
          isEnabled: false,
          hasTapAction: false,
        ),
      );
      handle.dispose();
    });
  });

  const Map<String, String> actions = {
    'Reassign Incident': 'Assign Incident',
    'Resolve Incident': 'Resolve Incident',
  };

  actions.forEach((label, title) {
    testWidgets('$label opens its placeholder once, and back returns', (
      tester,
    ) async {
      await openIncident(tester);
      await doubleTap(tester, find.text(label));
      expect(find.widgetWithText(AppBar, title), findsOneWidget);
      expect(find.text('Not implemented yet'), findsOneWidget);
      await back(tester);
      expect(screen, findsOneWidget);
    });
  });

  group('Tabs', () {
    final Map<String, Finder> tabs = {
      'Related': find.byType(RelatedIncidentsView),
      // The Access tab opens Figma 5.12 Personnel Access, not 6.10.
      'Access': find.byType(PersonnelAccessView),
    };

    tabs.forEach((label, page) {
      testWidgets('$label clears to the dashboard', (tester) async {
        await openIncident(tester);
        await doubleTap(tester, inNav(label));
        expect(page, findsOneWidget);
        await back(tester);
        expectOnlyDashboard();
        await doubleTap(tester, inNav('Records'));
        expect(find.byType(IncidentRecordsView), findsOneWidget);
      });
    });

    testWidgets('Reports clears to the dashboard', (tester) async {
      await openIncident(tester);
      await doubleTap(tester, inNav('Reports'));
      expect(find.byType(IncidentReportsView), findsOneWidget);
      await back(tester);
      expectOnlyDashboard();
    });

    testWidgets('Home returns to the dashboard', (tester) async {
      await openIncident(tester);
      await doubleTap(tester, inNav('Home'));
      expectOnlyDashboard();
      await doubleTap(tester, inNav('Records'));
      expect(find.byType(IncidentRecordsView), findsOneWidget);
    });

    testWidgets('Records is selected and stays here', (tester) async {
      await openIncident(tester);
      expect(
        tester
            .widget<PersonnelBottomNav>(find.byType(PersonnelBottomNav))
            .selectedTab,
        PersonnelTab.records,
      );
      await doubleTap(tester, inNav('Records'));
      expect(screen, findsOneWidget);
    });
  });

  testWidgets('Fields keep their height; Resolve is full width', (
    tester,
  ) async {
    await openIncident(tester);
    expect(tester.getSize(find.byType(LabelledBox).first).height, 61);
    // Small buttons look 40 tall and can be tapped 44 tall.
    for (final Finder button in [
      saveButton,
      find.widgetWithText(SmallButton, 'Reassign Incident'),
    ]) {
      expect(tester.getSize(button).height, 44);
      expect(
        tester
            .getSize(
              find.descendant(of: button, matching: find.byType(Material)),
            )
            .height,
        40,
      );
    }
    final Size resolve = tester.getSize(
      find.widgetWithText(ActionButton, 'Resolve Incident'),
    );
    expect(resolve.width, 358);
    expect(resolve.height, greaterThanOrEqualTo(48));
    for (int i = 0; i < 4; i++) {
      expect(
        tester.getSize(find.byType(ActionButton).at(i)).height,
        greaterThanOrEqualTo(48),
      );
    }
  });

  testWidgets('Reassign opens once from the edge of its tap area', (
    tester,
  ) async {
    await openIncident(tester);
    final Finder reassign = find.widgetWithText(
      SmallButton,
      'Reassign Incident',
    );
    await tester.ensureVisible(reassign);
    await tester.pumpAndSettle();
    final Rect area = tester.getRect(reassign);
    await tester.tapAt(Offset(area.center.dx, area.top + 1));
    await tester.tapAt(Offset(area.center.dx, area.top + 1));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Assign Incident'), findsOneWidget);
  });

  testWidgets('Actions come right after the status, before the details', (
    tester,
  ) async {
    await openIncident(tester);
    final double status = tester.getRect(find.byType(LabelledBox).first).bottom;
    final double resolve = tester
        .getRect(find.widgetWithText(ActionButton, 'Resolve Incident'))
        .top;
    final double history = tester
        .getRect(find.widgetWithText(ActionButton, 'Incident history'))
        .bottom;
    expect(resolve, closeTo(status + 16, 0.01));
    expect(history, lessThan(tester.getRect(find.text('Categorization')).top));
    // Reassign stays in the Assignment card.
    expect(
      find.descendant(
        of: find.byType(AssignmentCard),
        matching: find.text('Reassign Incident'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('Resolve is visible without scrolling', (tester) async {
    await openIncident(tester);
    expect(
      find.widgetWithText(ActionButton, 'Resolve Incident').hitTestable(),
      findsOneWidget,
    );
    expect(
      tester
          .getRect(find.widgetWithText(ActionButton, 'Resolve Incident'))
          .bottom,
      lessThan(tester.getRect(find.byType(PersonnelBottomNav)).top),
    );
  });

  testWidgets('Read-only fields are grey, with no down arrows', (tester) async {
    await openIncident(tester);
    expect(
      find.descendant(
        of: find.byType(LabelledBox),
        matching: find.byType(Image),
      ),
      findsNothing,
    );
    for (final element
        in find
            .descendant(
              of: find.byType(LabelledBox),
              matching: find.byType(Container),
            )
            .evaluate()) {
      final BoxDecoration? box =
          (element.widget as Container).decoration as BoxDecoration?;
      if (box == null) continue;
      expect(box.color, AppColors.softGrey);
      expect(box.border, isNull);
    }
  });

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

  screens.forEach((name, size) {
    testWidgets('No overflow, and the last button clears the nav: $name', (
      tester,
    ) async {
      await openIncident(tester, size: size.$1, textScale: size.$2);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text(demoNote));
      await tester.pumpAndSettle();
      expect(find.text(demoNote).hitTestable(), findsOneWidget);

      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -5000),
      );
      await tester.pumpAndSettle();
      // Reassign Incident is the last action on the page.
      expect(
        tester.getRect(find.text('Reassign Incident')).bottom,
        lessThanOrEqualTo(tester.getRect(find.byType(PersonnelBottomNav)).top),
      );
      expect(tester.takeException(), isNull);
    });
  });
}
