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
import 'package:itraceph/slot1_public_access/views/widgets/login_options.dart';
import 'package:itraceph/slot1_public_access/views/widgets/login_segments.dart';
import 'package:itraceph/slot1_public_access/views/widgets/public_bottom_nav.dart';
import 'package:itraceph/slot1_public_access/views/widgets/warning_banner.dart';
import 'package:itraceph/slot5_incident_management/views/personnel_dashboard_view.dart';

final Finder fields = find.byType(EditableText);
final Finder logInButton = find.widgetWithText(FilledButton, 'Log in');
final Finder rememberMe = find.text('Remember me');
final Finder reportingSegment = find.descendant(
  of: find.byType(LoginSegments),
  matching: find.text('Reporting User'),
);
final Finder dashboard = find.byType(PersonnelDashboardView);

EditableText editable(WidgetTester tester, int index) =>
    tester.widget<EditableText>(fields.at(index));

Future<void> tapAndSettle(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

/// Opens the login the way a user does: from the account type screen.
Future<void> openLogin(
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
          const RouteSettings(name: AppRoutes.accountType),
        ),
      ],
    ),
  );
  await tester.pumpAndSettle();
  await tapAndSettle(tester, find.text('Authorized Personnel'));
  await tapAndSettle(tester, find.text('Continue'));
  expect(find.byType(PersonnelLoginView), findsOneWidget);
}

void expectPersonnelStillSelected(WidgetTester tester) {
  expect(find.byType(AccountTypeView), findsOneWidget);
  final AccountTypeCard selected = tester
      .widgetList<AccountTypeCard>(find.byType(AccountTypeCard))
      .singleWhere((card) => card.isSelected);
  expect(selected.type, AccountType.authorizedPersonnel);
}

