/// Something iTracePH helps people do.
class AboutFeature {
  const AboutFeature({
    required this.title,
    required this.description,
    required this.iconPath,
  });

  final String title;
  final String description;
  final String iconPath;
}

/// A type of person who uses iTracePH.
class AboutRole {
  const AboutRole({required this.name, required this.description});

  final String name;
  final String description;
}

// Fixed text from Figma.

const List<AboutFeature> aboutFeatures = [
  AboutFeature(
    title: 'Report safely',
    description: 'Submit incident details and evidence, even anonymously.',
    iconPath: 'assets/icons/tip_upload.png',
  ),
  AboutFeature(
    title: 'Track progress',
    description: 'Follow Submitted, Under review, and Resolved updates.',
    iconPath: 'assets/icons/tip_clock.png',
  ),
  AboutFeature(
    title: 'Connect cases',
    description: 'Related incidents are linked for investigators.',
    iconPath: 'assets/icons/link.png',
  ),
];

const List<AboutRole> aboutRoles = [
  AboutRole(
    name: 'Reporting User',
    description: 'Reports and tracks incidents',
  ),
  AboutRole(
    name: 'Authorized Personnel',
    description: 'Reviews and manages reports',
  ),
];
