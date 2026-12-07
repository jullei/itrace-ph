import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/personnel_sizes.dart';
import '../../../shared/constants/personnel_text_styles.dart';
import '../../../slot5_incident_management/views/widgets/dashed_border.dart';
import '../../../slot5_incident_management/views/widgets/shadow_card.dart';
import '../../models/evidence_item.dart';
import '../../services/slot6_live.dart';
import 'card_label.dart';
import 'whole_words_text.dart';

/// Figma 6.7's evidence: a large preview and one chip per file.
///
/// Figma says the files are decrypted for this session. These are sample
/// files with no content, so the heading and footer say so.
class EvidenceViewerCard extends StatelessWidget {
  const EvidenceViewerCard({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.filesLabel,
    required this.onSelect,
    required this.onOpen,
  });

  final List<EvidenceItem> items;
  final int selectedIndex;

  /// For example "3 files".
  final String filesLabel;
  final ValueChanged<int> onSelect;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final EvidenceItem selected = items[selectedIndex];

    return ShadowCard(
      padding: PersonnelSizes.cardPadding,
      radius: PersonnelSizes.cardRadius,
      border: const BorderSide(color: AppColors.softGrey),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // "Sample files" is Figma's note for its sample data.
          const CardLabel(
            slot6IsLive ? 'Evidence' : 'Evidence · Sample files',
          ),
          const SizedBox(height: PersonnelSizes.space8),
          _Preview(item: selected, onOpen: onOpen),
          const SizedBox(height: PersonnelSizes.space8),
          _Chips(
            items: items,
            selectedIndex: selectedIndex,
            onSelect: onSelect,
          ),
          const SizedBox(height: PersonnelSizes.space8),
          Text(
            '$filesLabel · sample previews only',
            style: PersonnelTextStyles.meta.copyWith(
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

/// The selected file, large. Tapping it opens it full size.
class _Preview extends StatelessWidget {
  const _Preview({required this.item, required this.onOpen});

  final EvidenceItem item;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final bool isImage = item.kind == EvidenceKind.image;
    final BorderRadius radius = BorderRadius.circular(
      PersonnelSizes.controlRadius,
    );

    return Semantics(
      button: true,
      label: '${item.fileName}. Tap to open full size',
      // Kept here: excludeSemantics drops the InkWell's own tap action.
      onTap: onOpen,
      excludeSemantics: true,
      child: DashedBorder(
        color: AppColors.textMuted,
        radius: PersonnelSizes.controlRadius,
        child: Material(
          color: AppColors.softGrey,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onOpen,
            child: ConstrainedBox(
              // Figma: 141 tall.
              constraints: const BoxConstraints(minHeight: 140),
              child: Padding(
                padding: const EdgeInsets.all(PersonnelSizes.space16),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Figma's picture glyph for images; the existing
                    // document icon for PDFs. Both are 22 tall at their
                    // own size and tinted Text Muted.
                    Image.asset(
                      isImage
                          ? 'assets/icons/image.png'
                          : 'assets/icons/tip_document.png',
                      width: isImage ? 24 : 22,
                      height: 22,
                      fit: BoxFit.contain,
                      color: AppColors.textMuted,
                      excludeFromSemantics: true,
                    ),
                    const SizedBox(height: PersonnelSizes.space12),
                    WholeWordsText(
                      item.fileName,
                      style: PersonnelTextStyles.pill.copyWith(
                        color: AppColors.textDark,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: PersonnelSizes.space2),
                    Text(
                      'Tap to open full size',
                      textAlign: TextAlign.center,
                      style: PersonnelTextStyles.meta.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One chip per file, side by side when they fit, else one per row.
class _Chips extends StatelessWidget {
  const _Chips({
    required this.items,
    required this.selectedIndex,
    required this.onSelect,
  });

  final List<EvidenceItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  static const double _gap = PersonnelSizes.space8;
  static const double _padding = PersonnelSizes.space8;

  static final TextStyle _style = PersonnelTextStyles.pill;

  bool _fitsInRow(BuildContext context, double width) {
    final double room =
        (width - _gap * (items.length - 1)) / items.length - 2 * _padding - 3;
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    for (final item in items) {
      final TextPainter painter = TextPainter(
        text: TextSpan(
          text: item.shortLabel,
          style: _style.copyWith(fontWeight: FontWeight.w700),
        ),
        textScaler: scaler,
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();
      final double width = painter.width;
      painter.dispose();
      if (width > room) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> chips = [
      for (int i = 0; i < items.length; i++)
        _Chip(
          item: items[i],
          isSelected: i == selectedIndex,
          onTap: () => onSelect(i),
        ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (!_fitsInRow(context, constraints.maxWidth)) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: _gap,
            children: chips,
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: _gap,
            children: [for (final chip in chips) Expanded(child: chip)],
          ),
        );
      },
    );
  }
}

/// Figma: the selected chip is Pale Blush with a Burgundy border.
class _Chip extends StatelessWidget {
  const _Chip({
    required this.item,
    required this.isSelected,
    required this.onTap,
  });

  final EvidenceItem item;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(
      PersonnelSizes.controlRadius,
    );

    return Semantics(
      button: true,
      selected: isSelected,
      inMutuallyExclusiveGroup: true,
      label: 'Show ${item.fileName}',
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: isSelected ? AppColors.paleBlush : AppColors.pureWhite,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: isSelected ? AppColors.burgundy : AppColors.softGrey,
            width: 1.4,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            // Figma: 45 tall, so also a 44 px tap target.
            constraints: const BoxConstraints(minHeight: 45),
            child: Padding(
              padding: const EdgeInsets.all(_Chips._padding),
              child: Center(
                child: Text(
                  item.shortLabel,
                  textAlign: TextAlign.center,
                  style: _Chips._style.copyWith(
                    color: isSelected ? AppColors.burgundy : AppColors.textDark,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
