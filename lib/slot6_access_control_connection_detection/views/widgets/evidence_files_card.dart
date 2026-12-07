import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import '../../../shared/constants/personnel_sizes.dart';
import '../../../shared/constants/personnel_text_styles.dart';
import '../../../slot5_incident_management/views/widgets/shadow_card.dart';
import '../../../slot5_incident_management/views/widgets/small_button.dart';
import '../../models/evidence_item.dart';
import '../../models/evidence_record.dart';
import '../../services/slot6_live.dart';
import 'card_label.dart';
import 'whole_words_text.dart';

/// Figma 6.10's evidence files, each with an Open button.
///
/// Figma says the files are encrypted at rest. These are sample files, so
/// the heading and details say so instead.
class EvidenceFilesCard extends StatelessWidget {
  const EvidenceFilesCard({
    super.key,
    required this.files,
    required this.onOpen,
  });

  final List<EvidenceRecord> files;
  final ValueChanged<EvidenceRecord> onOpen;

  @override
  Widget build(BuildContext context) {
    return ShadowCard(
      padding: PersonnelSizes.cardPadding,
      radius: PersonnelSizes.cardRadius,
      border: const BorderSide(color: AppColors.softGrey),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // "Sample files" is Figma's note for its sample data, so live
          // files show only the heading.
          const CardLabel(
            slot6IsLive ? 'Evidence files' : 'Evidence files · Sample files',
          ),
          if (files.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: PersonnelSizes.space8),
              child: Text(
                'No files attached.',
                style: PersonnelTextStyles.meta.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ),
          for (int i = 0; i < files.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: AppColors.softGrey),
            _FileRow(
              file: files[i],
              // Figma fills the first Open button only.
              isFilled: i == 0,
              onOpen: () => onOpen(files[i]),
            ),
          ],
        ],
      ),
    );
  }
}

class _FileRow extends StatelessWidget {
  const _FileRow({
    required this.file,
    required this.isFilled,
    required this.onOpen,
  });

  final EvidenceRecord file;
  final bool isFilled;
  final VoidCallback onOpen;

  static const double _tile = 40;

  /// Below this, the Open button goes under the file's name.
  static const double _minTextWidth = 140;

  @override
  Widget build(BuildContext context) {
    final bool isImage = file.kind == EvidenceKind.image;

    final Widget tile = Container(
      width: _tile,
      height: _tile,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.paleBlush,
        borderRadius: BorderRadius.circular(10),
      ),
      // Figma: Burgundy picture and document glyphs.
      child: Image.asset(
        isImage ? 'assets/icons/image.png' : 'assets/icons/tip_document.png',
        width: isImage ? 18 : 20,
        height: isImage ? 16.5 : 20,
        fit: BoxFit.contain,
        color: AppColors.burgundy,
        excludeFromSemantics: true,
      ),
    );

    final Widget text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WholeWordsText(
          file.fileName,
          style: PersonnelTextStyles.action.copyWith(
            color: AppColors.textDark,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          file.details,
          style: PersonnelTextStyles.meta.copyWith(color: AppColors.textMuted),
        ),
      ],
    );

    // Read as "Open screenshot-1.png". The tap action is kept here, as
    // excludeSemantics drops the button's own.
    final Widget open = Semantics(
      button: true,
      label: 'Open ${file.fileName}',
      onTap: onOpen,
      excludeSemantics: true,
      child: isFilled
          ? SmallButton(label: 'Open', onTap: onOpen)
          : SmallButton.outlined(label: 'Open', onTap: onOpen),
    );

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: '${file.fileName}, ${file.details}',
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: PersonnelSizes.space8),
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Room for the name beside the tile and the Open button.
            final double buttonWidth = _buttonWidth(context);
            final double room =
                constraints.maxWidth -
                _tile -
                PersonnelSizes.space12 * 2 -
                buttonWidth;
            final Widget head = Row(
              children: [
                tile,
                const SizedBox(width: PersonnelSizes.space12),
                Expanded(child: ExcludeSemantics(child: text)),
              ],
            );
            if (room >= _minTextWidth) {
              return Row(
                children: [
                  Expanded(child: head),
                  const SizedBox(width: PersonnelSizes.space12),
                  open,
                ],
              );
            }
            // With very large text, Open goes under the name.
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: PersonnelSizes.space8,
              children: [head, open],
            );
          },
        ),
      ),
    );
  }

  double _buttonWidth(BuildContext context) {
    // SmallButton: its label style, plus 16 on each side.
    final TextPainter painter = TextPainter(
      text: const TextSpan(text: 'Open', style: AppTextStyles.fileName),
      textScaler: MediaQuery.textScalerOf(context),
      textDirection: TextDirection.ltr,
    )..layout();
    final double width = painter.width + 2 * PersonnelSizes.space16;
    painter.dispose();
    return width;
  }
}
