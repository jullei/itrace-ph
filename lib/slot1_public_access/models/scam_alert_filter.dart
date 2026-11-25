import 'scam_alert.dart';

/// The filter chips on the Scam Alerts screen.
enum ScamAlertFilter {
  all('All', null),
  phishing('Phishing', ScamAlertCategory.phishing),
  selling('Selling', ScamAlertCategory.onlineSelling),
  eWallet('E-wallet', ScamAlertCategory.eWalletOrBank);

  const ScamAlertFilter(this.label, this.category);

  final String label;

  /// The category to show, or null to show every alert.
  final ScamAlertCategory? category;

  bool matches(ScamAlert alert) =>
      category == null || alert.category == category;
}
