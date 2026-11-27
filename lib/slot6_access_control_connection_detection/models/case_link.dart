/// A report linked into a case during this app session.
///
/// SESSION ONLY: it is never saved, and no one is notified.
class CaseLink {
  const CaseLink({
    required this.caseNumber,
    required this.addedReference,
    required this.confirmedBy,
    required this.confirmedAt,
  });

  /// For example "CASE-021".
  final String caseNumber;

  /// The report added to the case, for example "ITP-2026-0131".
  final String addedReference;

  /// The officer who confirmed, for example "J. Reyes".
  final String confirmedBy;

  /// When it was confirmed, from the app's clock.
  final DateTime confirmedAt;
}
