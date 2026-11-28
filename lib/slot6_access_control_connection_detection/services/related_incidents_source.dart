import '../models/link_check.dart';
import '../models/related_suggestion.dart';
import '../models/report_comparison.dart';
import '../models/sample_related_incidents.dart';
import '../models/sample_report_comparisons.dart';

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
}

/// The source the app uses. Replace this one line to use a backend.
const RelatedIncidentsSource relatedIncidentsSource =
    SampleRelatedIncidentsSource();
