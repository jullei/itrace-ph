import 'safety_tip.dart';

/// The safety tips shown to the public. Fixed text from Figma.
const List<SafetyTip> safetyTips = [
  SafetyTip(
    title: 'Verify before you pay',
    description: 'Check the seller, page, and reviews before sending money.',
    iconPath: 'assets/icons/tip_check.png',
    // Figma exports this icon together with its background.
    iconSize: 37.98,
  ),
  SafetyTip(
    title: 'Never share your OTP',
    description: 'No bank, e-wallet, or agency will ask for your code.',
    iconPath: 'assets/icons/alert.png',
  ),
  SafetyTip(
    title: 'Check links and numbers',
    description: 'Watch out for lookalike links and spoofed numbers.',
    iconPath: 'assets/icons/tip_document.png',
  ),
  SafetyTip(
    title: 'Keep your evidence',
    description: 'Save chats, receipts, reference numbers, and profiles.',
    iconPath: 'assets/icons/tip_upload.png',
  ),
  SafetyTip(
    title: 'Use official channels',
    description: 'Contact hotlines listed on your card or official app.',
    iconPath: 'assets/icons/tip_clock.png',
  ),
];
