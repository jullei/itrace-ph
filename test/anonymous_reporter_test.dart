import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/shared/models/report_status.dart';
import 'package:itraceph/shared/widgets/demo_note.dart';
import 'package:itraceph/shared/widgets/info_pill.dart';
import 'package:itraceph/shared/widgets/personnel_bottom_nav.dart';
import 'package:itraceph/shared/widgets/status_pill.dart';
import 'package:itraceph/slot6_access_control_connection_detection/models/report_access.dart';
import 'package:itraceph/slot6_access_control_connection_detection/models/reporter_view.dart';
import 'package:itraceph/slot6_access_control_connection_detection/services/report_access_source.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/case_details_view.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/evidence_access_view.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/report_access_view.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/widgets/access_note_card.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/widgets/evidence_viewer_card.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/widgets/tag_pill.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/widgets/view_evidence_button.dart';

import 'slot6_test_helpers.dart';

final Finder reportScreen = find.byType(ReportAccessView);
final Finder evidenceButton = find.byType(ViewEvidenceButton);

/// 6.6 → ITP-2026-0131.
Future<void> open68(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  await openLinkedCase(tester, size: size, textScale: textScale);
  await doubleTap(tester, caseRowOf('ITP-2026-0131'));
  expect(reportScreen, findsOneWidget);
}

/// Every piece of text on 6.8's page, without the top bar and nav.
List<String> pageTexts(WidgetTester tester) => [
  for (final element
      in find
          .descendant(
            of: find.byType(Scrollable).first,
            matching: find.byType(Text),
          )
          .evaluate())
    (element.widget as Text).data ?? '',
];

