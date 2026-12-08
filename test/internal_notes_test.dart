import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_router.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/app/app_theme.dart';
import 'package:itraceph/shared/constants/app_colors.dart';
import 'package:itraceph/shared/widgets/personnel_bottom_nav.dart';
import 'package:itraceph/slot5_incident_management/views/incident_management_view.dart';
import 'package:itraceph/slot5_incident_management/views/incident_records_view.dart';
import 'package:itraceph/slot5_incident_management/views/incident_reports_view.dart';
import 'package:itraceph/slot5_incident_management/views/internal_notes_view.dart';
import 'package:itraceph/slot5_incident_management/views/personnel_dashboard_view.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/note_composer.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/action_button.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/bottom_action_bar.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/related_incidents_view.dart';
import 'package:itraceph/slot5_incident_management/views/personnel_access_view.dart';

import 'earlier_management_helpers.dart';

const String demoNote =
    'Demo only. Notes cannot be written or saved, and this page is not '
    'protected yet.';

final Finder screen = find.byType(InternalNotesView);
final Finder box = find.text('Write a management note');
final Finder addButton = find.widgetWithText(ActionButton, 'Add Note');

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

Future<void> back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

/// Opens the notes the way a user does: from INC-00122.
Future<void> openNotes(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  await openRoute(
    tester,
    const RouteSettings(name: AppRoutes.personnelDashboard),
    size: size,
    textScale: textScale,
  );
  await doubleTap(tester, inNav('Records'));
  await openEarlierManagement(tester);
  expect(find.byType(IncidentManagementView), findsOneWidget);
  await doubleTap(tester, find.text('Internal notes'));
  expect(screen, findsOneWidget);
}

void expectOnlyDashboard() {
  expect(find.byType(PersonnelDashboardView), findsOneWidget);
  for (final Type page in [
    InternalNotesView,
    IncidentManagementView,
    IncidentRecordsView,
    IncidentReportsView,
  ]) {
    expect(find.byType(page, skipOffstage: false), findsNothing);
  }
}

double contrast(Color a, Color b) {
  final List<double> l = [a.computeLuminance(), b.computeLuminance()]..sort();
  return (l.last + 0.05) / (l.first + 0.05);
}

