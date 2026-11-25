import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_router.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/app/app_theme.dart';
import 'package:itraceph/shared/constants/app_colors.dart';
import 'package:itraceph/shared/widgets/page_top_bar.dart';
import 'package:itraceph/slot1_public_access/views/account_type_view.dart';
import 'package:itraceph/slot1_public_access/views/public_dashboard_view.dart';
import 'package:itraceph/slot1_public_access/views/scam_alerts_view.dart';
import 'package:itraceph/slot1_public_access/views/widgets/alert_filter_chip.dart';
import 'package:itraceph/slot1_public_access/views/widgets/explore_tile.dart';
import 'package:itraceph/slot1_public_access/views/widgets/public_bottom_nav.dart';
import 'package:itraceph/slot1_public_access/views/widgets/scam_alert_card.dart';

const String phishing = 'Phishing link via SMS';
const String selling = 'Online selling scam';
const String eWallet = 'Unauthorized e-wallet transfer';
const String call = 'Impersonation call & OTP prompt';

Finder inNav(String label) => find.descendant(
  of: find.byType(PublicBottomNav),
  matching: find.text(label),
);

Finder chip(String label) => find.widgetWithText(AlertFilterChip, label);

Future<void> openDashboard(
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
      onGenerateInitialRoutes: (_) => [
        AppRouter.onGenerateRoute(
          const RouteSettings(name: AppRoutes.publicDashboard),
        ),
      ],
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> openAlerts(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  await openDashboard(tester, size: size, textScale: textScale);
  await tester.tap(inNav('Explore'));
  await tester.pumpAndSettle();
  expect(find.byType(ScamAlertsView), findsOneWidget);
}

/// Titles of the cards on screen, in order.
List<String> cardTitles(WidgetTester tester) => tester
    .widgetList<ScamAlertCard>(find.byType(ScamAlertCard))
    .map((card) => card.alert.title)
    .toList();

Future<void> select(WidgetTester tester, String label) async {
  await tester.ensureVisible(chip(label));
  await tester.tap(chip(label));
  await tester.pumpAndSettle();
}

/// Labels of the selected chips. There must always be exactly one.
List<String> selectedChips(WidgetTester tester) => tester
    .widgetList<AlertFilterChip>(find.byType(AlertFilterChip))
    .where((chip) => chip.isSelected)
    .map((chip) => chip.label)
    .toList();

void main() {
  final Map<String, Finder> entries = {
    'Scam Alerts tile': find.widgetWithText(ExploreTile, 'Scam Alerts'),
    'See all': find.text('See all'),
    'Explore tab': inNav('Explore'),
  };

  entries.forEach((name, target) {
    testWidgets('$name opens Scam Alerts once, and back returns', (
      tester,
    ) async {
      await openDashboard(tester);
      await tester.tap(target);
      await tester.tap(target, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byType(ScamAlertsView), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(PageTopBar),
          matching: find.byType(InkResponse),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(PublicDashboardView), findsOneWidget);
      expect(find.byType(ScamAlertsView, skipOffstage: false), findsNothing);
    });
  });

  testWidgets('All is selected first and shows every alert', (tester) async {
    await openAlerts(tester);
    expect(selectedChips(tester), ['All']);
    expect(cardTitles(tester), [phishing, selling, eWallet, call]);
  });

  const Map<String, List<String>> filters = {
    'Phishing': [phishing],
    'Selling': [selling],
    'E-wallet': [eWallet],
  };

  filters.forEach((label, titles) {
    testWidgets('$label shows only its alerts, and All restores them', (
      tester,
    ) async {
      await openAlerts(tester);

      await select(tester, label);
      expect(selectedChips(tester), [label]);
      expect(cardTitles(tester), titles);

      await select(tester, 'All');
      expect(selectedChips(tester), ['All']);
      expect(cardTitles(tester), hasLength(4));
    });
  });

  testWidgets('Switches directly between filters', (tester) async {
    await openAlerts(tester);
    for (final MapEntry(key: label, value: titles) in filters.entries) {
      await select(tester, label);
      expect(cardTitles(tester), titles);
    }
  });

  testWidgets('Only the selected chip has the active colors', (tester) async {
    await openAlerts(tester);
    await select(tester, 'Selling');

    Material surface(String label) => tester.widget<Material>(
      find.descendant(of: chip(label), matching: find.byType(Material)),
    );
    expect(surface('Selling').color, AppColors.paleBlush);
    expect(surface('All').color, AppColors.pureWhite);
  });

  testWidgets('Filter starts at All when reopened', (tester) async {
    await openAlerts(tester);
    await select(tester, 'Phishing');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.tap(inNav('Explore'));
    await tester.pumpAndSettle();
    expect(selectedChips(tester), ['All']);
  });

  testWidgets('Home returns to the existing dashboard', (tester) async {
    await openAlerts(tester);
    await tester.tap(inNav('Home'));
    await tester.pumpAndSettle();

    expect(
      find.byType(PublicDashboardView, skipOffstage: false),
      findsOneWidget,
    );
    expect(find.byType(ScamAlertsView, skipOffstage: false), findsNothing);

    // The dashboard must still respond afterwards.
    await tester.tap(inNav('Explore'));
    await tester.pumpAndSettle();
    expect(find.byType(ScamAlertsView), findsOneWidget);
  });

  testWidgets('Explore tab stays on Scam Alerts', (tester) async {
    await openAlerts(tester);
    await tester.tap(inNav('Explore'));
    await tester.pumpAndSettle();
    expect(find.byType(ScamAlertsView), findsOneWidget);
  });

  final Map<String, Finder> tabs = {
    'Guide': find.widgetWithText(AppBar, 'Reporting Guide'),
    'Log in': find.byType(AccountTypeView),
  };

  tabs.forEach((label, destination) {
    testWidgets('$label tab opens its page, keeping the filter', (
      tester,
    ) async {
      await openAlerts(tester);
      await select(tester, 'E-wallet');
      await tester.tap(inNav(label));
      await tester.pumpAndSettle();
      expect(destination, findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(selectedChips(tester), ['E-wallet']);
    });
  });

  const Map<String, (Size, double)> screens = {
    '390x844': (Size(390, 844), 1),
    '412x915': (Size(412, 915), 1),
    '360x640': (Size(360, 640), 1),
    '320x568': (Size(320, 568), 1),
    'large text': (Size(390, 844), 1.5),
  };

  screens.forEach((name, screen) {
    testWidgets('No overflow with any filter: $name', (tester) async {
      await openAlerts(tester, size: screen.$1, textScale: screen.$2);
      for (final label in ['Phishing', 'Selling', 'E-wallet', 'All']) {
        await select(tester, label);
        expect(tester.takeException(), isNull);
      }
    });
  });
}
