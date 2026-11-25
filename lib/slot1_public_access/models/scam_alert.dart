/// Type of scam.
enum ScamAlertCategory {
  phishing('Phishing or fake link'),
  onlineSelling('Online selling scam'),
  eWalletOrBank('E-wallet or bank fraud'),
  textOrCall('Text or call scam');

  const ScamAlertCategory(this.label);

  final String label;
}

/// Review status of a scam alert.
enum ScamAlertStatus {
  newReport('New'),
  underReview('Under review'),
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
    required this.postedLabel,
    required this.reportCount,
  });

  final String reference;
  final ScamAlertCategory category;
  final ScamAlertStatus status;
  final String title;
  final String summary;

  /// When it was posted, as text, for example "12 min ago".
  final String postedLabel;
  final int reportCount;
}
