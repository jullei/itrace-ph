import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/slot1_public_access/models/scam_alert.dart';
import 'package:itraceph/slot1_public_access/services/scam_alert_source.dart';
import 'package:itraceph/slot1_public_access/views/widgets/scam_alert_card.dart';

import 'slot1_test_helpers.dart';

class _QueuedScamAlertSource implements ScamAlertSource {
  _QueuedScamAlertSource(this._requests);

  final List<Future<List<ScamAlert>> Function()> _requests;
  int _requestIndex = 0;

  @override
  Future<List<ScamAlert>> loadAlerts() => _requests[_requestIndex++]();
}

const ScamAlert _alert = ScamAlert(
  reference: 'ITP-TEST-1',
  category: ScamAlertCategory.phishing,
  status: ScamAlertStatus.verified,
  title: 'Public phishing warning',
  summary: 'A short, generalized awareness summary.',
  updatedLabel: 'Dec 8, 2026',
  reportCount: 1,
  recency: 0,
);

void main() {
  testWidgets('Explore shows loading, retryable error, then live alerts', (
    tester,
  ) async {
    final Completer<List<ScamAlert>> firstRequest =
        Completer<List<ScamAlert>>();
    final Completer<List<ScamAlert>> retryRequest =
        Completer<List<ScamAlert>>();
    final ScamAlertSource originalSource = scamAlertSource;
    final _QueuedScamAlertSource source = _QueuedScamAlertSource([
      () => firstRequest.future,
      () => retryRequest.future,
    ]);
    scamAlertSource = source;
    addTearDown(() => scamAlertSource = originalSource);

    await openRoutes(tester, [AppRoutes.scamAlerts], settle: false);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    firstRequest.completeError(const ScamAlertLoadFailure());
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Unable to load published scam alerts. Check your connection and try again.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Retry'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    retryRequest.complete([_alert]);
    await tester.pumpAndSettle();

    expect(find.text('Public phishing warning'), findsOneWidget);
    expect(find.byType(ScamAlertCard), findsOneWidget);
    expect(source._requestIndex, 2);
  });

  testWidgets('Explore reports when there are no published alerts', (
    tester,
  ) async {
    final ScamAlertSource originalSource = scamAlertSource;
    scamAlertSource = _QueuedScamAlertSource([() async => []]);
    addTearDown(() => scamAlertSource = originalSource);

    await openRoutes(tester, [AppRoutes.scamAlerts]);

    expect(
      find.text('There are no published scam alerts yet.'),
      findsOneWidget,
    );
    expect(find.byType(ScamAlertCard), findsNothing);
  });
}
