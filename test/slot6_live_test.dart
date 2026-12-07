import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:itraceph/app/app_router.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/app/app_theme.dart';
import 'package:itraceph/shared/services/backend_session.dart';
import 'package:itraceph/shared/utils/app_exception.dart';
import 'package:itraceph/slot5_incident_management/services/api_client.dart';
import 'package:itraceph/slot6_access_control_connection_detection/controllers/compare_reports_controller.dart';
import 'package:itraceph/slot6_access_control_connection_detection/controllers/related_links_session.dart';
import 'package:itraceph/slot6_access_control_connection_detection/models/comparison_verdict.dart';
import 'package:itraceph/slot6_access_control_connection_detection/models/link_check.dart';
import 'package:itraceph/slot6_access_control_connection_detection/models/match_confidence.dart';
import 'package:itraceph/slot6_access_control_connection_detection/models/related_suggestion.dart';
import 'package:itraceph/slot6_access_control_connection_detection/models/report_comparison.dart';
import 'package:itraceph/slot6_access_control_connection_detection/services/incident_case_source.dart';
import 'package:itraceph/slot6_access_control_connection_detection/services/related_incidents_source.dart';
import 'package:itraceph/slot6_access_control_connection_detection/services/slot6_json.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

const Map<String, dynamic> _related = {
  'report': {
    'reference_no': 'ITP-2026-0012',
    'title': 'ML tournament',
    'category': 'Online shopping scam',
    'status': 'submitted',
    'contact_number': '09651568931',
    'city': 'Quezon City',
  },
  'suggestions': [
    {
      'reference_no': 'ITP-2026-0011',
      'same_city': true,
      'city': 'Quezon City',
      'title': 'School supplies fake',
      'category': 'Online shopping scam',
      'incident_at': '2026-12-07T03:30:00.000Z',
    },
    {
      'reference_no': 'ITP-2026-0007',
      'same_city': false,
      'city': 'Makati',
      'title': null,
      'category': 'Online shopping scam',
      'incident_at': '2026-12-01T03:30:00.000Z',
    },
  ],
};

Map<String, dynamic> _compare(String match, String state) => {
  'basis': {'type': 'contact_number', 'value': '09651568931'},
  'examined': {
    'reference_no': 'ITP-2026-0012',
    'category': 'Online shopping scam',
    'incident_at': '2026-12-07T03:30:00.000Z',
    'city': 'Quezon City',
    'status': 'submitted',
    'reporter': 'Paolo Santos',
    'reporter_hidden': false,
  },
  'suggested': {
    'reference_no': match,
    'category': 'Online shopping scam',
    'incident_at': '2026-12-02T03:30:00.000Z',
    'city': match == 'ITP-2026-0007' ? 'Makati' : 'Quezon City',
    'status': 'verified',
    'reporter': match == 'ITP-2026-0007' ? null : 'Ana Cruz',
    'reporter_hidden': match == 'ITP-2026-0007',
  },
  'link': {'state': state, if (state == 'existing_case') 'case_no': 'CASE-021'},
  'dismissed': false,
};

const Map<String, dynamic> _case = {
  'case_no': 'CASE-021',
  'title': 'Fake seller',
  'status': 'Under Review',
  'assignees': ['J. Reyes'],
  'reports': [
    {
      'reference_no': 'ITP-2026-0011',
      'category': 'Online shopping scam',
      'incident_at': '2026-12-07T03:30:00.000Z',
      'city': 'Quezon City',
      'is_original': false,
      'title': 'School supplies fake',
      'reporter': 'Ana Cruz',
    },
    {
      'reference_no': 'ITP-2026-0007',
      'category': 'Online shopping scam',
      'incident_at': '2026-12-01T03:30:00.000Z',
      'city': 'Makati',
      'is_original': true,
      'title': null,
      'reporter': null,
    },
  ],
  'shared': {'contact_number': '09651568931', 'suspect_name': null},
};

class _FakeRelated implements RelatedIncidentsSource {
  _FakeRelated({this.failDismiss = false, this.linkResult});

  final bool failDismiss;
  final String? linkResult;
  final List<String> calls = [];

  @override
  LinkCheck get check => const LinkCheck(reference: '', title: '', signals: []);
  @override
  List<RelatedSuggestion> get suggestions => const [];
  @override
  ReportComparison? findComparison(String matchReference) => null;

  @override
  Future<void> dismiss(String matchReference, String reason) async {
    calls.add('dismiss $matchReference $reason');
    if (failDismiss) throw const AppException('Cannot reach the server.');
  }

  @override
  Future<void> undo(String matchReference) async =>
      calls.add('undo $matchReference');

  @override
  Future<String?> link(String matchReference) async {
    calls.add('link $matchReference');
    return linkResult;
  }
}

