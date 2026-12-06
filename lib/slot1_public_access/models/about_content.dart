import 'package:flutter/material.dart';

/// Something iTracePH helps people do.
class AboutFeature {
  const AboutFeature({
    required this.title,
    required this.description,
    required this.icon,
  });

  final String title;
  final String description;
  final IconData icon;
}

// Fixed text from Figma 1.6.3.

const String aboutIntro =
    'A safe place to report online scams, track report status, and help '
    'Authorized Officers link related cases.';

const List<AboutFeature> aboutFeatures = [
  AboutFeature(
    title: 'Report safely',
    description: 'Submit incident details, e-wallet details, and evidence.',
    icon: Icons.file_upload_outlined,
  ),
  AboutFeature(
    title: 'Track progress',
    description:
        'Follow Submitted, Under Review, Needs More Information, Verified, '
        'and Resolved.',
    icon: Icons.schedule_rounded,
  ),
  AboutFeature(
    title: 'Connect cases',
    description: 'Related incidents are linked for Authorized Officers.',
    icon: Icons.link_rounded,
  ),
];