void main() {
  group('Opening', () {
    testWidgets('Once from 5.6; both backs return there, then to Records', (
      tester,
    ) async {
      await openNotes(tester);
      await tester.tap(backArrow);
      await tester.pumpAndSettle();
      expect(find.byType(IncidentManagementView), findsOneWidget);
      expect(find.byType(InternalNotesView, skipOffstage: false), findsNothing);

      await doubleTap(tester, find.text('Internal notes'));
      expect(screen, findsOneWidget);
      await back(tester);
      expect(find.byType(IncidentManagementView), findsOneWidget);
      await back(tester);
      expect(find.byType(IncidentRecordsView), findsOneWidget);
      await back(tester);
      expectOnlyDashboard();
    });

    testWidgets('Missing or unknown incidents show a safe placeholder', (
      tester,
    ) async {
      for (final Object? argument in [
        null,
        42,
        'INC-00000',
        'INC-00131',
        'ITP-2026-0122',
      ]) {
        await openRoute(
          tester,
          RouteSettings(name: AppRoutes.internalNotes, arguments: argument),
        );
        expect(tester.takeException(), isNull);
        expect(screen, findsNothing);
        expect(find.widgetWithText(AppBar, 'Internal Notes'), findsOneWidget);
        expect(find.text('Not implemented yet'), findsOneWidget);
      }
    });
  });

  testWidgets('Matches the Figma text, plus the demo note in its place', (
    tester,
  ) async {
    await openNotes(tester);
    final Iterable<Text> texts = tester.widgetList<Text>(
      find.descendant(
        of: find.byType(SingleChildScrollView),
        matching: find.byType(Text),
      ),
    );
    expect(
      [for (final text in texts) text.data],
      [
        'Internal Notes',
        'Internal – Authorized Personnel Only',
        'Not visible to the reporting user.',
        'Write a management note',
        demoNote,
        'No internal notes yet',
      ],
    );
    // Add Note is in the bottom bar now, as in the revised Figma.
    expect(
      find.descendant(of: find.byType(BottomActionBar), matching: addButton),
      findsOneWidget,
    );
  });

  group('Read-only', () {
    testWidgets('The box takes no typing and opens no keyboard', (
      tester,
    ) async {
      await openNotes(tester);
      expect(find.byType(EditableText), findsNothing);
      await doubleTap(tester, box);
      expect(tester.testTextInput.isVisible, isFalse);
      expect(tester.testTextInput.hasAnyClients, isFalse);
      expect(box, findsOneWidget);
    });

    testWidgets('Add Note is grey, disabled, and does nothing', (tester) async {
      await openNotes(tester);
      expect(tester.widget<ActionButton>(addButton).onTap, isNull);
      final Color surface = tester
          .widget<Material>(
            find.descendant(of: addButton, matching: find.byType(Material)),
          )
          .color!;
      expect(surface, AppColors.softGrey);
      expect(
        contrast(
          tester.widget<Text>(find.text('Add Note')).style!.color!,
          surface,
        ),
        greaterThan(4.5),
      );

      await doubleTap(tester, addButton);
      expect(screen, findsOneWidget);
      expect(find.text('No internal notes yet'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.byType(BottomSheet), findsNothing);
    });

    testWidgets('Only the back arrow and Home are tappable in the content', (
      tester,
    ) async {
      await openNotes(tester);
      final Iterable<InkResponse> tappable = tester
          .widgetList<InkResponse>(
            find.descendant(
              of: find.byType(SingleChildScrollView),
              matching: find.bySubtype<InkResponse>(),
            ),
          )
          .where((ink) => ink.onTap != null);
      expect(tappable, hasLength(2));
    });

    testWidgets('Screen readers hear read-only and disabled', (tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await openNotes(tester);
      expect(
        tester.getSemantics(
          find.bySemanticsLabel('Write a management note, read-only'),
        ),
        isSemantics(hasTapAction: false),
      );
      expect(
        tester.getSemantics(addButton),
        isSemantics(
          label: 'Add Note',
          isButton: true,
          hasEnabledState: true,
          isEnabled: false,
          hasTapAction: false,
        ),
      );
      handle.dispose();
    });

    testWidgets('The demo note is visible, readable and below the composer', (
      tester,
    ) async {
      await openNotes(tester);
      expect(find.text(demoNote).hitTestable(), findsOneWidget);
      expect(
        contrast(
          tester.widget<Text>(find.text(demoNote)).style!.color!,
          AppColors.cream,
        ),
        greaterThan(4.5),
      );
      final Rect note = tester.getRect(find.text(demoNote));
      expect(
        note.top,
        greaterThan(tester.getRect(find.byType(NoteComposer)).bottom),
      );
      expect(
        note.bottom,
        lessThan(tester.getRect(find.text('No internal notes yet')).top),
      );
    });

    testWidgets('The composer text is readable', (tester) async {
      await openNotes(tester);
      for (final text in [
        'Internal – Authorized Personnel Only',
        'Not visible to the reporting user.',
      ]) {
        expect(
          contrast(
            tester.widget<Text>(find.text(text)).style!.color!,
            AppColors.cream,
          ),
          greaterThan(4.5),
        );
      }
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
        await openNotes(tester);
        await doubleTap(tester, inNav(label));
        expect(page, findsOneWidget);
        await back(tester);
        expectOnlyDashboard();
        await doubleTap(tester, inNav('Records'));
        expect(find.byType(IncidentRecordsView), findsOneWidget);
      });
    });

    testWidgets('Reports clears to the dashboard', (tester) async {
      await openNotes(tester);
      await doubleTap(tester, inNav('Reports'));
      expect(find.byType(IncidentReportsView), findsOneWidget);
      await back(tester);
      expectOnlyDashboard();
    });

    testWidgets('Home returns to the dashboard', (tester) async {
      await openNotes(tester);
      await doubleTap(tester, inNav('Home'));
      expectOnlyDashboard();
      await doubleTap(tester, inNav('Records'));
      expect(find.byType(IncidentRecordsView), findsOneWidget);
    });

    testWidgets('Records is selected and stays here', (tester) async {
      await openNotes(tester);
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

  testWidgets('Matches the Figma sizes', (tester) async {
    await openNotes(tester);
    expect(tester.getSize(find.byType(NoteComposer)).width, 358);
    // Figma's revised full-width button, in a bar fixed above the nav.
    expect(tester.getSize(addButton), const Size(358, 51));
    final Rect bar = tester.getRect(find.byType(BottomActionBar));
    expect(bar.bottom, tester.getRect(find.byType(PersonnelBottomNav)).top);
    expect(
      tester
          .getRect(
            find.descendant(
              of: screen,
              matching: find.byType(SingleChildScrollView),
            ),
          )
          .bottom,
      bar.top,
    );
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
    testWidgets('No overflow, and everything is reachable: $name', (
      tester,
    ) async {
      await openNotes(tester, size: size.$1, textScale: size.$2);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text(demoNote));
      await tester.pumpAndSettle();
      expect(find.text(demoNote).hitTestable(), findsOneWidget);

      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -5000),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.text('No internal notes yet')).bottom,
        lessThanOrEqualTo(tester.getRect(find.byType(PersonnelBottomNav)).top),
      );
      expect(tester.takeException(), isNull);
    });
  });
}
