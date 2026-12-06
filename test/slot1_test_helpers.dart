import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_router.dart';
import 'package:itraceph/app/app_theme.dart';
import 'package:itraceph/shared/session/personnel_session.dart';
import 'package:itraceph/shared/session/personnel_session_scope.dart';
import 'package:itraceph/slot1_public_access/services/account_service.dart';
import 'package:itraceph/slot1_public_access/views/widgets/auth_text_field.dart';

/// A new demo account store, so lockouts and new accounts do not carry over
/// from one test to the next.
void useFreshAccounts() {
  accountService = DemoAccountService();
}

/// The app with [routes] on the stack, the last on top, at the Figma size.
///
/// [arguments] go to the top route. [session] is shared as ITraceApp does.
Future<void> openRoutes(
  WidgetTester tester,
  List<String> routes, {
  Object? arguments,
  PersonnelSession? session,
  Size size = const Size(390, 844),
  double textScale = 1,
  bool settle = true,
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
        for (int i = 0; i < routes.length; i++)
          AppRouter.onGenerateRoute(
            RouteSettings(
              name: routes[i],
              arguments: i == routes.length - 1 ? arguments : null,
            ),
          ),
      ],
      builder: session == null
          ? null
          : (context, child) =>
                PersonnelSessionScope(session: session, child: child!),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await pumpPage(tester);
  }
}

/// Lets a page transition finish on screens with a running countdown,
/// where pumpAndSettle would wait forever.
Future<void> pumpPage(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

/// The text box of the field labelled [label] (without the red star).
Finder fieldLabelled(String label) => find.descendant(
  of: find.byWidgetPredicate(
    (widget) => widget is AuthTextField && widget.label == label,
  ),
  matching: find.byType(TextField),
);

/// The red or grey note under the field labelled [label], or null.
String? errorOf(WidgetTester tester, String label) => tester
    .widget<AuthTextField>(
      find.byWidgetPredicate(
        (widget) => widget is AuthTextField && widget.label == label,
      ),
    )
    .error;

/// Taps [target] twice quickly, as a double tap, then settles.
Future<void> doubleTapAndSettle(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.tap(target, warnIfMissed: false);
  await tester.pumpAndSettle();
}

/// Types the email and password on the Log In page and taps Log in.
Future<void> logIn(
  WidgetTester tester,
  String email,
  String password, {
  bool settle = true,
}) async {
  await tester.enterText(fieldLabelled('Email address'), email);
  await tester.enterText(fieldLabelled('Password'), password);
  final Finder button = find.widgetWithText(FilledButton, 'Log in');
  await tester.ensureVisible(button);
  await tester.pump();
  await tester.tap(button);
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await pumpPage(tester);
  }
}
