import '../../shared/utils/app_exception.dart';
import '../models/report_action_models.dart';
import '../models/verification_check.dart';
import 'api_client.dart';
import 'incident_report_source.dart';
import 'slot5_json.dart';

/// The officer's actions on a report (backend POST /reports/:id/...).
///
/// Each method completes only after the server really did it, and throws an
/// AppException with a safe message when the database refuses (for example
/// a wrong status or another city's report). Run them through
/// BaseController.runAction, and show success only after they return.
abstract interface class ReportActionSource {
  /// True when the actions really reach the backend. False for the Sample
  /// source, whose screens stay demonstrations.
  bool get isLive;

  /// Submitted -> Under Review.
  Future<ActionOutcome> startReview(String reference);

  /// Saves the first screening (all 5 checks). The report stays Under Review
  /// until the Admin's second screening.
  Future<ActionOutcome> firstScreening(
    String reference,
    Set<VerificationCheck> checks,
  );

  /// Asks the reporter for more information (due in 3 days).
  Future<ActionOutcome> requestInfo(String reference, String message);

  /// Rejects with one of the 6 reasons and an explanation.
  Future<ActionOutcome> reject(
    String reference,
    int reasonId,
    String explanation,
  );

  /// Resolves a Verified report. A null outcome shows the standard message.
  Future<ActionOutcome> resolve(String reference, {String? outcomeMessage});

  /// The 6 rejection reasons, in order.
  Future<List<RejectionReason>> rejectionReasons();

  /// The report's status history, oldest first.
  Future<List<HistoryEntry>> history(String reference);
}

/// Does nothing and saves nothing. Used while the screens are a demonstration.
class SampleReportActionSource implements ReportActionSource {
  const SampleReportActionSource();

  static const List<RejectionReason> _reasons = [
    RejectionReason(
      id: 1,
      name: 'Insufficient or invalid information',
      description: 'The information provided is incomplete or not valid.',
    ),
    RejectionReason(
      id: 2,
      name: 'No supporting evidence',
      description: 'There is not enough supporting evidence.',
    ),
    RejectionReason(
      id: 3,
      name: 'Outside platform scope',
      description: 'The reported incident is not covered by iTracePH.',
    ),
    RejectionReason(
      id: 4,
      name: 'Duplicate report',
      description: 'An existing report covers the same incident.',
    ),
    RejectionReason(
      id: 5,
      name: 'Unable to validate incident details',
      description: 'The incident details cannot be verified or confirmed.',
    ),
    RejectionReason(
      id: 6,
      name: 'Other',
      description: 'Another valid reason, which the explanation must state.',
    ),
  ];

  @override
  bool get isLive => false;

  @override
  Future<ActionOutcome> startReview(String reference) async =>
      const ActionOutcome();

  @override
  Future<ActionOutcome> firstScreening(
    String reference,
    Set<VerificationCheck> checks,
  ) async => const ActionOutcome();

  @override
  Future<ActionOutcome> requestInfo(String reference, String message) async =>
      const ActionOutcome();

  @override
  Future<ActionOutcome> reject(
    String reference,
    int reasonId,
    String explanation,
  ) async => const ActionOutcome();

  @override
  Future<ActionOutcome> resolve(
    String reference, {
    String? outcomeMessage,
  }) async => const ActionOutcome();

  @override
  Future<List<RejectionReason>> rejectionReasons() async => _reasons;

  @override
  Future<List<HistoryEntry>> history(String reference) async => const [];
}

/// Sends the actions to the backend.
class HttpReportActionSource implements ReportActionSource {
  const HttpReportActionSource();

  @override
  bool get isLive => true;

  String _path(String reference, String action) {
    final String? id = HttpIncidentReportSource.idFor(reference);
    if (id == null) {
      throw const AppException(
        'That report is not loaded. Please go back and try again.',
      );
    }
    return '/reports/$id/$action';
  }

  @override
  Future<ActionOutcome> startReview(String reference) async {
    await Slot5Api.post(_path(reference, 'start-review'));
    return const ActionOutcome();
  }

  @override
  Future<ActionOutcome> firstScreening(
    String reference,
    Set<VerificationCheck> checks,
  ) async {
    await Slot5Api.post(_path(reference, 'first-screening'), {
      'checks': {
        'information_reviewed': checks.contains(
          VerificationCheck.informationReviewed,
        ),
        'evidence_examined': checks.contains(
          VerificationCheck.evidenceExamined,
        ),
        'details_complete': checks.contains(VerificationCheck.detailsComplete),
        'incident_legitimate': checks.contains(
          VerificationCheck.incidentLegitimate,
        ),
        'report_relevant': checks.contains(VerificationCheck.reportValid),
      },
    });
    return const ActionOutcome();
  }

  @override
  Future<ActionOutcome> requestInfo(String reference, String message) async {
    final Map<String, dynamic> json = await Slot5Api.post(
      _path(reference, 'request-info'),
      {'message': message},
    );
    return ActionOutcome(dueAt: Slot5Json.dateTime(json['due_at']));
  }

  @override
  Future<ActionOutcome> reject(
    String reference,
    int reasonId,
    String explanation,
  ) async {
    await Slot5Api.post(_path(reference, 'reject'), {
      'reason_id': reasonId,
      'explanation': explanation,
    });
    return const ActionOutcome();
  }

  @override
  Future<ActionOutcome> resolve(
    String reference, {
    String? outcomeMessage,
  }) async {
    final Map<String, dynamic> json = await Slot5Api.post(
      _path(reference, 'resolve'),
      {'outcome_message': ?outcomeMessage},
    );
    return ActionOutcome(outcomeMessage: json['outcome_message'] as String?);
  }

  @override
  Future<List<RejectionReason>> rejectionReasons() async {
    final Map<String, dynamic> json = await Slot5Api.get('/rejection-reasons');
    return [
      for (final Object? r in (json['reasons'] as List? ?? const []))
        if (r is Map<String, dynamic>)
          RejectionReason(
            id: (r['reason_id'] as num).toInt(),
            name: (r['name'] as String?) ?? '',
            description: (r['description'] as String?) ?? '',
          ),
    ];
  }

  @override
  Future<List<HistoryEntry>> history(String reference) async {
    final Map<String, dynamic> json = await Slot5Api.get(
      _path(reference, 'history'),
    );
    return [
      for (final Object? e in (json['events'] as List? ?? const []))
        if (e is Map<String, dynamic>) Slot5Json.historyEntry(e),
    ];
  }
}

/// The source the app uses: the backend when the app is run with
/// SLOT5_API_URL (env/supabase.json), the sample otherwise (tests). With the
/// Sample source the Verify screen stays a demonstration and the other
/// action screens stay placeholders.
const ReportActionSource reportActionSource =
    bool.hasEnvironment('SLOT5_API_URL')
    ? HttpReportActionSource()
    : SampleReportActionSource();
