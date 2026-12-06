import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_router.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/app/app_theme.dart';
import 'package:itraceph/shared/constants/app_colors.dart';
import 'package:itraceph/shared/services/personnel_auth_service.dart';
import 'package:itraceph/shared/session/personnel_session.dart';
import 'package:itraceph/shared/session/personnel_session_scope.dart';
import 'package:itraceph/shared/widgets/personnel_bottom_nav.dart';
import 'package:itraceph/slot1_public_access/views/login_view.dart';
import 'package:itraceph/slot1_public_access/views/welcome_view.dart';
import 'package:itraceph/slot5_incident_management/models/role_permission.dart';
import 'package:itraceph/slot5_incident_management/services/personnel_access_source.dart';
import 'package:itraceph/slot5_incident_management/views/personnel_access_view.dart';
import 'package:itraceph/slot5_incident_management/views/personnel_dashboard_view.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/action_button.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/logout_confirm_sheet.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/evidence_access_view.dart';

import 'slot1_test_helpers.dart' show logIn, useFreshAccounts;
import 'slot6_test_helpers.dart';

final Finder screen = find.byType(PersonnelAccessView);
final Finder logOutButton = find.widgetWithText(ActionButton, 'Log out');
final Finder confirmButton = find.widgetWithText(
  ActionButton,
  'Confirm Logout',
);
final Finder cancelButton = find.widgetWithText(ActionButton, 'Cancel');

const List<String> allowedLabels = [
  'Review reports for Quezon City',
  'Screen, request info or reject reports',
  'Open Incident Records',
  'Identify and link related incidents',
  'Open evidence on reports you can access',
  'Search Verified reports in all NCR cities',
];

const List<String> restrictedLabels = [
  'Managing evidence for other cities’ reports',
  'Reporting User info for other cities',
  'Final QA / HR verification',
  'Changing your own access',
];

/// The app with [session] shared as ITraceApp does, and [routes] on the
/// stack, the last on top.
Future<void> openRoutes(
  WidgetTester tester,
  PersonnelSession session,
  List<String> routes, {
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
        for (final route in routes)
          AppRouter.onGenerateRoute(RouteSettings(name: route)),
      ],
      builder: (context, child) =>
          PersonnelSessionScope(session: session, child: child!),
    ),
  );
  await tester.pumpAndSettle();
}

/// Signed in, as after the login screen.
PersonnelSession signedIn() {
  final PersonnelSession session = PersonnelSession()..start(demoPersonnelId);
  addTearDown(session.dispose);
  return session;
}

/// The real start of the personnel flow, then the dashboard on top.
const List<String> fromLogin = [
  AppRoutes.welcome,
  AppRoutes.login,
  AppRoutes.personnelDashboard,
];

Future<void> openAccessTab(
  WidgetTester tester,
  PersonnelSession session,
) async {
  await openRoutes(tester, session, fromLogin);
  await doubleTap(tester, inNav('Access'));
  expect(screen, findsOneWidget);
}

Future<void> openLogoutSheet(WidgetTester tester) async {
  await tester.ensureVisible(logOutButton);
  await tester.pumpAndSettle();
  await tester.tap(logOutButton);
  await tester.pumpAndSettle();
}

