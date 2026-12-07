import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_constants.dart';
import '../../shared/constants/app_text_styles.dart';
import '../../shared/constants/personnel_sizes.dart';
import '../../shared/constants/personnel_text_styles.dart';
import '../../shared/widgets/personnel_content_width.dart';
import '../../shared/widgets/personnel_top_bar.dart';
import '../../slot5_incident_management/views/widgets/action_button.dart';
import '../controllers/access_denied_controller.dart';
import '../services/slot6_live.dart';
import 'widgets/whole_words_text.dart';

/// Figma 6.11 Access Denied, reached only by its route.
///
/// As in Figma there is no bottom navigation. Figma says the attempt was
/// recorded in the audit trail; nothing is recorded, so the note says so.
class AccessDeniedView extends StatefulWidget {
  const AccessDeniedView({super.key});

  /// Live, the server writes every refused attempt to the audit trail.
  static String get noteTitle => slot6IsLive
      ? 'This attempt was recorded.'
      : 'Demo only. This attempt was not recorded.';
  static const String noteBody =
      'If this is a mistake, contact your administrator.';

  @override
  State<AccessDeniedView> createState() => _AccessDeniedViewState();
}

class _AccessDeniedViewState extends State<AccessDeniedView> {
  late final AccessDeniedController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AccessDeniedController(
      Navigator.of(context),
      () => ModalRoute.of(context)?.isFirst ?? false,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Figma: the note and button are 24 px narrower on each side than the
  /// page. With very large text that room goes to the words instead.
  double _inset(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(1) > 1.5
      ? 0
      : PersonnelSizes.space24;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppConstants.personnelPadding,
            8,
            AppConstants.personnelPadding,
            24,
          ),
          child: PersonnelContentWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PersonnelTopBar(
                  title: 'Report Details',
                  onBack: _controller.goBack,
                ),
                const SizedBox(height: 70),
                // Figma: a 96 px Pale Blush circle with a Burgundy lock.
                Center(
                  child: Container(
                    width: 96,
                    height: 96,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: AppColors.paleBlush,
                      shape: BoxShape.circle,
                    ),
                    child: Image.asset(
                      'assets/icons/lock.png',
                      width: 32,
                      height: 32,
                      fit: BoxFit.contain,
                      color: AppColors.burgundy,
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
                const SizedBox(height: PersonnelSizes.space24),
                Semantics(
                  header: true,
                  child: Center(
                    child: WholeWordsText(
                      'Access denied',
                      style: AppTextStyles.title.copyWith(
                        fontSize: 22,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: PersonnelSizes.space8),
                Text(
                  'Your account is not authorized to view this report or its '
                  'evidence.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.description.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: PersonnelSizes.space24),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: _inset(context)),
                  child: Container(
                    padding: const EdgeInsets.all(PersonnelSizes.space16),
                    decoration: BoxDecoration(
                      color: AppColors.cream,
                      borderRadius: BorderRadius.circular(
                        PersonnelSizes.cardRadius,
                      ),
                      border: Border.all(color: AppColors.softGrey),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        WholeWordsText(
                          AccessDeniedView.noteTitle,
                          style: PersonnelTextStyles.action.copyWith(
                            color: AppColors.textDark,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: PersonnelSizes.space4),
                        WholeWordsText(
                          AccessDeniedView.noteBody,
                          style: PersonnelTextStyles.meta.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: PersonnelSizes.space24 + 8),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: _inset(context)),
                  child: ActionButton(
                    label: 'Back to Home',
                    kind: ActionKind.primary,
                    onTap: _controller.goHome,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
