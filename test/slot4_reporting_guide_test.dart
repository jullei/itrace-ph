import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/shared/models/report_form_request.dart';
import 'package:itraceph/shared/widgets/reporting_bottom_nav.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/models/guide_content.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/services/link_opener.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/views/reporting_guide_view.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/views/reporting_user_dashboard_view.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/views/widgets/guide_parts.dart';

import 'slot1_test_helpers.dart';
import 'slot4_fakes.dart';

/// Links "opened" during a test, and whether opening works.
final List<Uri> openedLinks = [];
bool linksOpen = true;

/// The dashboard with the guide on top, as from the Guide tab.
Future<void> openGuide(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) => openRoutes(
  tester,
  [AppRoutes.reportingUserDashboard, AppRoutes.reportingGuide],
  size: size,
  textScale: textScale,
);

Future<void> tapText(WidgetTester tester, String text) async {
  final Finder target = find.text(text).last;
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

/// Start the guide, choose [type] and continue to Step 1.
Future<void> startWith(WidgetTester tester, String typeLabel) async {
  await tapText(tester, 'Start the guide');
  await tapText(tester, typeLabel);
  await tapText(tester, 'Continue');
}

bool isEnabled(WidgetTester tester, String label) =>
    tester.widget<ButtonStyleButton>(
      find.ancestor(
        of: find.text(label),
        matching: find.bySubtype<ButtonStyleButton>(),
      ),
    ).enabled;

void main() {
  setUp(() {
    useFreshAccounts();
    useSlot4Fakes();
    openedLinks.clear();
    linksOpen = true;
    linkOpener = (link) async {
      openedLinks.add(link);
      return linksOpen;
    };
  });

  testWidgets('Figma 4.5 start screen', (tester) async {
    await openGuide(tester);
    for (final text in [
      'Reporting Guide',
      'Not sure where to start? Follow 4 steps to know what to prepare and '
          'where to report your incident.',
      'The 4 steps',
      'Step 1',
      'Secure Your Evidence',
      'Step 2',
      'Contact Your Bank or E-Wallet',
      'Step 3',
      'Choose Where to Report',
      'Step 4',
      'File Your Report on iTracePH',
      'Appropriate authorities',
      'PNP Anti-Cybercrime\nGroup',
      'NBI Cybercrime\nDivision',
      'CICC Hotline 1326',
      'Bangko Sentral\nng Pilipinas',
      'This guide is for information only. Following it does not file a '
          'report with iTracePH or any agency.',
      'Start the guide',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    final ReportingBottomNav nav = tester.widget(
      find.byType(ReportingBottomNav),
    );
    expect(nav.selectedTab, ReportingTab.guide);
  });

  testWidgets('Wide windows: steps beside authorities, button centered', (
    tester,
  ) async {
    await openGuide(tester, size: const Size(1280, 800));

    final Rect steps = tester.getRect(find.text('The 4 steps'));
    final Rect authorities = tester.getRect(
      find.text('Appropriate authorities'),
    );
    expect(authorities.top, steps.top);
    expect(authorities.left, greaterThan(steps.right));
    // One authority per row, each name on one line.
    expect(find.text('PNP Anti-Cybercrime Group'), findsOneWidget);
    expect(find.text('Bangko Sentral ng Pilipinas'), findsOneWidget);

    final Rect note = tester.getRect(find.byType(GuideNote));
    final Rect button = tester.getRect(
      find.widgetWithText(FilledButton, 'Start the guide'),
    );
    expect((button.center.dx - note.center.dx).abs(), lessThan(1));
    expect(button.top, greaterThan(note.bottom));
  });

  testWidgets('Figma 4.6, 4.7 Continue waits for one incident type', (
    tester,
  ) async {
    await openGuide(tester);
    await tapText(tester, 'Start the guide');
    expect(find.text('What happened?'), findsOneWidget);
    for (final GuideCategory category in GuideContent.categories) {
      expect(find.text(category.label), findsOneWidget, reason: category.name);
    }
    expect(find.text('Choose one type to continue'), findsOneWidget);
    expect(isEnabled(tester, 'Continue'), isFalse);
    // The guide's own steps: no bottom navigation here.
    expect(find.byType(ReportingBottomNav), findsNothing);

    await tapText(tester, 'E-wallet /\npayment scam');
    expect(find.text('Choose one type to continue'), findsNothing);
    expect(isEnabled(tester, 'Continue'), isTrue);
    expect(
      tester.getSemantics(find.bySemanticsLabel('E-wallet / payment scam')),
      isSemantics(isSelected: true, isButton: true, hasTapAction: true),
    );
  });

  testWidgets('Figma 4.8 Step 1: the checklist of the chosen type', (
    tester,
  ) async {
    await openGuide(tester);
    await startWith(tester, 'E-wallet /\npayment scam');
    for (final text in [
      'Step 1 of 4',
      'E-wallet / payment scam',
      'Change',
      'Secure your evidence',
      'Keep proof of what happened before anything gets deleted.',
      'Screenshot the transfer receipt',
      'Shows amount, date, time and reference no.',
      'Screenshot the chat with the scammer',
      "Save the recipient's wallet number and name",
      'Keep the SMS or in-app transfer notice',
      'Checkboxes are just for you. Nothing here is saved or sent.',
      "Stop replying to the scammer and don't send any more money.",
      'Back',
      'Next step',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    final Finder receipt = find.bySemanticsLabel(
      RegExp('^Screenshot the transfer receipt'),
    );
    expect(tester.getSemantics(receipt), isSemantics(isChecked: false));
    await tester.tap(receipt);
    await tester.pumpAndSettle();
    expect(tester.getSemantics(receipt), isSemantics(isChecked: true));
  });

  testWidgets('Figma 4.9 Step 2: details to have ready', (tester) async {
    await openGuide(tester);
    await startWith(tester, 'E-wallet /\npayment scam');
    await tapText(tester, 'Next step');
    for (final text in [
      'Step 2 of 4',
      'Contact your bank or e-wallet',
      'Have these ready',
      ...GuideContent.detailsToHaveReady,
      'Use official channels only',
      "I've contacted my bank or e-wallet (optional)",
    ]) {
      expect(find.textContaining(text), findsWidgets, reason: text);
    }
  });

  testWidgets('Figma 4.10 Step 3: recommended offices first, links outside', (
    tester,
  ) async {
    await openGuide(tester);
    await startWith(tester, 'E-wallet /\npayment scam');
    await tapText(tester, 'Next step');
    await tapText(tester, 'Next step');
    expect(find.text('Step 3 of 4'), findsOneWidget);
    expect(find.text('Choose where to report'), findsOneWidget);
    expect(find.text('Recommended'), findsNWidgets(2));
    for (final GuideAuthority authority in GuideContent.authorities) {
      expect(find.text(authority.contactLine), findsOneWidget);
    }
    // PNP-ACG and BSP above NBI and CICC.
    double top(String name) => tester.getTopLeft(find.text(name)).dy;
    expect(top('PNP Anti-Cybercrime Group'), lessThan(top('Bangko Sentral ng Pilipinas')));
    expect(top('Bangko Sentral ng Pilipinas'), lessThan(top('NBI Cybercrime Division')));
    expect(top('NBI Cybercrime Division'), lessThan(top('CICC Hotline 1326')));

    await tapText(tester, 'Bangko Sentral ng Pilipinas');
    expect(openedLinks, [Uri.parse('mailto:consumeraffairs@bsp.gov.ph')]);
    await tapText(tester, 'NBI Cybercrime Division');
    expect(openedLinks.last, Uri.parse('https://nbi.gov.ph/report-to-nbi'));
  });

  testWidgets('A link that cannot open shows the contact details instead', (
    tester,
  ) async {
    linksOpen = false;
    await openGuide(tester);
    await startWith(tester, 'Loan scam');
    await tapText(tester, 'Next step');
    await tapText(tester, 'Next step');
    await tapText(tester, 'CICC Hotline 1326');
    expect(
      find.text(
        "Couldn't open the link. CICC Hotline 1326: Call 1326 · "
        'report@cicc.gov.ph',
      ),
      findsOneWidget,
    );
  });

  testWidgets('Figma 4.12 changing the type refreshes the offices', (
    tester,
  ) async {
    await openGuide(tester);
    await startWith(tester, 'E-wallet /\npayment scam');
    await tapText(tester, 'Screenshot the transfer receipt');
    await tapText(tester, 'Change');
    // Back on the type screen, the earlier choice is still selected.
    expect(find.text('What happened?'), findsOneWidget);
    expect(isEnabled(tester, 'Continue'), isTrue);

    await tapText(tester, 'Identity theft');
    await tapText(tester, 'Continue');
    expect(find.text('Identity theft'), findsOneWidget);
    expect(
      find.text("Screenshot accounts or transactions you didn't make"),
      findsOneWidget,
    );
    await tapText(tester, 'Next step');
    await tapText(tester, 'Next step');
    double top(String name) => tester.getTopLeft(find.text(name)).dy;
    expect(top('NBI Cybercrime Division'), lessThan(top('PNP Anti-Cybercrime Group')));
    expect(top('PNP Anti-Cybercrime Group'), lessThan(top('Bangko Sentral ng Pilipinas')));
    expect(find.text('Recommended'), findsNWidgets(2));
  });

  testWidgets('Figma 4.11 Step 4: summary and Start a Report', (tester) async {
    await openGuide(tester);
    await startWith(tester, 'E-wallet /\npayment scam');
    await tapText(tester, 'Screenshot the transfer receipt');
    await tapText(tester, 'Screenshot the chat with the scammer');
    for (int i = 0; i < 3; i++) {
      await tapText(tester, 'Next step');
    }
    for (final text in [
      'Step 4 of 4',
      'File your report on iTracePH',
      'Only the iTracePH report form creates a report. This guide does not '
          'file a report with any agency.',
      'Your guide summary',
      'Incident type',
      'E-wallet / payment scam',
      'Evidence checked',
      '2 of 4 items',
      'Recommended',
      'PNP-ACG, BSP',
      'Nothing from this guide is saved.',
      'The report form opens with E-wallet / payment scam already selected. '
          'You can still change it.',
      'Start a Report',
      'Back to Dashboard',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }

    await tapText(tester, 'Start a Report');
    Route<dynamic>? top;
    tester.state<NavigatorState>(find.byType(Navigator).first).popUntil((
      route,
    ) {
      top = route;
      return true;
    });
    final RouteSettings form = top!.settings;
    expect(form.name, AppRoutes.reportForm);
    expect(
      form.arguments,
      const ReportFormRequest(category: 'E-wallet / payment scam'),
    );

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tapText(tester, 'Back to Dashboard');
    expect(find.byType(ReportingUserDashboardView), findsOneWidget);
    expect(find.byType(ReportingGuideView), findsNothing);
  });

  testWidgets('Back goes one screen back, and leaves from the start', (
    tester,
  ) async {
    await openGuide(tester);
    await startWith(tester, 'Romance scam');
    await tapText(tester, 'Next step');
    expect(find.text('Step 2 of 4'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Step 1 of 4'), findsOneWidget);

    await tapText(tester, 'Back');
    expect(find.text('What happened?'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Start the guide'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(ReportingGuideView), findsNothing);
    expect(find.byType(ReportingUserDashboardView), findsOneWidget);
  });

  test('Recommended authorities follow the Final Paper (2.3.4.2)', () {
    final Map<String, String> expected = {
      'Online shopping scam': 'PNP-ACG, CICC',
      'Phishing / smishing': 'PNP-ACG, CICC',
      'Job / employment scam': 'PNP-ACG, CICC',
      'Loan scam': 'PNP-ACG, CICC',
      'Prize / lottery scam': 'PNP-ACG, CICC',
      'Other (Specify)': 'PNP-ACG, CICC',
      'E-wallet / payment scam': 'PNP-ACG, BSP',
      'Investment scam': 'NBI, PNP-ACG',
      'Identity theft': 'NBI, PNP-ACG',
      'Romance scam': 'PNP-ACG, NBI',
      'Impersonation scam': 'PNP-ACG, NBI',
    };
    expect(
      {
        for (final GuideCategory category in GuideContent.categories)
          category.name: category.recommended
              .map((authority) => authority.shortName)
              .join(', '),
      },
      expected,
    );
    for (final GuideCategory category in GuideContent.categories) {
      expect(GuideContent.authoritiesFor(category), hasLength(4));
      expect(category.evidence, isNotEmpty);
    }
  });

  group('Layout', () {
    const Map<String, (Size, double)> screens = {
      '320x568': (Size(320, 568), 1),
      '390x844 at 2x text': (Size(390, 844), 2),
      'landscape': (Size(844, 390), 1),
    };
    screens.forEach((name, layout) {
      testWidgets('No overflow on every screen: $name', (tester) async {
        await openGuide(tester, size: layout.$1, textScale: layout.$2);
        expect(tester.takeException(), isNull);
        await startWith(tester, 'Job / employment\nscam');
        for (int i = 0; i < 3; i++) {
          expect(tester.takeException(), isNull);
          await tapText(tester, 'Next step');
        }
        expect(tester.takeException(), isNull);
      });
    });
  });
}
