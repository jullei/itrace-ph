/// One line of a case's activity, for this app session only.
class CaseActivity {
  const CaseActivity({required this.title, required this.detail});

  /// For example "Link confirmed · J. Reyes".
  final String title;

  /// For example "ITP-2026-0131 added · Today 10:42".
  final String detail;
}
