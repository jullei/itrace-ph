import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_router.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/app/app_theme.dart';
import 'package:itraceph/shared/constants/app_colors.dart';
import 'package:itraceph/shared/widgets/page_top_bar.dart';
import 'package:itraceph/slot1_public_access/models/account_type.dart';
import 'package:itraceph/slot1_public_access/views/account_type_view.dart';
import 'package:itraceph/slot1_public_access/views/personnel_login_view.dart';
import 'package:itraceph/slot1_public_access/views/widgets/account_type_card.dart';
import 'package:itraceph/slot1_public_access/views/widgets/public_bottom_nav.dart';

const String pill = 'Verified accounts only';
const AccountType user = AccountType.reportingUser;
const AccountType personnel = AccountType.authorizedPersonnel;

Finder card(AccountType type) =>
    find.widgetWithText(AccountTypeCard, type.title);

final Finder check = find.byWidgetPredicate(
  (widget) =>
      widget is Image &&
      widget.image is AssetImage &&
      (widget.image as AssetImage).assetName ==
          'assets/icons/account_check.png',
);

/// Opens [route], as if it were the only page, at the given screen size.
Future<void> openRoute(
  WidgetTester tester,
  String route, {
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
        AppRouter.onGenerateRoute(RouteSettings(name: route)),
      ],
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> openAccountType(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) =>
    openRoute(tester, AppRoutes.accountType, size: size, textScale: textScale);

Future<void> tapAndSettle(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

/// The selected types. There must always be exactly one.
List<AccountType> selectedTypes(WidgetTester tester) => tester
    .widgetList<AccountTypeCard>(find.byType(AccountTypeCard))
    .where((card) => card.isSelected)
    .map((card) => card.type)
    .toList();

Material surface(WidgetTester tester, AccountType type) =>
    tester.widget<Material>(
      find.descendant(of: card(type), matching: find.byType(Material)),
    );

/// Fill color of the pill.
Color pillColor(WidgetTester tester) {
  final Container container = tester.widget<Container>(
    find.ancestor(of: find.text(pill), matching: find.byType(Container)).first,
  );
  return (container.decoration! as ShapeDecoration).color!;
}

void main() {
  const Map<String, String> entryRoutes = {
    'Welcome': AppRoutes.welcome,
    'Public Dashboard': AppRoutes.publicDashboard,
    'Scam Alerts': AppRoutes.scamAlerts,
    'Safety Tips': AppRoutes.safetyTips,
    'About': AppRoutes.about,
  };

  entryRoutes.forEach((name, route) {
    testWidgets('Opens from $name, and both back actions return there', (
      tester,
    ) async {
      await openRoute(tester, route);

      for (final bool useArrow in [true, false]) {
        // The last "Log in" is the bottom tab, or Welcome's only button.
        await tester.tap(find.text('Log in').last);
        await tester.tap(find.text('Log in').last, warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(find.byType(AccountTypeView), findsOneWidget);

        if (useArrow) {
          await tester.tap(
            find.descendant(
              of: find.byType(PageTopBar),
              matching: find.byType(InkResponse),
            ),
          );
        } else {
          await tester.binding.handlePopRoute();
        }
        await tester.pumpAndSettle();
        expect(find.byType(AccountTypeView, skipOffstage: false), findsNothing);
        expect(
          ModalRoute.of(
            tester.element(find.text('Log in').last),
          )!.settings.name,
          route,
        );
      }
    });
  });

  testWidgets('Shows the exact Figma text and no bottom navigation', (
    tester,
  ) async {
    await openAccountType(tester);
    for (final text in [
      'Log in',
      'Who is logging in?',
      'Choose your account type to continue.',
      'Reporting User',
      'Report incidents, upload evidence, and track your reports.',
      'Authorized Personnel',
      'Review, verify, and manage incident reports.',
      pill,
      'Continue',
      'New here?',
      'Create an account',
    ]) {
      expect(find.text(text), findsOneWidget);
    }
    expect(find.byType(PublicBottomNav), findsNothing);
  });

  testWidgets('Reporting User is selected first', (tester) async {
    await openAccountType(tester);
    expect(selectedTypes(tester), [user]);
    expect(pillColor(tester), AppColors.paleBlush);
  });

  testWidgets('Exactly one card is selected after each tap', (tester) async {
    await openAccountType(tester);
    for (final type in [personnel, personnel, user, personnel, user]) {
      await tapAndSettle(tester, card(type));
      expect(selectedTypes(tester), [type]);
    }
  });

  for (final type in AccountType.values) {
    testWidgets('Selected styling follows ${type.title}', (tester) async {
      await openAccountType(tester);
      await tapAndSettle(tester, card(type));
      final AccountType other = type == user ? personnel : user;

      expect(surface(tester, type).color, AppColors.paleBlush);
      expect(surface(tester, other).color, AppColors.pureWhite);

      final BorderSide selected =
          (surface(tester, type).shape! as RoundedRectangleBorder).side;
      final BorderSide unselected =
          (surface(tester, other).shape! as RoundedRectangleBorder).side;
      expect((selected.color, selected.width), (AppColors.burgundy, 1.582));
      expect((unselected.color, unselected.width), (AppColors.softGrey, 1.055));

      expect(check, findsOneWidget);
      expect(find.descendant(of: card(type), matching: check), findsOneWidget);
      // The pill must never match its card's background.
      expect(
        pillColor(tester),
        type == personnel ? AppColors.blushPink : AppColors.paleBlush,
      );
      expect(pillColor(tester), isNot(surface(tester, personnel).color));
    });
  }

  final Map<AccountType, Finder> logins = {
    user: find.widgetWithText(AppBar, 'Reporting User Login'),
    personnel: find.byType(PersonnelLoginView),
  };

  logins.forEach((type, destination) {
    testWidgets('Continue opens the ${type.title} login once', (tester) async {
      await openAccountType(tester);
      await tapAndSettle(tester, card(type));

      await tester.tap(find.text('Continue'));
      await tester.tap(find.text('Continue'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(destination, findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(AccountTypeView), findsOneWidget);
      expect(selectedTypes(tester), [type]);
    });
  });

  testWidgets('Create an account opens Registration', (tester) async {
    await openAccountType(tester);
    await tapAndSettle(tester, find.text('Create an account'));
    expect(find.widgetWithText(AppBar, 'Registration'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(AccountTypeView), findsOneWidget);
  });

  testWidgets('Cards are announced as a single choice', (tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await openAccountType(tester);
    for (final type in AccountType.values) {
      expect(
        tester.getSemantics(card(type)),
        isSemantics(
          isInMutuallyExclusiveGroup: true,
          hasCheckedState: true,
          isChecked: type == user,
          hasTapAction: true,
        ),
      );
    }
    handle.dispose();
  });

  testWidgets('Continue matches the Figma size', (tester) async {
    await openAccountType(tester);
    final Size size = tester.getSize(find.byType(FilledButton));
    expect(size.width, closeTo(347.8, 0.1));
    expect(size.height, closeTo(50.64, 0.1));
  });

  const Map<String, (Size, double)> screens = {
    '390x844': (Size(390, 844), 1),
    '412x915': (Size(412, 915), 1),
    '360x640': (Size(360, 640), 1),
    '320x568': (Size(320, 568), 1),
    'large text': (Size(390, 844), 1.5),
  };

  screens.forEach((name, screen) {
    testWidgets('No overflow with either type, and links work: $name', (
      tester,
    ) async {
      await openAccountType(tester, size: screen.$1, textScale: screen.$2);
      for (final type in [personnel, user]) {
        await tapAndSettle(tester, card(type));
        expect(tester.takeException(), isNull);
      }

      await tapAndSettle(tester, find.text('Continue'));
      expect(logins[user]!, findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tapAndSettle(tester, find.text('Create an account'));
      expect(find.widgetWithText(AppBar, 'Registration'), findsOneWidget);
    });
  });
}