void main() {
  testWidgets('Back arrow returns with the selection kept', (tester) async {
    await openLogin(tester);
    await tapAndSettle(
      tester,
      find.descendant(
        of: find.byType(PageTopBar),
        matching: find.byType(InkResponse),
      ),
    );
    expectPersonnelStillSelected(tester);
  });

  testWidgets('System back returns with the selection kept', (tester) async {
    await openLogin(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expectPersonnelStillSelected(tester);
  });

  testWidgets('Shows the exact Figma text and no bottom navigation', (
    tester,
  ) async {
    await openLogin(tester);
    for (final text in [
      'Welcome back',
      'Log in with your official agency account.',
      'Reporting User',
      'Authorized Personnel',
      'Official email',
      'j.reyes@agency.gov.ph',
      'Password',
      'Enter your password',
      'Show',
      'Remember me',
      'Forgot password?',
      'Personnel accounts are issued by the agency. Access is logged and '
          'monitored.',
      'Need access?',
      'Contact your administrator',
    ]) {
      expect(find.text(text), findsOneWidget);
    }
    // The page title and the button.
    expect(find.text('Log in'), findsNWidgets(2));
    expect(find.byType(PublicBottomNav), findsNothing);
  });

  testWidgets('Fields start empty, so the email is only a hint', (
    tester,
  ) async {
    await openLogin(tester);
    expect(fields, findsNWidgets(2));
    expect(editable(tester, 0).controller.text, isEmpty);
    expect(editable(tester, 1).controller.text, isEmpty);

    await tester.enterText(fields.at(0), 'me@agency.gov.ph');
    await tester.pump();
    expect(find.text('me@agency.gov.ph'), findsOneWidget);
    expect(editable(tester, 0).style.color, AppColors.textDark);
  });

  testWidgets('Show and Hide change only the visibility of the password', (
    tester,
  ) async {
    await openLogin(tester);
    await tester.enterText(fields.at(1), 'secret');
    await tester.pump();
    expect(editable(tester, 1).obscureText, isTrue);

    await tapAndSettle(tester, find.text('Show'));
    expect(editable(tester, 1).obscureText, isFalse);
    expect(editable(tester, 1).controller.text, 'secret');

    await tapAndSettle(tester, find.text('Hide'));
    expect(editable(tester, 1).obscureText, isTrue);
    expect(editable(tester, 1).controller.text, 'secret');
    expect(editable(tester, 0).obscureText, isFalse);
  });

  testWidgets('Keyboard does not correct or suggest the password', (
    tester,
  ) async {
    await openLogin(tester);
    expect(editable(tester, 0).autocorrect, isFalse);
    expect(editable(tester, 1).autocorrect, isFalse);
    expect(editable(tester, 1).enableSuggestions, isFalse);

    // Revealing the password must not turn them on.
    await tapAndSettle(tester, find.text('Show'));
    expect(editable(tester, 1).autocorrect, isFalse);
    expect(editable(tester, 1).enableSuggestions, isFalse);
  });

  testWidgets('Remember me toggles its Burgundy check', (tester) async {
    await openLogin(tester);
    Color boxColor() {
      final Container box = tester.widget<Container>(
        find.descendant(
          of: find.byType(LoginOptions),
          matching: find.byType(Container),
        ),
      );
      return (box.decoration! as BoxDecoration).color!;
    }

    expect(boxColor(), AppColors.pureWhite);
    expect(find.byIcon(Icons.check), findsNothing);

    await tapAndSettle(tester, rememberMe);
    expect(boxColor(), AppColors.burgundy);
    expect(find.byIcon(Icons.check), findsOneWidget);

    await tapAndSettle(tester, rememberMe);
    expect(boxColor(), AppColors.pureWhite);
  });

  testWidgets('Typed text survives Show and Remember me', (tester) async {
    await openLogin(tester);
    await tester.enterText(fields.at(0), 'me@agency.gov.ph');
    await tester.enterText(fields.at(1), 'secret');
    await tapAndSettle(tester, find.text('Show'));
    await tapAndSettle(tester, rememberMe);
    expect(editable(tester, 0).controller.text, 'me@agency.gov.ph');
    expect(editable(tester, 1).controller.text, 'secret');
  });

  testWidgets('Reporting User segment replaces this page', (tester) async {
    await openLogin(tester);
    await tester.tap(reportingSegment);
    await tester.tap(reportingSegment, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Reporting User Login'), findsOneWidget);
    expect(find.byType(PersonnelLoginView, skipOffstage: false), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expectPersonnelStillSelected(tester);

    // The account type screen must still respond.
    await tapAndSettle(tester, find.text('Continue'));
    expect(find.byType(PersonnelLoginView), findsOneWidget);
  });

  testWidgets('Selected segment does nothing', (tester) async {
    await openLogin(tester);
    await tapAndSettle(tester, find.text('Authorized Personnel'));
    expect(find.byType(PersonnelLoginView), findsOneWidget);
  });

  testWidgets('Log in opens the dashboard once', (tester) async {
    await openLogin(tester);
    await tester.tap(logInButton);
    await tester.tap(logInButton, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(dashboard, findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(PersonnelLoginView), findsOneWidget);
  });

  testWidgets('Placeholders and the banner are not tappable', (tester) async {
    await openLogin(tester);
    for (final text in ['Forgot password?', 'Contact your administrator']) {
      expect(
        find.ancestor(
          of: find.text(text),
          matching: find.bySubtype<InkResponse>(),
        ),
        findsNothing,
      );
      await tapAndSettle(tester, find.text(text));
      expect(find.byType(PersonnelLoginView), findsOneWidget);
    }
    expect(
      find.descendant(
        of: find.byType(WarningBanner),
        matching: find.bySubtype<InkResponse>(),
      ),
      findsNothing,
    );
  });

  testWidgets('Button and inputs match the Figma sizes', (tester) async {
    await openLogin(tester);
    final Size button = tester.getSize(logInButton);
    expect(button.width, closeTo(347.8, 0.1));
    expect(button.height, closeTo(50.64, 0.1));
    for (int i = 0; i < 2; i++) {
      final Size input = tester.getSize(find.byType(TextField).at(i));
      expect(input.width, closeTo(347.8, 0.1));
      expect(input.height, closeTo(46.42, 0.5));
      expect(tester.getRect(fields.at(i)).left, closeTo(35, 0.1));
    }
  });

  testWidgets('Inputs are announced with their labels', (tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await openLogin(tester);
    for (final (int index, String label) in [
      (0, 'Official email'),
      (1, 'Password'),
    ]) {
      expect(tester.getSemantics(fields.at(index)).label, contains(label));
    }
    handle.dispose();
  });

  testWidgets('Form is usable with the keyboard open', (tester) async {
    await openLogin(tester, size: const Size(360, 640));
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(fields.at(1));
    await tester.pumpAndSettle();
    expect(tester.getRect(fields.at(1)).bottom, lessThanOrEqualTo(640 - 300));

    await tapAndSettle(tester, logInButton);
    expect(dashboard, findsOneWidget);
  });

  const Map<String, (Size, double)> screens = {
    '390x844': (Size(390, 844), 1),
    '412x915': (Size(412, 915), 1),
    '360x640': (Size(360, 640), 1),
    '320x568': (Size(320, 568), 1),
    'large text': (Size(390, 844), 1.5),
  };

  screens.forEach((name, screen) {
    testWidgets('No overflow, and everything is reachable: $name', (
      tester,
    ) async {
      await openLogin(tester, size: screen.$1, textScale: screen.$2);
      expect(tester.takeException(), isNull);

      await tapAndSettle(tester, find.text('Show'));
      await tapAndSettle(tester, rememberMe);
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.text('Contact your administrator'));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.text('Contact your administrator')).bottom,
        lessThanOrEqualTo(screen.$1.height),
      );
      await tapAndSettle(tester, logInButton);
      expect(dashboard, findsOneWidget);
    });
  });
}
