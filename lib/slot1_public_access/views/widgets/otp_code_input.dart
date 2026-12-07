import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_motion.dart';
import '../../../shared/constants/app_spacing.dart';
import '../../../shared/constants/app_type.dart';

/// How the six boxes look.
enum OtpBoxesLook {
  /// Filled boxes and the next one to fill have a red border.
  normal,

  /// Every box has a red border (Figma 1.4.2).
  error,

  /// Grey boxes that cannot be typed in (Figma 1.4.4).
  expired,
}

/// Six boxes for a 6-digit code (Figma "Code input").
///
/// One hidden text field takes the typing, so paste, one-time code autofill
/// and deleting work as in any field. The boxes share the width of the screen
/// up to 52 px each, so they fit small phones and do not stretch on tablets.
class OtpCodeInput extends StatelessWidget {
  const OtpCodeInput({
    super.key,
    required this.controller,
    this.focusNode,
    this.look = OtpBoxesLook.normal,
    this.enabled = true,
    this.onSubmitted,
  });

  static const int length = 6;

  final TextEditingController controller;
  final FocusNode? focusNode;
  final OtpBoxesLook look;
  final bool enabled;

  /// Called when the keyboard's Done key is pressed.
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Stack(
        alignment: Alignment.center,
        children: [
          ListenableBuilder(
            listenable: controller,
            builder: (context, _) => Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: AppSpacing.xs,
              children: [
                for (int index = 0; index < length; index++)
                  Flexible(child: _box(controller.text, index)),
              ],
            ),
          ),
          Positioned.fill(
            child: Semantics(
              label: 'Verification code',
              child: Opacity(
                opacity: 0,
                child: TextField(
                  controller: controller,
                  focusNode: focusNode,
                  enabled: enabled,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(length),
                  ],
                  onSubmitted: onSubmitted,
                  showCursor: false,
                  enableInteractiveSelection: false,
                  decoration: const InputDecoration.collapsed(hintText: ''),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _box(String code, int index) {
    final String digit = index < code.length ? code[index] : '';
    final bool isExpired = look == OtpBoxesLook.expired;
    final bool isRed =
        look == OtpBoxesLook.error ||
        (look == OtpBoxesLook.normal && index <= code.length);

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 52),
      child: AspectRatio(
        aspectRatio: 52 / 60,
        child: AnimatedContainer(
          duration: AppMotion.fast,
          curve: AppMotion.curve,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isExpired ? AppColors.softGrey : AppColors.pureWhite,
            borderRadius: BorderRadius.circular(AppRadii.md),
            border: Border.all(
              color: isRed ? AppColors.burgundy : AppColors.softGrey,
              width: AppStroke.thick,
            ),
          ),
          child: ExcludeSemantics(
            child: AnimatedSwitcher(
              duration: AppMotion.fast,
              transitionBuilder: (child, animation) => ScaleTransition(
                scale: Tween<double>(begin: 0.6, end: 1).animate(animation),
                child: FadeTransition(opacity: animation, child: child),
              ),
              child: Text(
                digit,
                key: ValueKey<String>('$index$digit'),
                textScaler: TextScaler.noScaling,
                style: AppType.codeDigit.copyWith(
                  color: isExpired ? AppColors.textMuted : AppColors.textDark,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
