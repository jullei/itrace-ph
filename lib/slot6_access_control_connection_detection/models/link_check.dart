/// The report whose possible links are being checked.
class LinkCheck {
  const LinkCheck({
    required this.reference,
    required this.title,
    required this.signals,
  });

  /// For example "ITP-2026-0131".
  final String reference;

  /// Short title, for example "Fake loan app".
  final String title;

  /// What the suggestions have in common, for example "Same account".
  final List<String> signals;
}
