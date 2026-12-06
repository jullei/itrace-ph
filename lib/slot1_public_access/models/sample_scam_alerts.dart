import 'scam_alert.dart';

/// SAMPLE DATA copied from Figma 1.6.1. These are not real or live reports.
///
/// Listed in the order of the Explore page.
const List<ScamAlert> sampleScamAlerts = [
  ScamAlert(
    reference: 'ITP-2026-0120',
    category: ScamAlertCategory.phishing,
    status: ScamAlertStatus.verified,
    title: 'Phishing link via SMS',
    summary:
        'Fake bank texts claim your account is locked and link to lookalike '
        'portals.',
    updatedLabel: 'Nov 18, 2026',
    reportCount: 128,
    recency: 1,
  ),
  ScamAlert(
    reference: 'ITP-2026-0132',
    category: ScamAlertCategory.onlineShopping,
    status: ScamAlertStatus.verified,
    title: 'Fake seller after payment',
    summary:
        'Sellers cut contact right after buyers send e-wallet or bank '
        'transfers.',
    updatedLabel: '12 min ago',
    reportCount: 94,
    recency: 0,
  ),
  ScamAlert(
    reference: 'ITP-2026-0116',
    category: ScamAlertCategory.eWalletPayment,
    status: ScamAlertStatus.verified,
    title: 'Unauthorized e-wallet transfer',
    summary:
        'Account takeover attempts targeting instant transfer reference '
        'details.',
    updatedLabel: 'Nov 16, 2026',
    reportCount: 61,
    recency: 2,
  ),
  ScamAlert(
    reference: 'ITP-2026-0108',
    category: ScamAlertCategory.impersonation,
    status: ScamAlertStatus.resolved,
    title: 'Impersonation call & OTP prompt',
    summary:
        'Callers pose as bank or agency support asking for one-time codes.',
    updatedLabel: 'Nov 14, 2026',
    reportCount: 37,
    recency: 3,
  ),
];
