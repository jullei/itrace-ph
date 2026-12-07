import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/slot1_public_access/models/explore_tab.dart';
import 'package:itraceph/slot1_public_access/views/explore_view.dart';
import 'package:itraceph/slot1_public_access/views/guide_view.dart';
import 'package:itraceph/slot1_public_access/views/login_view.dart';
import 'package:itraceph/slot1_public_access/views/public_dashboard_view.dart';
import 'package:itraceph/slot1_public_access/views/register_view.dart';
import 'package:itraceph/slot1_public_access/views/widgets/alert_filter_chip.dart';
import 'package:itraceph/slot1_public_access/views/widgets/auth_page.dart';
import 'package:itraceph/slot1_public_access/views/widgets/form_parts.dart';
import 'package:itraceph/slot1_public_access/views/widgets/public_bottom_nav.dart';
import 'package:itraceph/slot1_public_access/views/widgets/scam_alert_card.dart';
import 'package:itraceph/slot1_public_access/views/widgets/segmented_tabs.dart';

import 'slot1_test_helpers.dart';

Finder inNav(String label) => find.descendant(
  of: find.byType(PublicBottomNav),
  matching: find.text(label),
);

Finder segment(String label) => find.descendant(
  of: find.byWidgetPredicate((widget) => widget is SegmentedTabs),
  matching: find.text(label),
);

List<String?> alertReferences(WidgetTester tester) => tester
    .widgetList<ScamAlertCard>(find.byType(ScamAlertCard))
    .map((card) => card.alert.reference)
    .toList();

List<double> guideCardHeights(WidgetTester tester) => [
  for (
    int index = 0;
    index < find.byType(GuideStepCard).evaluate().length;
    index++
  )
    tester.getSize(find.byType(GuideStepCard).at(index)).height,
];