void main() {
  final http.Client savedClient = Slot5Api.client;
  setUp(() => BackendSession.start('test-token'));
  tearDown(() {
    Slot5Api.client = savedClient;
    BackendSession.end();
  });

  group('Slot6Json', () {
    test('suggestions: contact number match, other city has no title', () {
      final LinkCheck check = Slot6Json.linkCheck(_related);
      expect(check.reference, 'ITP-2026-0012');
      expect(check.title, 'ML tournament');
      final List<RelatedSuggestion> list = Slot6Json.suggestions(_related);
      expect(list, hasLength(2));
      expect(list[0].title, 'School supplies fake');
      expect(list[0].confidence, MatchConfidence.high);
      expect(list[0].matchReasons, ['Same contact number']);
      expect(list[1].title, 'Online shopping scam · Makati');
      expect(list[1].matchReasons, contains('Handled in Makati'));
    });

    test('comparison: states decide whether the link can be confirmed', () {
      final ReportComparison existing = Slot6Json.comparison(
        _compare('ITP-2026-0011', 'existing_case'),
      );
      expect(existing.caseNumber, 'CASE-021');
      expect(existing.isLinkable, isTrue);

      final ReportComparison fresh = Slot6Json.comparison(
        _compare('ITP-2026-0011', 'new_case'),
      );
      expect(fresh.caseNumber, isNull);
      expect(fresh.isLinkable, isTrue);

      for (final String state in ['already_linked', 'conflict', 'unavailable']) {
        expect(
          Slot6Json.comparison(_compare('ITP-2026-0011', state)).isLinkable,
          isFalse,
          reason: state,
        );
      }
    });

    test('comparison: verdicts and hidden reporter', () {
      final ReportComparison c = Slot6Json.comparison(
        _compare('ITP-2026-0007', 'unavailable'),
      );
      final Map<String, ComparisonVerdict> v = {
        for (final f in c.fields) f.label: f.verdict,
      };
      expect(v['Contact number'], ComparisonVerdict.match);
      expect(v['Category'], ComparisonVerdict.match);
      expect(v['Date'], ComparisonVerdict.close);
      expect(v['City'], ComparisonVerdict.different);
      expect(v['Status'], ComparisonVerdict.different);
      expect(v['Reporter'], ComparisonVerdict.partial);
      final String dateDetail = c.fields
          .firstWhere((f) => f.label == 'Date')
          .verdictText;
      expect(dateDetail, 'Close · 5 days');
    });

    test('case: limited reports get labels instead of hidden values', () {
      final c = Slot6Json.incidentCase(_case);
      expect(c.caseNumber, 'CASE-021');
      expect(c.assignedOfficers, ['J. Reyes']);
      expect(c.sharedIdentifiers, ['09651568931']);
      expect(c.reports[0].title, 'School supplies fake');
      expect(c.reports[1].title, 'Online shopping scam · Makati');
      expect(c.reports[1].reporterName, 'Not shown');
      expect(c.reports[1].isOriginal, isTrue);
      expect(c.reports[1].confidence, isNull);
      expect(c.reports[0].confidence, MatchConfidence.high);
    });
  });

  group('Http sources', () {
    test('Related loads suggestions and their comparisons', () async {
      final List<String> paths = [];
      Slot5Api.client = MockClient((r) async {
        paths.add('${r.method} ${r.url.path}');
        if (r.url.path.endsWith('/related')) return _json(_related);
        if (r.url.path.endsWith('/compare/ITP-2026-0011')) {
          return _json(_compare('ITP-2026-0011', 'new_case'));
        }
        return _json({'error': 'no_connection'}, 404);
      });
      final HttpRelatedIncidentsSource source = HttpRelatedIncidentsSource()
        ..reference = 'ITP-2026-0012';
      await source.refresh();

      expect(source.check.reference, 'ITP-2026-0012');
      expect(source.suggestions, hasLength(2));
      expect(source.findComparison('ITP-2026-0011'), isNotNull);
      // A comparison the backend refuses is simply missing.
      expect(source.findComparison('ITP-2026-0007'), isNull);
      expect(paths, contains('GET /api/slot6/reports/ITP-2026-0012/related'));
    });

    test('Related with no report loads nothing', () async {
      int calls = 0;
      Slot5Api.client = MockClient((r) async {
        calls++;
        return _json({});
      });
      final HttpRelatedIncidentsSource source = HttpRelatedIncidentsSource();
      await source.refresh();
      expect(calls, 0);
      expect(source.suggestions, isEmpty);
    });

    test('Dismiss, Undo and Link are saved on the server', () async {
      final List<String> seen = [];
      Slot5Api.client = MockClient((r) async {
        seen.add('${r.method} ${r.url.path} ${r.body}');
        if (r.url.path.endsWith('/links')) {
          return _json({'case_no': 'CASE-030', 'created': true}, 201);
        }
        return _json({'remaining': 1}, 201);
      });
      final HttpRelatedIncidentsSource source = HttpRelatedIncidentsSource()
        ..reference = 'ITP-2026-0012';

      await source.dismiss('ITP-2026-0011', 'Different person');
      await source.undo('ITP-2026-0011');
      final String? caseNo = await source.link('ITP-2026-0011');

      expect(caseNo, 'CASE-030');
      expect(seen[0], contains('POST /api/slot6/dismissals '));
      expect(seen[0], contains('"reason":"Different person"'));
      expect(seen[1], contains('POST /api/slot6/dismissals/undo '));
      expect(seen[2], contains('"source":"ITP-2026-0012"'));
      expect(seen[2], contains('"match":"ITP-2026-0011"'));
    });

    test('A refused action throws a message that is safe to show', () async {
      Slot5Api.client = MockClient(
        (_) async => _json({
          'error': 'link_unavailable',
          'message': 'Only an officer with access to both reports can link.',
        }, 403),
      );
      final HttpRelatedIncidentsSource source = HttpRelatedIncidentsSource()
        ..reference = 'ITP-2026-0012';
      expect(
        source.link('ITP-2026-0007'),
        throwsA(
          isA<AppException>().having(
            (e) => e.message,
            'message',
            contains('access to both reports'),
          ),
        ),
      );
    });

    test('Case source loads a case by number', () async {
      Slot5Api.client = MockClient((r) async {
        expect(r.url.path, '/api/slot6/cases/CASE-021');
        return _json(_case);
      });
      final HttpIncidentCaseSource source = HttpIncidentCaseSource();
      expect(source.find('CASE-021'), isNull);
      await CaseLoader(source, 'CASE-021').refresh();
      expect(source.find('CASE-021')!.reportCount, 2);
    });
  });

  group('Compare controller with live data', () {
    Future<(CompareReportsController, RelatedLinksSession, _FakeRelated)> setUpController(
      WidgetTester tester, {
      required _FakeRelated related,
      required ReportComparison comparison,
    }) async {
      final GlobalKey<NavigatorState> key = GlobalKey<NavigatorState>();
      final RelatedLinksSession session = RelatedLinksSession();
      addTearDown(session.dispose);
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: key,
          theme: AppTheme.light,
          onGenerateRoute: AppRouter.onGenerateRoute,
          initialRoute: AppRoutes.personnelDashboard,
        ),
      );
      await tester.pumpAndSettle();
      // A page above the dashboard, as Compare Reports is in the app: a
      // saved Dismiss closes it.
      key.currentState!.push(
        MaterialPageRoute<void>(builder: (_) => const SizedBox()),
      );
      await tester.pumpAndSettle();
      final CompareReportsController controller = CompareReportsController(
        key.currentState!,
        session,
        comparison,
        related: related,
      );
      addTearDown(controller.dispose);
      return (controller, session, related);
    }

    const ReportComparison newCase = ReportComparison(
      thisReference: 'ITP-2026-0012',
      matchReference: 'ITP-2026-0011',
      confidence: MatchConfidence.high,
      fields: [],
      isLinkable: true,
    );

    testWidgets('A link that starts a new case can be confirmed', (tester) async {
      final (controller, session, related) = await setUpController(
        tester,
        related: _FakeRelated(linkResult: 'CASE-021'),
        comparison: newCase,
      );
      expect(controller.existingCase, isNull);
      expect(controller.canConfirmLink, isTrue);

      await controller.confirmLink(confirm: () async => true);
      await tester.pumpAndSettle();

      expect(related.calls, ['link ITP-2026-0011']);
      expect(session.linkFor('ITP-2026-0011')!.caseNumber, 'CASE-021');
    });

    testWidgets('A failed Dismiss keeps the suggestion and shows the error', (
      tester,
    ) async {
      final (controller, session, related) = await setUpController(
        tester,
        related: _FakeRelated(failDismiss: true),
        comparison: newCase,
      );
      String? error;
      await controller.dismiss(
        askReason: () async => 'Different person',
        onError: (m) => error = m,
      );
      expect(related.calls, ['dismiss ITP-2026-0011 Different person']);
      expect(error, 'Cannot reach the server.');
      expect(session.isDismissed('ITP-2026-0011'), isFalse);
    });

    testWidgets('A saved Dismiss hides the suggestion', (tester) async {
      final (controller, session, _) = await setUpController(
        tester,
        related: _FakeRelated(),
        comparison: newCase,
      );
      await controller.dismiss(askReason: () async => 'Different person');
      await tester.pumpAndSettle();
      expect(session.isDismissed('ITP-2026-0011'), isTrue);
      expect(session.reasonFor('ITP-2026-0011'), 'Different person');
    });
  });
}