void main() {
  testWidgets('0131 opens 6.8 once; Reports is selected', (tester) async {
    await open68(tester);
    expect(find.byType(ReportAccessView, skipOffstage: false), findsOne);
    final RouteSettings settings = ModalRoute.of(
      tester.element(reportScreen),
    )!.settings;
    expect(settings.arguments, 'ITP-2026-0131');
    expect(
      tester
          .widget<PersonnelBottomNav>(find.byType(PersonnelBottomNav))
          .selectedTab,
      PersonnelTab.reports,
    );
  });

  testWidgets('Header shows Confidential and Verified, not the officer pill', (
    tester,
  ) async {
    await open68(tester);
    expect(find.text('Fake loan app: upfront fee'), findsOneWidget);
    expect(find.text('ITP-2026-0131 · Nov 12'), findsOneWidget);
    expect(find.widgetWithText(InfoPill, 'Confidential'), findsOneWidget);
    final StatusPill status = tester.widget(find.byType(StatusPill));
    expect(status.status, ReportStatus.verified);
    expect(find.byType(TagPill), findsNothing);
  });

  testWidgets('The notice and the hidden and protected rows', (tester) async {
    await open68(tester);
    expect(find.text('Restricted cross-city view'), findsOneWidget);
    expect(
      find.text(
        'The Reporting User\u2019s registered personal information '
        'is hidden.',
      ),
      findsOneWidget,
    );
    expect(find.text('REPORTER · OFFICER VIEW'), findsOneWidget);
    for (final label in ['Name', 'Reporter ID', 'Phone', 'Email']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    expect(find.text('Hidden'), findsNWidgets(2));
    expect(find.text('Protected'), findsNWidgets(2));
  });

  testWidgets('Screen readers hear hidden or protected, never the dots', (
    tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await open68(tester);
    for (final label in [
      'Name: hidden',
      'Reporter ID: hidden',
      'Phone: protected',
      'Email: protected',
    ]) {
      expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
    }
    expect(find.bySemanticsLabel(RegExp('•')), findsNothing);
    handle.dispose();
  });

  testWidgets('No reporter identity anywhere: model or screen', (tester) async {
    final ReportAccess report = reportAccessSource.find('ITP-2026-0131')!;
    // The anonymous model has no fields that could hold an identity.
    expect(report.reporter, isA<HiddenReporter>());
    expect(report.isAnonymous, isTrue);

    await open68(tester);
    // Every text on the page is one of these. Nothing else, such as a
    // name, number or email, can appear.
    const Set<String> allowed = {
      'Report Details',
      'Fake loan app: upfront fee',
      'ITP-2026-0131 · Nov 12',
      'Confidential',
      'Verified',
      'Restricted cross-city view',
      'The Reporting User\u2019s registered personal information '
          'is hidden.',
      'REPORTER · OFFICER VIEW',
      'Name',
      'Reporter ID',
      'Phone',
      'Email',
      'Hidden',
      'Protected',
      '•••• ••• ••••',
      '•••••@••••.•••',
      'INCIDENT DETAILS · VISIBLE',
      'Account',
      '@fastloan.ph',
      'Date',
      'Nov 12, 2026',
      'Offered an instant loan, then asked for a ₱1,500 processing fee '
          'before release.',
      'View evidence · 3 files',
      ReportAccessView.demoNote,
    };
    final List<String> texts = pageTexts(tester);
    expect(texts.toSet().difference(allowed), isEmpty);
  });

  testWidgets('Incident details are visible', (tester) async {
    await open68(tester);
    for (final text in [
      'INCIDENT DETAILS · VISIBLE',
      '@fastloan.ph',
      'Nov 12, 2026',
      'Offered an instant loan, then asked for a ₱1,500 processing fee '
          'before release.',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
  });

  testWidgets('View evidence opens 6.10 once', (tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await open68(tester);
    expect(find.text('View evidence · 3 files'), findsOneWidget);
    // Figma's "· 3 files, encrypted" is not claimed.
    expect(
      find.descendant(
        of: evidenceButton,
        matching: find.textContaining('encrypted'),
      ),
      findsNothing,
    );
    expect(
      tester.getSemantics(evidenceButton),
      isSemantics(
        label: 'View evidence · 3 files',
        isButton: true,
        hasTapAction: true,
      ),
    );
    expect(tester.getSize(evidenceButton).height, greaterThanOrEqualTo(44));
    // The lock icon stays.
    expect(
      find.descendant(
        of: evidenceButton,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Image &&
              (widget.image as AssetImage).assetName == 'assets/icons/lock.png',
        ),
      ),
      findsOneWidget,
    );

    await doubleTap(tester, evidenceButton);
    // Since S5, the real Figma 6.10 screen.
    expect(find.byType(EvidenceAccessView), findsOneWidget);
    expect(
      find.byType(EvidenceAccessView, skipOffstage: false),
      findsOneWidget,
    );
    final RouteSettings settings = ModalRoute.of(
      tester.element(find.byType(EvidenceAccessView)),
    )!.settings;
    expect(settings.name, AppRoutes.evidenceAccess);
    expect(settings.arguments, 'ITP-2026-0131');

    await back(tester);
    expect(reportScreen, findsOneWidget);
    handle.dispose();
  });

  testWidgets('No comparison panel, evidence viewer or access box', (
    tester,
  ) async {
    await open68(tester);
    for (final text in [
      "REPORTER'S OWN VIEW (FOR COMPARISON)",
      'You submitted this anonymously.',
      'Officers see what happened, not who you are.',
    ]) {
      expect(find.text(text), findsNothing, reason: text);
    }
    expect(find.byType(EvidenceViewerCard), findsNothing);
    expect(find.byType(AccessNoteCard), findsNothing);
    expect(
      find.widgetWithText(DemoNote, ReportAccessView.demoNote),
      findsOneWidget,
    );
  });

  testWidgets('Back returns to 6.6, where 0131 stays anonymous', (
    tester,
  ) async {
    await open68(tester);
    await back(tester);
    expect(find.byType(CaseDetailsView), findsOneWidget);
    expect(
      find.descendant(
        of: caseRowOf('ITP-2026-0131'),
        matching: find.text('Anonymous reporter'),
      ),
      findsOneWidget,
    );
  });

  const Map<String, (Size, double)> layouts = {
    '320x568 at 2x': (Size(320, 568), 2),
    '320x568 at 3x': (Size(320, 568), 3),
    '390x844 at 3x': (Size(390, 844), 3),
    'landscape': (Size(844, 390), 1),
  };

  layouts.forEach((name, layout) {
    testWidgets('No overflow or broken words: $name', (tester) async {
      await loadInter(tester);
      await open68(tester, size: layout.$1, textScale: layout.$2);
      expect(tester.takeException(), isNull);
      expectNoBrokenWords(tester, reportScreen);
      expectNothingClipped(tester, reportScreen);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -4000));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expectNoBrokenWords(tester, reportScreen);
      expectNothingClipped(tester, reportScreen);
    });
  });
}
