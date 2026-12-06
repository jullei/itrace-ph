/// The content of the Reporting Guide (Final Paper 2.3.4.2): the same for
/// every user and not editable in the app.
library;

/// One of the reporting authorities, with the official contact details the
/// app shows (Final Paper 2.3.4.2, Step 3).
class GuideAuthority {
  const GuideAuthority({
    required this.name,
    required this.shortName,
    required this.description,
    required this.contactLine,
    required this.link,
  });

  final String name;

  /// For the summary on Step 4, for example "PNP-ACG".
  final String shortName;
  final String description;

  /// The phone and the website or email, as shown on the card.
  final String contactLine;

  /// Opened outside the app: the website, or an email when there is none.
  final Uri link;
}

/// One item of an evidence checklist (Step 1).
class EvidenceItem {
  const EvidenceItem(this.title, this.hint);

  final String title;
  final String hint;
}

/// One incident type of the guide: the same list as the report form.
class GuideCategory {
  const GuideCategory({
    required this.name,
    required this.label,
    required this.evidence,
    required this.recommended,
  });

  /// As in the report form and the database, e.g. "Loan scam".
  final String name;

  /// The name on the type grid, with the line break of the Figma tiles.
  final String label;
  final List<EvidenceItem> evidence;

  /// The two recommended authorities, in the order shown.
  final List<GuideAuthority> recommended;
}

abstract final class GuideContent {
  static final GuideAuthority pnpAcg = GuideAuthority(
    name: 'PNP Anti-Cybercrime Group',
    shortName: 'PNP-ACG',
    description: 'Online scams and cybercrime',
    contactLine: '0998-598-8116 · acg.pnp.gov.ph',
    link: Uri.parse('https://acg.pnp.gov.ph'),
  );
  static final GuideAuthority bsp = GuideAuthority(
    name: 'Bangko Sentral ng Pilipinas',
    shortName: 'BSP',
    description: 'Complaints about banks and e-wallets',
    contactLine: '(02) 8708-7087 · consumeraffairs@bsp.gov.ph',
    link: Uri.parse('mailto:consumeraffairs@bsp.gov.ph'),
  );
  static final GuideAuthority nbi = GuideAuthority(
    name: 'NBI Cybercrime Division',
    shortName: 'NBI',
    description: 'Investigation of online fraud',
    contactLine: '(02) 8523-8231 · nbi.gov.ph/report-to-nbi',
    link: Uri.parse('https://nbi.gov.ph/report-to-nbi'),
  );
  static final GuideAuthority cicc = GuideAuthority(
    name: 'CICC Hotline 1326',
    shortName: 'CICC',
    description: 'Scam reports and coordination',
    contactLine: 'Call 1326 · report@cicc.gov.ph',
    link: Uri.parse('mailto:report@cicc.gov.ph'),
  );

  /// Every authority, in the order of the Figma cards.
  static final List<GuideAuthority> authorities = [pnpAcg, bsp, nbi, cicc];

  /// The four steps of the guide.
  static const List<String> steps = [
    'Secure Your Evidence',
    'Contact Your Bank or E-Wallet',
    'Choose Where to Report',
    'File Your Report on iTracePH',
  ];

  /// Step 2: the details to have ready.
  static const List<String> detailsToHaveReady = [
    'Transaction reference number',
    'Date and time of the transfer',
    'Amount sent',
    "Recipient's account or wallet number",
  ];

