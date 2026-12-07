/// Type of scam: the 11 incident categories agreed in the Final Paper (2.3.2)
/// and stored in the database (`incident_categories`).
enum ScamAlertCategory {
  onlineShopping('Online shopping scam'),
  eWalletPayment('E-wallet / payment scam'),
  phishing('Phishing / smishing'),
  investment('Investment scam'),
  jobEmployment('Job / employment scam'),
  loan('Loan scam'),
  romance('Romance scam'),
  impersonation('Impersonation scam'),
  prizeLottery('Prize / lottery scam'),
  identityTheft('Identity theft'),
  other('Other (Specify)');

  const ScamAlertCategory(this.label);

  final String label;
}

/// Status of the verified report behind a scam alert (database:
/// `scam_alerts.status`, verified or resolved).
enum ScamAlertStatus {
  verified('Verified'),
  resolved('Resolved');

  const ScamAlertStatus(this.label);

  final String label;
}

/// One public scam alert.
class ScamAlert {
  const ScamAlert({
    required this.reference,
    required this.category,
    required this.status,
    required this.title,
    required this.summary,
    required this.updatedLabel,
    required this.reportCount,
    required this.recency,
  });

  final String? reference;
  final ScamAlertCategory category;
  final ScamAlertStatus status;
  final String title;
  final String summary;

  /// When it was last updated, as text, for example "12 min ago".
  final String updatedLabel;
  final int reportCount;

  /// 0 for the most recently updated alert, 1 for the next, and so on.
  final int recency;
}
