/// Which fields a search looks in. The values are what the server expects.
enum SearchField {
  all(
    'all',
    'All',
    'Reference, phone number, name or scam type',
    'Searches the reference number, the suspect\'s phone number, the '
        'suspect\'s name and the scam type at once.',
  ),
  reference(
    'reference',
    'Reference no.',
    'Report reference, e.g. ITP-2026-0001',
    'The report\'s reference number, such as ITP-2026-0001.',
  ),
  contact(
    'contact',
    'Phone number',
    'Suspect\'s phone number, e.g. 0917',
    'The phone number the scammer used. Type at least 4 digits.',
  ),
  suspect(
    'suspect',
    'Suspect name',
    'Suspect\'s name, e.g. Juan',
    'The name the reporter gave for the suspect.',
  ),
  category(
    'category',
    'Scam type',
    'Scam type, e.g. Online shopping',
    'The kind of scam picked on the report, such as Online shopping scam.',
  );

  const SearchField(this.apiValue, this.label, this.hint, this.help);

  final String apiValue;

  /// The chip's text.
  final String label;

  /// What the search box shows when it is empty.
  final String hint;

  /// One line under the chips that says what this choice looks in.
  final String help;
}

/// One report found by a search across cities.
///
/// Another city's report shows no title and no reporter, only what the
/// Limited Report View allows.
class SearchResult {
  const SearchResult({
    required this.reference,
    required this.category,
    required this.city,
    required this.dateLabel,
    required this.statusLabel,
    required this.isSameCity,
    this.title,
    this.matched,
  });

  final String reference;
  final String category;
  final String city;
  final String dateLabel;
  final String statusLabel;
  final bool isSameCity;

  /// Only for a report of the officer's own city.
  final String? title;

  /// What matched, for example "contact number".
  final String? matched;
}
