import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_routes.dart';

/// Opens the earlier Incident Management screen of [incidentNumber] on top
/// of the page that is showing.
///
/// Incident Records now opens Record Details (Figma 5.20), so the tests of
/// the earlier screens reach them by route instead of "Open record".
Future<void> openEarlierManagement(
  WidgetTester tester, {
  String incidentNumber = 'INC-00122',
}) async {
  final NavigatorState navigator = tester.state<NavigatorState>(
    find.byType(Navigator).first,
  );
  unawaited(
    navigator.pushNamed(
      AppRoutes.incidentManagement,
      arguments: incidentNumber,
    ),
  );
  await tester.pumpAndSettle();
}