void main() {
  group('Explore (Figma 1.6)', () {
    testWidgets('Scam Alerts lists the four alerts in Figma order', (
      tester,
    ) async {
      await openRoutes(tester, [
        AppRoutes.publicDashboard,
        AppRoutes.scamAlerts,
      ]);
      expect(find.text('Explore'), findsWidgets);
      expect(alertReferences(tester), [
        'ITP-2026-0120',
        'ITP-2026-0132',
        'ITP-2026-0116',
        'ITP-2026-0108',
      ]);
      expect(
        find.text('ITP-2026-0120 · Updated Nov 18, 2026 · 128 reports'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<PublicBottomNav>(find.byType(PublicBottomNav))
            .selectedTab,
        PublicNavTab.explore,
      );
    });

    final Map<String, String> filters = {
      'Phishing': 'ITP-2026-0120',
      'Shopping': 'ITP-2026-0132',
      'E-wallet': 'ITP-2026-0116',
    };
    filters.forEach((chip, reference) {
      testWidgets('The $chip chip shows only its alert', (tester) async {
        await openRoutes(tester, [AppRoutes.scamAlerts]);
        // The test font is wider than Inter, so the chip row scrolls here.
        final Finder target = find.widgetWithText(AlertFilterChip, chip);
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
        expect(alertReferences(tester), [reference]);
      });
    });

    testWidgets('The tabs switch to Safety Tips and About', (tester) async {
      await openRoutes(tester, [AppRoutes.scamAlerts]);

      await tester.tap(segment('Safety Tips'));
      await tester.pump(const Duration(milliseconds: 60));
      expect(
        find.descendant(
          of: find.byType(TabPageSwitcher).first,
          matching: find.byType(FadeTransition),
        ),
        findsWidgets,
      );
      await tester.pumpAndSettle();
      for (final text in [
        'Simple habits that keep you and your money safe online.',
        'Verify suspicious transactions',
        'Protect your info and OTPs',
        'Check links before opening',
        'Keep your evidence',
        'Use official channels',
        'Think you were scammed? Stop replying and report it.',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }

      await tester.tap(segment('About'));
      await tester.pumpAndSettle();
      for (final text in [
        'What is iTracePH?',
        'A safe place to report online scams, track report status, and help '
            'Authorized Officers link related cases.',
        'Report safely',
        'Track progress',
        'Connect cases',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
    });

    testWidgets('Web Explore pages keep space above their content', (
      tester,
    ) async {
      await openRoutes(tester, [
        AppRoutes.scamAlerts,
      ], size: const Size(1280, 900));
      final Finder heading = find.widgetWithText(AuthHeading, 'Explore');
      expect(tester.getTopLeft(heading).dy, greaterThan(32));
      // Wide windows: the guest tabs move to a side rail.
      expect(find.byType(PublicRail), findsOneWidget);
      expect(find.byType(PublicBottomNav), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Wide Explore uses the rail and balanced alert cards', (
      tester,
    ) async {
      await openRoutes(tester, [
        AppRoutes.scamAlerts,
      ], size: const Size(1280, 900));
      expect(find.byType(PublicNavigationRail), findsOneWidget);
      expect(find.byType(PublicBottomNav), findsNothing);
      expect(
        tester.getSize(find.byType(ScamAlertCard).first).width,
        lessThan(600),
      );
      expect(tester.takeException(), isNull);
    });

    final Map<String, ExploreTab> routes = {
      AppRoutes.scamAlerts: ExploreTab.scamAlerts,
      AppRoutes.safetyTips: ExploreTab.safetyTips,
      AppRoutes.about: ExploreTab.about,
    };
    routes.forEach((route, expected) {
      testWidgets('$route opens Explore on the ${expected.name} tab', (
        tester,
      ) async {
        await openRoutes(tester, [route]);
        final SegmentedTabs<ExploreTab> tabs = tester.widget(
          find.byType(SegmentedTabs<ExploreTab>),
        );
        expect(tabs.selected, expected);
      });
    });

    testWidgets('Home returns to the dashboard below', (tester) async {
      await openRoutes(tester, [
        AppRoutes.publicDashboard,
        AppRoutes.scamAlerts,
      ]);
      await tester.tap(inNav('Home'));
      await tester.pumpAndSettle();
      expect(find.byType(PublicDashboardView), findsOneWidget);
      expect(find.byType(ExploreView, skipOffstage: false), findsNothing);
    });

    testWidgets('Guide replaces Explore, so pages do not pile up', (
      tester,
    ) async {
      await openRoutes(tester, [
        AppRoutes.publicDashboard,
        AppRoutes.scamAlerts,
      ]);
      await doubleTapAndSettle(tester, inNav('Guide'));
      expect(find.byType(GuideView), findsOneWidget);
      expect(find.byType(ExploreView, skipOffstage: false), findsNothing);

      await doubleTapAndSettle(tester, inNav('Explore'));
      expect(find.byType(ExploreView), findsOneWidget);
      expect(find.byType(GuideView, skipOffstage: false), findsNothing);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(PublicDashboardView), findsOneWidget);
    });
  });

  group('Guide (Figma 1.7)', () {
    testWidgets('Desktop uses the side rail and balanced guide steps', (
      tester,
    ) async {
      await openRoutes(tester, [
        AppRoutes.publicGuide,
      ], size: const Size(1280, 900));
      expect(find.byType(PublicNavigationRail), findsOneWidget);
      expect(find.byType(PublicBottomNav), findsNothing);
      expect(
        tester.getSize(find.byType(GuideStepCard).first).width,
        lessThan(600),
      );
      expect(guideCardHeights(tester).toSet(), hasLength(1));
      expect(tester.takeException(), isNull);
    });

    testWidgets('Get started shows four equal steps and the privacy notice', (
      tester,
    ) async {
      await openRoutes(tester, [AppRoutes.publicGuide]);
      for (final text in [
        'New to iTracePH? Follow these steps before you register or log in.',
        'Create an account',
        'Verify your email',
        'Enter the 6-digit verification code sent to your registered email '
            'address. The code expires in 5 minutes. You may request a new '
            'code after 1 minute.',
        'Secure your account',
        'Create a strong password and keep your login credentials and '
            'verification codes private. Never share your password or OTP '
            'with anyone.',
        'Log in and track your reports',
        'Log in using your registered email address and password to access '
            'your personal dashboard, submit incident reports, and monitor '
            'their status and updates.',
        'Data Privacy and Security',
      ]) {
        expect(find.text(text), findsWidgets, reason: text);
      }
      expect(guideCardHeights(tester).toSet(), hasLength(1));
      expect(
        tester
            .widget<PublicBottomNav>(find.byType(PublicBottomNav))
            .selectedTab,
        PublicNavTab.guide,
      );
    });

    testWidgets('Create an account and Log in open their pages', (
      tester,
    ) async {
      await openRoutes(tester, [AppRoutes.publicGuide]);
      await doubleTapAndSettle(
        tester,
        find.widgetWithText(FilledButton, 'Create an account'),
      );
      expect(find.byType(RegisterView), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      await doubleTapAndSettle(
        tester,
        find.widgetWithText(OutlinedButton, 'Log in'),
      );
      expect(find.byType(LoginView), findsOneWidget);
    });

    testWidgets('File a report lists four steps; Start a report logs in', (
      tester,
    ) async {
      await openRoutes(tester, [AppRoutes.publicGuide]);
      await tester.tap(segment('File a report'));
      await tester.pumpAndSettle();
      for (final text in [
        'Prepare before you report. This guide does not file a report with '
            'any agency.',
        'Secure your evidence',
        'Contact your bank or e-wallet',
        'Choose where to report',
        'File your report on iTracePH',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      await doubleTapAndSettle(
        tester,
        find.widgetWithText(FilledButton, 'Start a report'),
      );
      expect(find.byType(LoginView), findsOneWidget);
    });
  });

  for (final (route, tab) in [
    (AppRoutes.scamAlerts, 'Safety Tips'),
    (AppRoutes.publicGuide, 'File a report'),
  ]) {
    testWidgets('$route tabs fade on desktop', (tester) async {
      await openRoutes(tester, [route], size: const Size(1280, 900));
      await tester.tap(segment(tab));
      await tester.pump(const Duration(milliseconds: 60));

      final Finder switcher = route == AppRoutes.publicGuide
          ? find.byType(TabPageSwitcher).last
          : find.byType(TabPageSwitcher).first;
      expect(
        find.descendant(of: switcher, matching: find.byType(FadeTransition)),
        findsWidgets,
      );
      await tester.pumpAndSettle();
    });
  }

  const Map<String, (Size, double)> screens = {
    'small phone': (Size(320, 568), 1),
    'large text': (Size(390, 844), 2),
  };
  screens.forEach((name, screen) {
    for (final route in [AppRoutes.scamAlerts, AppRoutes.publicGuide]) {
      testWidgets('No overflow on $route: $name', (tester) async {
        await openRoutes(
          tester,
          [route],
          size: screen.$1,
          textScale: screen.$2,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });
}
