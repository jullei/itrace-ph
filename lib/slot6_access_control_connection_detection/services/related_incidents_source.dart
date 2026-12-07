import '../../slot5_incident_management/services/refreshable.dart';
import '../models/link_check.dart';
import '../models/related_suggestion.dart';
import '../models/report_comparison.dart';
import '../models/sample_related_incidents.dart';
import '../models/sample_report_comparisons.dart';
import 'api_client.dart';
import 'slot6_json.dart';
import 'slot6_live.dart';

/// Where related-incident suggestions and comparisons come from (Figma
/// 6.1 and 6.2).
///
/// Controllers only see this interface; a backend version can replace
/// [relatedIncidentsSource] later. Dismissals and links stay in the app's
/// RelatedLinksSession.
abstract interface class RelatedIncidentsSource {
  /// The report the suggestions are for.
  LinkCheck get check;

  /// All suggestions, most likely first.
  List<RelatedSuggestion> get suggestions;

  /// The side-by-side comparison for [matchReference], or null.
  ReportComparison? findComparison(String matchReference);

  /// Saves a dismissal with its [reason]. The sample saves nothing.
  Future<void> dismiss(String matchReference, String reason);

  /// Takes a dismissal back. The sample saves nothing.
  Future<void> undo(String matchReference);

  /// Confirms the link. Completes with the number of the case the reports
  /// are in, or null when the source has no cases of its own (the sample).
  Future<String?> link(String matchReference);
}

/// Reads the static sample suggestions. No network, no storage.
class SampleRelatedIncidentsSource implements RelatedIncidentsSource {
  const SampleRelatedIncidentsSource();

  @override
  LinkCheck get check => sampleLinkCheck;

  @override
  List<RelatedSuggestion> get suggestions => sampleRelatedSuggestions;

  @override
  ReportComparison? findComparison(String matchReference) =>
      sampleReportComparisons[matchReference];

  @override
  Future<void> dismiss(String matchReference, String reason) async {}

  @override
  Future<void> undo(String matchReference) async {}

  @override
  Future<String?> link(String matchReference) async => null;
}

/// Reads the suggestions for one report from the backend.
///
/// Set [reference] to the report being checked, then [refresh]. Each
/// suggestion's comparison is loaded with it, so the Compare screen opens at
/// once. Dismiss, Undo and Link are saved on the server.
class HttpRelatedIncidentsSource implements RelatedIncidentsSource, Refreshable {
  /// The report whose related incidents are shown. Empty: none chosen.
  String reference = '';

  LinkCheck _check = const LinkCheck(reference: '', title: '', signals: []);
  List<RelatedSuggestion> _suggestions = const [];
  final Map<String, ReportComparison> _comparisons = {};

  @override
  LinkCheck get check => _check;

  @override
  List<RelatedSuggestion> get suggestions => _suggestions;

  @override
  ReportComparison? findComparison(String matchReference) =>
      _comparisons[matchReference];

  @override
  Future<void> refresh() async {
    _comparisons.clear();
    if (reference.isEmpty) {
      _check = const LinkCheck(reference: '', title: '', signals: []);
      _suggestions = const [];
      return;
    }
    final Map<String, dynamic> json = await Slot6Api.get(
      '/reports/$reference/related',
    );
    _check = Slot6Json.linkCheck(json);
    _suggestions = Slot6Json.suggestions(json);
    await Future.wait([
      for (final RelatedSuggestion s in _suggestions) _loadComparison(s),
    ]);
  }

  Future<void> _loadComparison(RelatedSuggestion s) async {
    try {
      final Map<String, dynamic> json = await Slot6Api.get(
        '/reports/$reference/compare/${s.reference}',
      );
      _comparisons[s.reference] = Slot6Json.comparison(json);
    } on Slot6ApiException {
      // No comparison for this one: Compare shows its placeholder.
    }
  }

  @override
  Future<void> dismiss(String matchReference, String reason) async {
    await Slot6Api.post('/dismissals', {
      'source': reference,
      'match': matchReference,
      'reason': reason,
    });
  }

  @override
  Future<void> undo(String matchReference) async {
    await Slot6Api.post('/dismissals/undo', {
      'source': reference,
      'match': matchReference,
    });
  }

  @override
  Future<String?> link(String matchReference) async {
    final Map<String, dynamic> json = await Slot6Api.post('/links', {
      'source': reference,
      'match': matchReference,
    });
    final Object? caseNo = json['case_no'];
    return caseNo is String ? caseNo : null;
  }
}

/// The source the app uses: the backend when the app is started with
/// SLOT5_API_URL, otherwise the sample.
final RelatedIncidentsSource relatedIncidentsSource = slot6IsLive
    ? HttpRelatedIncidentsSource()
    : const SampleRelatedIncidentsSource();
