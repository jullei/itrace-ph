import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import 'dashed_border.dart';
import 'shadow_card.dart';
import 'small_button.dart';

/// Card for writing an internal note. Read-only.
class NoteComposer extends StatelessWidget {
  const NoteComposer({super.key});

  @override
  Widget build(BuildContext context) {
    return DashedBorder(
      color: AppColors.burgundy,
      radius: 16,
      child: ShadowCard(
        // Figma padding 12 + border 1.
        padding: 13,
        color: AppColors.cream,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Image.asset(
                  'assets/icons/lock.png',
                  width: 12,
                  height: 12,
                  excludeFromSemantics: true,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Internal – Authorized Personnel Only',
                    style: AppTextStyles.navLabel.copyWith(
                      color: AppColors.burgundy,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Not visible to the reporting user.',
              style: AppTextStyles.meta.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: 8),
            const _ReadOnlyBox(),
            const SizedBox(height: 10),
            const Align(
              alignment: Alignment.centerLeft,
              // Disabled: nothing can be saved.
              child: SmallButton(label: 'Add Note', onTap: null),
            ),
          ],
        ),
      ),
    );
  }
}

/// Looks like Figma's text box, but is not a text field.
class _ReadOnlyBox extends StatelessWidget {
  const _ReadOnlyBox();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Write a management note, read-only',
      excludeSemantics: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: 76),
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: AppColors.pureWhite,
          border: Border.all(color: AppColors.softGrey, width: 1.5),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          'Write a management note',
          style: AppTextStyles.searchInput.copyWith(color: AppColors.textMuted),
        ),
      ),
    );
  }
}
