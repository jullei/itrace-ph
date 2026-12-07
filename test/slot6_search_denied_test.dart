import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:itraceph/app/app_theme.dart';
import 'package:itraceph/shared/services/backend_session.dart';
import 'package:itraceph/shared/utils/app_exception.dart';
import 'package:itraceph/slot5_incident_management/services/api_client.dart';
import 'package:itraceph/slot5_incident_management/services/refreshable.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/action_button.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/refresh_gate.dart';
import 'package:itraceph/slot6_access_control_connection_detection/controllers/search_reports_controller.dart';
import 'package:itraceph/slot6_access_control_connection_detection/models/search_result.dart';
import 'package:itraceph/slot6_access_control_connection_detection/services/search_source.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/access_denied_view.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/search_reports_view.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

const Map<String, dynamic> _found = {
  'query': '0965',
  'field': 'all',
  'count': 2,
  'results': [
    {
      'reference_no': 'ITP-2026-0011',
      'status': 'verified',
      'category': 'Online shopping scam',
      'incident_date': '2026-12-07',
      'city': 'Quezon City',
      'same_city': true,
      'title': 'School supplies fake',
      'matched': 'contact number',
    },
    {
      'reference_no': 'ITP-2026-0007',
      'status': 'resolved',
      'category': 'Online shopping scam',
      'incident_date': '2026-12-01',
      'city': 'Makati',
      'same_city': false,
      'title': null,
      'matched': 'contact number',
    },
  ],
};

class _Blocked implements Refreshable {
  @override
  Future<void> refresh() async =>
      throw const AccessBlockedException('Access blocked.');
}

void main() {
  setUp(() => BackendSession.start('test-token'));
  tearDown(BackendSession.end);

  test('Search sends the text and field and reads the limited results', () async {
    Uri? seen;
    Slot5Api.client = MockClient((r) async {
      seen = r.url;
      return _json(_found);
    });
    final List<SearchResult> rows = await const SearchSource().search(
      ' 0965 ',
      SearchField.contact,
    );
    expect(seen!.path, '/api/slot6/search');
    expect(seen!.queryParameters, {'q': '0965', 'field': 'contact'});
    expect(rows, hasLength(2));
    expect(rows[0].isSameCity, isTrue);
    expect(rows[0].title, 'School supplies fake');
    expect(rows[1].isSameCity, isFalse);
    expect(rows[1].title, isNull);
    expect(rows[1].statusLabel, 'Resolved');
    expect(rows[1].matched, 'contact number');
  });

  testWidgets('Empty text searches nothing; a refused search shows the message', (
    tester,
  ) async {
    int calls = 0;
    Slot5Api.client = MockClient((r) async {
      calls++;
      return _json({
        'error': 'invalid_input',
        'message': 'Type a contact number, suspect name or category.',
      }, 400);
    });
    final GlobalKey<NavigatorState> key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(navigatorKey: key, home: const SizedBox()),
    );
    final SearchReportsController controller = SearchReportsController(
      key.currentState!,
    );
    addTearDown(controller.dispose);

    await controller.search('   ');
    expect(calls, 0);
    expect(controller.hasSearched, isFalse);

    await controller.search('x');
    expect(controller.error, contains('Type a contact number'));
    expect(controller.results, isEmpty);
  });

  testWidgets('Results show another city without a title, and open on tap', (
    tester,
  ) async {
    Slot5Api.client = MockClient((_) async => _json(_found));
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const SearchReportsView()),
    );
    await tester.enterText(find.byType(TextField), '0965');
    await tester.pumpAndSettle();

    expect(find.text('ITP-2026-0011'), findsOneWidget);
    expect(find.textContaining('School supplies fake'), findsOneWidget);
    // Another city's report: the category, not a title.
    expect(find.textContaining('Makati'), findsOneWidget);
    expect(find.widgetWithText(ActionButton, 'Open report'), findsOneWidget);
    expect(
      find.widgetWithText(ActionButton, 'View limited details'),
      findsOneWidget,
    );
    expect(find.text('Matched on contact number'), findsNWidgets(2));
  });

  testWidgets('Each choice says what it searches', (tester) async {
    Slot5Api.client = MockClient((_) async => _json(_found));
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const SearchReportsView()),
    );
    expect(find.text(SearchField.all.help), findsOneWidget);

    await tester.tap(find.text('Scam type'));
    await tester.pumpAndSettle();
    expect(find.text(SearchField.category.help), findsOneWidget);
    expect(find.text(SearchField.all.help), findsNothing);

    await tester.tap(find.text('Phone number'));
    await tester.pumpAndSettle();
    expect(find.text(SearchField.contact.help), findsOneWidget);
  });

  testWidgets('A blocked load shows Access Denied, not an error', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: RefreshGate(
          sources: [_Blocked()],
          builder: (_) => const Text('The screen'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AccessDeniedView), findsOneWidget);
    expect(find.text('The screen'), findsNothing);
    expect(find.text('Access denied'), findsOneWidget);
  });

  test('Slot 5 turns 403 access_blocked into AccessBlockedException', () async {
    Slot5Api.client = MockClient(
      (_) async => _json({'error': 'access_blocked'}, 403),
    );
    expect(
      Slot5Api.get('/reports/x'),
      throwsA(isA<AccessBlockedException>()),
    );
  });
}
