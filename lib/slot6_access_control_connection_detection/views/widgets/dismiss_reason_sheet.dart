import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import '../../../shared/constants/personnel_sizes.dart';
import '../../../shared/constants/personnel_text_styles.dart';
import '../../../shared/widgets/demo_note.dart';
import '../../../slot5_incident_management/views/widgets/action_button.dart';
import '../../../slot5_incident_management/views/widgets/personnel_sheet.dart';
import '../../controllers/compare_reports_controller.dart';
import '../../services/slot6_live.dart';
import 'whole_words_text.dart';

/// Figma 6.4 Dismiss Link: asks why a suggestion is not related.
///
/// Figma says the reason is saved to the audit trail. Nothing is saved, so
/// the sheet says so instead.
class DismissReasonSheet extends StatefulWidget {
  const DismissReasonSheet({super.key});

  /// Figma: 18 px bold.
  static const TextStyle titleStyle = TextStyle(
    fontFamily: AppTextStyles.fontFamily,
    fontSize: 18,
    fontWeight: FontWeight.w700,
    height: 22 / 18,
    letterSpacing: 0,
  );

  /// Completes with the trimmed reason, or null if the sheet was cancelled
  /// or closed.
  static Future<String?> show(BuildContext context) =>
      PersonnelSheet.show<String>(context, const DismissReasonSheet());

  @override
  State<DismissReasonSheet> createState() => _DismissReasonSheetState();
}

class _DismissReasonSheetState extends State<DismissReasonSheet> {
  final TextEditingController _reason = TextEditingController();
  bool _isClosing = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _confirm() {
    final String reason = _reason.text.trim();
    if (_isClosing || !CompareReportsController.isValidReason(reason)) return;
    _isClosing = true;
    Navigator.of(context).pop(reason);
  }

  void _cancel() {
    if (_isClosing) return;
    _isClosing = true;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final OutlineInputBorder border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(PersonnelSizes.controlRadius),
      borderSide: const BorderSide(color: AppColors.textMuted, width: 1.2),
    );

    // Lifted above the keyboard, so the field and buttons stay visible.
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: PersonnelSheet(
        children: [
          // With very large text, "suggestion" alone is wider than the
          // sheet: it shrinks just enough to stay whole.
          WholeWordsText(
            'Dismiss this suggestion',
            style: DismissReasonSheet.titleStyle.copyWith(
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: PersonnelSizes.space16),
          ExcludeSemantics(
            child: Text(
              'Reason (required)',
              style: PersonnelTextStyles.pill.copyWith(
                color: AppColors.textDark,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: PersonnelSizes.space8),
          Semantics(
            label: 'Reason (required)',
            child: TextField(
              controller: _reason,
              minLines: 3,
              maxLines: 6,
              keyboardType: TextInputType.multiline,
              textCapitalization: TextCapitalization.sentences,
              style: AppTextStyles.description.copyWith(
                color: AppColors.textDark,
              ),
              decoration: InputDecoration(
                hintText:
                    'Example: Same account name, but a different person and '
                    'a different scam type.',
                // Room for the whole example, even with very large text.
                hintMaxLines: 12,
                hintStyle: PersonnelTextStyles.meta.copyWith(
                  color: AppColors.textMuted,
                ),
                filled: true,
                fillColor: AppColors.pureWhite,
                contentPadding: const EdgeInsets.all(PersonnelSizes.space12),
                border: border,
                enabledBorder: border,
                focusedBorder: border.copyWith(
                  borderSide: const BorderSide(
                    color: AppColors.burgundy,
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: PersonnelSizes.space12),
          if (!slot6IsLive) ...[
            const DemoNote(message: 'Demo only. Your reason is not saved.'),
            const SizedBox(height: PersonnelSizes.space12),
          ],
          // Enabled only once a reason is typed.
          ListenableBuilder(
            listenable: _reason,
            builder: (context, _) => ActionButton(
              label: 'Dismiss and record reason',
              kind: ActionKind.primary,
              onTap: CompareReportsController.isValidReason(_reason.text)
                  ? _confirm
                  : null,
            ),
          ),
          const SizedBox(height: PersonnelSizes.space8),
          ActionButton(label: 'Cancel', kind: ActionKind.quiet, onTap: _cancel),
        ],
      ),
    );
  }
}
