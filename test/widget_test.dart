import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/itrace_app.dart';
import 'package:itraceph/shared/constants/app_constants.dart';

void main() {
  testWidgets('App starts on the Splash screen', (tester) async {
    await tester.pumpWidget(const ITraceApp());

    expect(find.text(AppConstants.brandName), findsOneWidget);
    expect(find.text(AppConstants.versionLabel), findsOneWidget);
  });

  testWidgets('Unknown routes show an error page', (tester) async {
    await tester.pumpWidget(const ITraceApp());
    await tester.pump(AppConstants.splashDuration);
    await tester.pumpAndSettle();

    final NavigatorState navigator = tester.state(find.byType(Navigator));
    navigator.pushNamed('/does-not-exist');
    await tester.pumpAndSettle();

    expect(find.text('Page not found.'), findsOneWidget);
  });
}
