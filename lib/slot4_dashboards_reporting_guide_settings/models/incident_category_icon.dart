import 'package:flutter/material.dart';

/// The icon of each crime category (Final Paper 2.3.2), as drawn on the
/// Slot 4 Figma screens. Unknown or missing categories use a document icon.
IconData incidentCategoryIcon(String? category) => switch (category) {
  'Online shopping scam' => Icons.shopping_cart_outlined,
  'E-wallet / payment scam' => Icons.account_balance_wallet_outlined,
  'Phishing / smishing' => Icons.link_rounded,
  'Investment scam' => Icons.trending_up_rounded,
  'Job / employment scam' => Icons.work_outline_rounded,
  'Loan scam' => Icons.payments_outlined,
  'Romance scam' => Icons.favorite_border_rounded,
  'Impersonation scam' => Icons.person_off_outlined,
  'Prize / lottery scam' => Icons.card_giftcard_rounded,
  'Identity theft' => Icons.badge_outlined,
  'Other (Specify)' => Icons.more_horiz_rounded,
  _ => Icons.description_outlined,
};
