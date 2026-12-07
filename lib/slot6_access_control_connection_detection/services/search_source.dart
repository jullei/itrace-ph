import '../models/case_report.dart';
import '../models/search_result.dart';
import 'api_client.dart';

/// Searches Verified and Resolved reports in every city: by suspect contact
/// number, suspect name or category. The server decides what each result may
/// show.
class SearchSource {
  const SearchSource();

  Future<List<SearchResult>> search(String query, SearchField field) async {
    final Map<String, dynamic> json = await Slot6Api.get(
      '/search',
      query: {'q': query.trim(), 'field': field.apiValue},
    );
    return [
      for (final Object? e in (json['results'] as List? ?? const []))
        if (e is Map<String, dynamic>) _result(e),
    ];
  }

  static String _text(Object? v) => v is String ? v : '';

  static SearchResult _result(Map<String, dynamic> e) {
    final DateTime d =
        DateTime.tryParse(_text(e['incident_date']))?.toLocal() ??
        DateTime.fromMillisecondsSinceEpoch(0);
    final String status = _text(e['status']).replaceAll('_', ' ');
    final String title = _text(e['title']);
    final String matched = _text(e['matched']);
    return SearchResult(
      reference: _text(e['reference_no']),
      category: _text(e['category']),
      city: _text(e['city']),
      dateLabel: '${CaseReport.months[d.month - 1]} ${d.day}, ${d.year}',
      statusLabel: status.isEmpty
          ? status
          : status[0].toUpperCase() + status.substring(1),
      isSameCity: e['same_city'] == true,
      title: title.isEmpty ? null : title,
      matched: matched.isEmpty ? null : matched,
    );
  }
}
