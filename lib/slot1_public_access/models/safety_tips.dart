import 'package:flutter/material.dart';

import 'safety_tip.dart';

/// The safety tips shown to the public. Fixed text from Figma 1.6.2; the
/// icons are the closest Material icons to the Figma ones.
const List<SafetyTip> safetyTips = [
  SafetyTip(
    title: 'Verify suspicious transactions',
    description:
        'Confirm the recipient and amount with your bank or e-wallet first.',
    icon: Icons.check_rounded,
  ),
  SafetyTip(
    title: 'Protect your info and OTPs',
    description: 'Never share your OTP, PIN, or password with anyone.',
    icon: Icons.warning_amber_rounded,
  ),
  SafetyTip(
    title: 'Check links before opening',
    description:
        'Watch for lookalike links and spoofed numbers before you tap.',
    icon: Icons.description_outlined,
  ),
  SafetyTip(
    title: 'Keep your evidence',
    description: 'Save chats, receipts, reference numbers, and profiles.',
    icon: Icons.file_upload_outlined,
  ),
  SafetyTip(
    title: 'Use official channels',
    description: 'Call only the hotline on your card or in the official app.',
    icon: Icons.schedule_rounded,
  ),
];