void main() {
  setUp(useFreshAccounts);

  group('Access tab', () {
    testWidgets('Opens 5.12 above one dashboard, never 6.10', (tester) async {
      await openAccessTab(tester, signedIn());
      expect(
        find.byType(EvidenceAccessView, skipOffstage: false),
        findsNothing,
      );
      expect(
        find.byType(PersonnelDashboardView, skipOffstage: false),
        findsOneWidget,
      );
      expect(
        tester
            .widget<PersonnelBottomNav>(find.byType(PersonnelBottomNav))
            .selectedTab,
        PersonnelTab.access,
      );
      await back(tester);
      expect(find.byType(PersonnelDashboardView), findsOneWidget);
      expect(screen, findsNothing);
    });

    testWidgets('Tapping Access again does nothing', (tester) async {
      await openAccessTab(tester, signedIn());
      await doubleTap(tester, inNav('Access'));
      expect(find.byType(PersonnelAccessView, skipOffstage: false), findsOne);
    });

    testWidgets('The dashboard row still opens report evidence (6.10)', (
      tester,
    ) async {
      await openRoutes(tester, signedIn(), fromLogin);
      await doubleTap(tester, find.text('Manage Evidence & Access'));
      expect(find.byType(EvidenceAccessView), findsOneWidget);
      expect(screen, findsNothing);
      // Figma: 6.10 belongs to the Reports tab now.
      expect(
        tester
            .widget<PersonnelBottomNav>(find.byType(PersonnelBottomNav))
            .selectedTab,
        PersonnelTab.reports,
      );
      await doubleTap(tester, inNav('Access'));
      expect(screen, findsOneWidget);
      expect(
        find.byType(EvidenceAccessView, skipOffstage: false),
        findsNothing,
      );
    });
  });

  group('Content', () {
    testWidgets('Figma 5.16 account card', (tester) async {
      await openAccessTab(tester, signedIn());
      for (final text in [
        'Personnel Access',
        'Your account and what your role can do',
        'JR',
        'Officer J. Reyes',
        'j.reyes@email.com',
        'Assigned role',
        'City',
        'Quezon City',
        'Assigned case',
        'CASE-021',
        'My Access',
        'Set by Admin. You can’t change it here.',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      // The role pill and the "Assigned role" row both say it.
      expect(find.text('Authorized Officer'), findsNWidgets(2));
      expect(find.text('Authorized Personnel'), findsNothing);
    });

    testWidgets('Allowed, then restricted, as in Figma', (tester) async {
      await openAccessTab(tester, signedIn());
      expect(find.text('ALLOWED FOR YOUR ROLE'), findsOneWidget);
      expect(find.text('RESTRICTED FOR YOUR ROLE'), findsOneWidget);
      final List<String> labels = [...allowedLabels, ...restrictedLabels];
      double previous = tester
          .getTopLeft(find.text('ALLOWED FOR YOUR ROLE'))
          .dy;
      for (final label in labels) {
        final double y = tester.getTopLeft(find.text(label)).dy;
        expect(y, greaterThan(previous), reason: label);
        previous = y;
        if (label == allowedLabels.last) {
          expect(
            tester.getTopLeft(find.text('RESTRICTED FOR YOUR ROLE')).dy,
            greaterThan(y),
          );
        }
      }
      for (final label in allowedLabels) {
        expect(
          tester.widget<Text>(find.text(label)).style!.color,
          AppColors.textDark,
        );
      }
      for (final label in restrictedLabels) {
        expect(
          tester.widget<Text>(find.text(label)).style!.color,
          AppColors.restrictedText,
        );
      }
    });

    testWidgets('Figma check and lock icons', (tester) async {
      await openAccessTab(tester, signedIn());
      List<Image> icons(String asset) => tester
          .widgetList<Image>(
            find.byWidgetPredicate(
              (widget) =>
                  widget is Image &&
                  (widget.image as AssetImage).assetName == asset,
            ),
          )
          .toList();
      final List<Image> checks = icons('assets/icons/check_white.png');
      final List<Image> locks = icons('assets/icons/lock.png');
      expect(checks, hasLength(allowedLabels.length));
      expect(locks, hasLength(restrictedLabels.length));
      expect(checks.every((i) => i.color == AppColors.allowedText), isTrue);
      expect(locks.every((i) => i.color == AppColors.restrictedText), isTrue);
    });

    testWidgets('Read-only: no switch, checkbox or tappable permission', (
      tester,
    ) async {
      await openAccessTab(tester, signedIn());
      expect(find.byType(Switch), findsNothing);
      expect(find.byType(Checkbox), findsNothing);
      for (final label in [...allowedLabels, ...restrictedLabels]) {
        expect(
          find.ancestor(
            of: find.text(label),
            matching: find.bySubtype<InkResponse>(),
          ),
          findsNothing,
          reason: label,
        );
      }
    });

    testWidgets('Screen readers hear each group and each permission', (
      tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await openAccessTab(tester, signedIn());
      expect(
        tester.getSemantics(find.bySemanticsLabel('Allowed for your role')),
        isSemantics(isHeader: true),
      );
      expect(
        find.bySemanticsLabel('Allowed: ${allowedLabels.first}'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('Restricted: ${restrictedLabels.first}'),
        findsOneWidget,
      );
      expect(
        tester.getSemantics(logOutButton),
        isSemantics(label: 'Log out', isButton: true, hasTapAction: true),
      );
      handle.dispose();
    });

    testWidgets('Signed out, it shows no account but can still log out', (
      tester,
    ) async {
      final PersonnelSession session = PersonnelSession();
      addTearDown(session.dispose);
      await openRoutes(tester, session, [
        AppRoutes.personnelDashboard,
        AppRoutes.personnelAccess,
      ]);
      expect(find.text('No one is signed in.'), findsOneWidget);
      expect(find.text('Officer J. Reyes'), findsNothing);
      expect(logOutButton, findsOneWidget);
    });
  });

  group('Logout', () {
    testWidgets('Opens the Figma confirmation sheet', (tester) async {
      await openAccessTab(tester, signedIn());
      await openLogoutSheet(tester);
      expect(find.byType(LogoutConfirmSheet), findsOneWidget);
      expect(find.text('Log out of iTrace PH?'), findsOneWidget);
      expect(
        find.text(
          'You’ll be signed out and taken to the personnel login screen.',
        ),
        findsOneWidget,
      );
      expect(confirmButton, findsOneWidget);
      expect(cancelButton, findsOneWidget);
      // Confirm Logout comes first, as in Figma.
      expect(
        tester.getTopLeft(confirmButton).dy,
        lessThan(tester.getTopLeft(cancelButton).dy),
      );
    });

    testWidgets('Cancel keeps the session and the page', (tester) async {
      final PersonnelSession session = signedIn();
      await openAccessTab(tester, session);
      await openLogoutSheet(tester);
      await tester.tap(cancelButton);
      await tester.pumpAndSettle();
      expect(find.byType(LogoutConfirmSheet), findsNothing);
      expect(screen, findsOneWidget);
      expect(session.personnelId, demoPersonnelId);

      // It can be opened again afterwards.
      await openLogoutSheet(tester);
      expect(find.byType(LogoutConfirmSheet), findsOneWidget);
    });

    testWidgets('Closing the sheet another way also keeps the session', (
      tester,
    ) async {
      final PersonnelSession session = signedIn();
      await openAccessTab(tester, session);
      await openLogoutSheet(tester);
      await back(tester);
      expect(find.byType(LogoutConfirmSheet), findsNothing);
      expect(screen, findsOneWidget);
      expect(session.isSignedIn, isTrue);
    });

    testWidgets('Confirm ends the session and opens the personnel login', (
      tester,
    ) async {
      final PersonnelSession session = signedIn();
      await openAccessTab(tester, session);
      await openLogoutSheet(tester);
      await doubleTap(tester, confirmButton);
      expect(session.isSignedIn, isFalse);
      expect(find.byType(LoginView), findsOneWidget);
      for (final Type page in [PersonnelAccessView, PersonnelDashboardView]) {
        expect(find.byType(page, skipOffstage: false), findsNothing);
      }
      // One login page, and its Back still reaches Welcome.
      expect(find.byType(LoginView, skipOffstage: false), findsOneWidget);
      await back(tester);
      expect(find.byType(WelcomeView), findsOneWidget);
    });

    testWidgets('Logging in again starts a new session', (tester) async {
      final PersonnelSession session = signedIn();
      await openAccessTab(tester, session);
      await openLogoutSheet(tester);
      await tester.tap(confirmButton);
      await tester.pumpAndSettle();
      expect(session.isSignedIn, isFalse);
      // The sample Authorized Officer account (README, Slot 1).
      await logIn(tester, 'j.reyes@email.com', 'Demo@1234');
      expect(session.personnelId, demoPersonnelId);
      await doubleTap(tester, inNav('Access'));
      expect(find.text('Officer J. Reyes'), findsOneWidget);
    });

    testWidgets('A double tap on Log out opens one sheet', (tester) async {
      await openAccessTab(tester, signedIn());
      await tester.ensureVisible(logOutButton);
      await tester.pumpAndSettle();
      await tester.tap(logOutButton);
      await tester.tap(logOutButton, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byType(LogoutConfirmSheet), findsOneWidget);
    });
  });

  group('Data', () {
    test('Permissions come from the source, not the view', () {
      final List<RolePermission> permissions = personnelAccessSource
          .find(demoPersonnelId)!
          .permissions;
      expect(
        permissions.where((p) => p.isAllowed).map((p) => p.label),
        allowedLabels,
      );
      expect(
        permissions.where((p) => !p.isAllowed).map((p) => p.label),
        restrictedLabels,
      );
      expect(personnelAccessSource.find('PER-unknown'), isNull);
    });

    test('Only data sources import sample data', () {
      // Views, widgets, controllers and the router read data through the
      // source interfaces, so a backend can replace the samples.
      final List<String> offenders = [
        for (final file in Directory('lib').listSync(recursive: true))
          if (file is File &&
              file.path.endsWith('.dart') &&
              !file.path.contains('/services/') &&
              !file.path.contains('/models/sample_') &&
              RegExp(
                r"import '[^']*sample_",
              ).hasMatch(File(file.path).readAsStringSync()))
            file.path,
      ];
      expect(offenders, isEmpty);
    });
  });

  const Map<String, (Size, double)> layouts = {
    '320x568 at 2x': (Size(320, 568), 2),
    '320x568 at 3x': (Size(320, 568), 3),
    '390x844 at 3x': (Size(390, 844), 3),
    'landscape': (Size(844, 390), 1),
  };

  layouts.forEach((name, layout) {
    testWidgets('No overflow, broken words or clipping: $name', (tester) async {
      await loadInter(tester);
      await openRoutes(
        tester,
        signedIn(),
        [AppRoutes.personnelDashboard, AppRoutes.personnelAccess],
        size: layout.$1,
        textScale: layout.$2,
      );
      expect(tester.takeException(), isNull);
      expectNoBrokenWords(tester, screen);
      expectNothingClipped(tester, screen);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -4000));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expectNoBrokenWords(tester, screen);
      expectNothingClipped(tester, screen);

      await openLogoutSheet(tester);
      expect(tester.takeException(), isNull);
      expectNoBrokenWords(tester, find.byType(LogoutConfirmSheet));
    });
  });
}