  /// The incident types, in the order of the report form. Recommended
  /// authorities as in the Final Paper (2.3.4.2, Step 3).
  static final List<GuideCategory> categories = [
    GuideCategory(
      name: 'Online shopping scam',
      label: 'Online shopping\nscam',
      recommended: [pnpAcg, cicc],
      evidence: const [
        EvidenceItem(
          'Screenshot the product post or listing',
          'Include the price and the seller name',
        ),
        EvidenceItem(
          'Screenshot the chat with the seller',
          'Include their name, number and profile',
        ),
        EvidenceItem(
          'Screenshot the payment receipt',
          'Shows amount, date, time and reference no.',
        ),
        EvidenceItem(
          "Save the seller's profile or page link",
          'Copy it exactly as shown',
        ),
      ],
    ),
    GuideCategory(
      name: 'E-wallet / payment scam',
      label: 'E-wallet /\npayment scam',
      recommended: [pnpAcg, bsp],
      evidence: const [
        EvidenceItem(
          'Screenshot the transfer receipt',
          'Shows amount, date, time and reference no.',
        ),
        EvidenceItem(
          'Screenshot the chat with the scammer',
          'Include their name, number and profile',
        ),
        EvidenceItem(
          "Save the recipient's wallet number and name",
          'Copy it exactly as shown in your app',
        ),
        EvidenceItem(
          'Keep the SMS or in-app transfer notice',
          "Don't delete it, even after you report",
        ),
      ],
    ),
    GuideCategory(
      name: 'Phishing / smishing',
      label: 'Phishing /\nsmishing',
      recommended: [pnpAcg, cicc],
      evidence: const [
        EvidenceItem(
          'Screenshot the message or email',
          'Include the sender and the date',
        ),
        EvidenceItem(
          'Copy the link exactly as written',
          "Don't open the link again",
        ),
        EvidenceItem(
          "Note the sender's number or email address",
          'Copy it exactly as shown',
        ),
        EvidenceItem(
          'Screenshot any page that asked for your details',
          'Such as a fake log-in or OTP page',
        ),
      ],
    ),
    GuideCategory(
      name: 'Investment scam',
      label: 'Investment\nscam',
      recommended: [nbi, pnpAcg],
      evidence: const [
        EvidenceItem(
          'Screenshot the offer or investment page',
          'Include the promised returns',
        ),
        EvidenceItem(
          'Screenshot the chats with the person or group',
          'Include their names and profiles',
        ),
        EvidenceItem(
          'Save the receipt of every payment',
          'Shows amount, date, time and reference no.',
        ),
        EvidenceItem(
          'Save the accounts that received your money',
          'Copy them exactly as shown',
        ),
      ],
    ),
    GuideCategory(
      name: 'Job / employment scam',
      label: 'Job / employment\nscam',
      recommended: [pnpAcg, cicc],
      evidence: const [
        EvidenceItem(
          'Screenshot the job post or offer',
          'Include the company name given',
        ),
        EvidenceItem(
          'Screenshot the chat with the recruiter',
          'Include their name, number and profile',
        ),
        EvidenceItem(
          'Save the receipt of any fee you paid',
          'Shows amount, date, time and reference no.',
        ),
        EvidenceItem(
          'Keep any documents they sent you',
          'Such as a contract or ID request',
        ),
      ],
    ),
    GuideCategory(
      name: 'Loan scam',
      label: 'Loan scam',
      recommended: [pnpAcg, cicc],
      evidence: const [
        EvidenceItem(
          'Screenshot the loan offer or app page',
          'Include the app or lender name',
        ),
        EvidenceItem(
          'Screenshot the messages from the lender',
          'Include their name and number',
        ),
        EvidenceItem(
          'Save the receipt of any fee you paid',
          'Shows amount, date, time and reference no.',
        ),
        EvidenceItem(
          'Screenshot any threats or harassment',
          'Include the date and the sender',
        ),
      ],
    ),
    GuideCategory(
      name: 'Romance scam',
      label: 'Romance scam',
      recommended: [pnpAcg, nbi],
      evidence: const [
        EvidenceItem(
          'Screenshot the chats with the person',
          'Include their name and profile',
        ),
        EvidenceItem(
          'Save their profile link and photos',
          'Copy the link exactly as shown',
        ),
        EvidenceItem(
          'Save the receipt of any money you sent',
          'Shows amount, date, time and reference no.',
        ),
        EvidenceItem(
          'Save the accounts that received your money',
          'Copy them exactly as shown',
        ),
      ],
    ),
    GuideCategory(
      name: 'Impersonation scam',
      label: 'Impersonation\nscam',
      recommended: [pnpAcg, nbi],
      evidence: const [
        EvidenceItem(
          'Screenshot the message from the impersonator',
          'Include the name and number used',
        ),
        EvidenceItem(
          'Save the fake profile link or number',
          'Copy it exactly as shown',
        ),
        EvidenceItem(
          'Screenshot any request for money or codes',
          'Include the date and time',
        ),
        EvidenceItem(
          'Save the receipt of any money you sent',
          'Shows amount, date, time and reference no.',
        ),
      ],
    ),
    GuideCategory(
      name: 'Prize / lottery scam',
      label: 'Prize / lottery\nscam',
      recommended: [pnpAcg, cicc],
      evidence: const [
        EvidenceItem(
          'Screenshot the prize message or post',
          'Include the sender and the date',
        ),
        EvidenceItem(
          "Note the sender's number or profile",
          'Copy it exactly as shown',
        ),
        EvidenceItem(
          'Save the receipt of any fee you paid',
          'Shows amount, date, time and reference no.',
        ),
        EvidenceItem(
          'Screenshot the chat with the sender',
          'Include what they asked you to do',
        ),
      ],
    ),
    GuideCategory(
      name: 'Identity theft',
      label: 'Identity theft',
      recommended: [nbi, pnpAcg],
      evidence: const [
        EvidenceItem(
          "Screenshot accounts or transactions you didn't make",
          'Include the date and the amount',
        ),
        EvidenceItem(
          "Save messages about changes you didn't request",
          'Such as new log-ins or password resets',
        ),
        EvidenceItem(
          'Note where your details may have been shared',
          'For example a form or a message',
        ),
        EvidenceItem(
          'List the accounts that may be affected',
          'Banks, e-wallets and social media',
        ),
      ],
    ),
    GuideCategory(
      name: 'Other (Specify)',
      label: 'Other (Specify)',
      recommended: [pnpAcg, cicc],
      evidence: const [
        EvidenceItem(
          'Screenshot the messages or posts involved',
          'Include the sender and the date',
        ),
        EvidenceItem(
          'Save the receipt of any money you sent',
          'Shows amount, date, time and reference no.',
        ),
        EvidenceItem(
          'Note the names, numbers or links involved',
          'Copy them exactly as shown',
        ),
        EvidenceItem(
          'Write down when and where it happened',
          'Date, time and the app or place',
        ),
      ],
    ),
  ];

  /// The authorities of Step 3 for [category]: its two recommended ones
  /// first, then the others in their usual order.
  static List<GuideAuthority> authoritiesFor(GuideCategory category) => [
    ...category.recommended,
    for (final GuideAuthority authority in authorities)
      if (!category.recommended.contains(authority)) authority,
  ];
}
