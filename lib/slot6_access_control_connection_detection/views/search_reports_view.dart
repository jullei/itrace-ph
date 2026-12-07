import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_constants.dart';
import '../../shared/constants/app_text_styles.dart';
import '../../shared/constants/personnel_sizes.dart';
import '../../shared/constants/personnel_text_styles.dart';
import '../../shared/widgets/personnel_content_width.dart';
import '../../shared/widgets/personnel_top_bar.dart';
import '../../slot5_incident_management/views/widgets/action_button.dart';
import '../../slot5_incident_management/views/widgets/action_error_banner.dart';
import '../../slot5_incident_management/views/widgets/shadow_card.dart';
import '../controllers/search_reports_controller.dart';
import '../models/search_result.dart';

/// Search Reports: Verified and Resolved reports in every city.
///
/// There is no Figma for this screen, so it reuses the Slot 6 cards, buttons
/// and search-field style. Another city's report shows no title: the server
/// sends only what the Limited Report View allows.
class SearchReportsView extends StatefulWidget {
  const SearchReportsView({super.key, this.controller});

  /// For tests. The screen makes its own when null.
  final SearchReportsController? controller;

  @override
  State<SearchReportsView> createState() => _SearchReportsViewState();
}

class _SearchReportsViewState extends State<SearchReportsView> {
  SearchReportsController? _controller;
  final TextEditingController _text = TextEditingController();

  SearchReportsController get controller => _controller!;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller ??=
        widget.controller ?? SearchReportsController(Navigator.of(context));
  }

  @override
  void dispose() {
    _text.dispose();
    if (widget.controller == null) _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final OutlineInputBorder border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(PersonnelSizes.controlRadius),
      borderSide: const BorderSide(color: AppColors.textMuted, width: 1.2),
    );
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppConstants.personnelPadding,
            8,
            AppConstants.personnelPadding,
            16,
          ),
          child: PersonnelContentWidth(
            child: ListenableBuilder(
              listenable: controller,
              builder: (context, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: PersonnelSizes.space12,
                children: [
                  PersonnelTopBar(
                    title: 'Search Reports',
                    onBack: controller.goBack,
                  ),
                  Text(
                    'Verified and Resolved reports in all cities. Reports of '
                    'other cities show limited details, never the reporter.',
                    style: AppTextStyles.meta.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                  Semantics(
                    label: 'Search reports',
                    child: TextField(
                      controller: _text,
                      onChanged: controller.search,
                      textInputAction: TextInputAction.search,
                      style: AppTextStyles.description.copyWith(
                        color: AppColors.textDark,
                      ),
                      decoration: InputDecoration(
                        hintText: controller.field.hint,
                        hintStyle: PersonnelTextStyles.meta.copyWith(
                          color: AppColors.textMuted,
                        ),
                        prefixIcon: const Icon(Icons.search_rounded),
                        filled: true,
                        fillColor: AppColors.pureWhite,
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
                  // No check mark, so the selected chip is not wider than
                  // the others. Equal gaps in both directions keep the rows
                  // lined up on the left edge.
                  Wrap(
                    spacing: PersonnelSizes.space8,
                    runSpacing: PersonnelSizes.space8,
                    children: [
                      for (final SearchField f in SearchField.values)
                        ChoiceChip(
                          label: Text(f.label),
                          selected: controller.field == f,
                          showCheckmark: false,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          onSelected: (_) => controller.setField(f),
                        ),
                    ],
                  ),
                  Text(
                    controller.field.help,
                    style: AppTextStyles.meta.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                  if (controller.error != null)
                    ActionErrorBanner(message: controller.error!),
                  if (controller.isLoading)
                    const Center(child: CircularProgressIndicator())
                  else if (controller.hasSearched &&
                      controller.error == null &&
                      controller.results.isEmpty)
                    Text(
                      'No reports found.',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.meta.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  if (!controller.isLoading)
                    for (final SearchResult r in controller.results)
                      _ResultCard(
                        result: r,
                        onOpen: () => controller.openReport(r),
                      ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.result, required this.onOpen});

  final SearchResult result;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return ShadowCard(
      padding: PersonnelSizes.space12,
      radius: PersonnelSizes.cardRadius,
      border: const BorderSide(color: AppColors.softGrey),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            result.reference,
            style: PersonnelTextStyles.cardTitle.copyWith(
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: PersonnelSizes.space4),
          Text(
            [
              result.title ?? result.category,
              result.city,
              result.dateLabel,
              result.statusLabel,
            ].where((s) => s.isNotEmpty).join(' · '),
            style: PersonnelTextStyles.meta.copyWith(
              color: AppColors.textMuted,
            ),
          ),
          if (result.matched != null) ...[
            const SizedBox(height: PersonnelSizes.space4),
            Text(
              'Matched on ${result.matched}',
              style: PersonnelTextStyles.meta.copyWith(
                color: AppColors.burgundy,
              ),
            ),
          ],
          const SizedBox(height: PersonnelSizes.space12),
          ActionButton(
            label: result.isSameCity ? 'Open report' : 'View limited details',
            kind: ActionKind.secondary,
            onTap: onOpen,
          ),
        ],
      ),
    );
  }
}
