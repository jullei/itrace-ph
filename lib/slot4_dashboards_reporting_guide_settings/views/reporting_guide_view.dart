import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_spacing.dart';
import '../../shared/constants/app_type.dart';
import '../../shared/widgets/reporting_bottom_nav.dart';
import '../../slot1_public_access/views/widgets/auth_page.dart';
import '../controllers/reporting_guide_controller.dart';
import '../models/guide_content.dart';
import '../models/incident_category_icon.dart';
import '../services/link_opener.dart';
import 'widgets/dashboard_parts.dart';
import 'widgets/guide_parts.dart';
import 'widgets/slot4_colors.dart';
import 'widgets/slot4_page.dart';

/// Figma 4.5–4.12 Reporting Guide (Final Paper 2.3.4.2 and 5.3): choose an
/// incident type, then four steps. The guide's Back goes to the previous
/// screen; nothing is saved or sent.
class ReportingGuideView extends StatefulWidget {
  const ReportingGuideView({super.key, this.openLink});

  /// Replaces how links open outside the app, for tests.
  final LinkOpener? openLink;

  @override
  State<ReportingGuideView> createState() => _ReportingGuideViewState();
}

class _ReportingGuideViewState extends State<ReportingGuideView> {
  late final ReportingGuideController _controller;

  static const List<IconData> _stepIcons = [
    Icons.photo_camera_outlined,
    Icons.account_balance_outlined,
    Icons.location_on_outlined,
    Icons.upload_file_outlined,
  ];

  @override
  void initState() {
    super.initState();
    _controller = ReportingGuideController(
      Navigator.of(context),
      openLink: widget.openLink,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final GuideStage stage = _controller.stage;
        return PopScope(
          // Back leaves the guide only from its first screen.
          canPop: stage == GuideStage.start,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _controller.back();
          },
          child: Slot4Page(
            title: 'Reporting Guide',
            onBack: _controller.backFromTopBar,
            railTab: ReportingTab.guide,
            onRailTab: _controller.selectTab,
            wideMaxWidth: 900,
            wideButtonsAlignment: Alignment.center,
            gap: AppSpacing.md,
            bottomNavigationBar: stage == GuideStage.start
                ? ReportingBottomNav(
                    selectedTab: ReportingTab.guide,
                    onSelected: _controller.selectTab,
                  )
                : null,
            bottomBar: _footer(stage),
            children: [
              KeyedSubtree(
                key: ValueKey<GuideStage>(stage),
                child: Entrance(child: _body(stage)),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _body(GuideStage stage) => switch (stage) {
    GuideStage.start => _start(),
    GuideStage.chooseType => _chooseType(),
    GuideStage.secureEvidence => _secureEvidence(),
    GuideStage.contactBank => _contactBank(),
    GuideStage.whereToReport => _whereToReport(),
    GuideStage.fileReport => _fileReport(),
  };

  /// The buttons fixed at the bottom of each screen.
  Widget? _footer(GuideStage stage) => switch (stage) {
    GuideStage.start => FilledButton(
      onPressed: _controller.startGuide,
      child: const Text('Start the guide'),
    ),
    GuideStage.chooseType => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!_controller.canContinue) ...[
          Text(
            'Choose one type to continue',
            textAlign: TextAlign.center,
            style: AppType.caption.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
        FilledButton(
          onPressed: _controller.canContinue
              ? _controller.continueToSteps
              : null,
          child: const Text('Continue'),
        ),
      ],
    ),
    GuideStage.fileReport => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: _controller.startReport,
          icon: const Icon(Icons.note_add_outlined, size: 18),
          label: const Text('Start a Report'),
        ),
        const SizedBox(height: AppSpacing.xs),
        TextButton(
          onPressed: _controller.backToDashboard,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.burgundy,
            textStyle: AppType.bodyStrong,
            minimumSize: const Size.fromHeight(44),
          ),
          child: const Text('Back to Dashboard'),
        ),
      ],
    ),
    _ => Row(
      spacing: AppSpacing.sm,
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: _controller.back,
            child: const Text('Back'),
          ),
        ),
        Expanded(
          child: FilledButton(
            onPressed: _controller.next,
            child: const Text('Next step'),
          ),
        ),
      ],
    ),
  };

  // ---------------------------------------------------------------- 4.5

  Widget _start() {
    final bool wide = Slot4Breakpoints.isWide(context);
    const Widget tipIcon = CircleIcon(
      Icons.lightbulb_outline_rounded,
      size: 32,
      background: AppColors.pureWhite,
      color: AppColors.warningText,
    );
    final Widget tipText = Text(
      'Not sure where to start? Follow 4 steps to know what to '
      'prepare and where to report your incident.',
      style: AppType.caption.copyWith(color: AppColors.warningText),
    );
    final Widget tip = Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(AppRadii.lg),
      ),
      // Wide windows: the icon beside the text, so the tip stays one line.
      child: wide
          ? Row(
              children: [
                tipIcon,
                const SizedBox(width: 12),
                Expanded(child: tipText),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [tipIcon, const SizedBox(height: 10), tipText],
            ),
    );
    final List<Widget> steps = [
      const Slot4SectionTitle('The 4 steps'),
      const SizedBox(height: AppSpacing.sm),
      for (int i = 0; i < GuideContent.steps.length; i++)
        _StepRow(
          number: i + 1,
          title: GuideContent.steps[i],
          icon: _stepIcons[i],
          isLast: i == GuideContent.steps.length - 1,
        ),
    ];
    const Widget note = GuideNote(
      kind: GuideNoteKind.info,
      message:
          'This guide is for information only. Following it does not '
          'file a report with iTracePH or any agency.',
    );

    if (!wide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          tip,
          const SizedBox(height: 22),
          ...steps,
          const SizedBox(height: AppSpacing.md),
          const Slot4SectionTitle('Appropriate authorities'),
          const SizedBox(height: AppSpacing.sm),
          _authorityGrid(),
          const SizedBox(height: AppSpacing.md),
          note,
        ],
      );
    }

    // Wide windows: the steps and the authorities side by side, so the
    // whole start screen fits without a long empty page.
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool sideBySide =
            constraints.maxWidth >= Slot4Breakpoints.twoColumns;
        final List<Widget> authorities = [
          const Slot4SectionTitle('Appropriate authorities'),
          const SizedBox(height: AppSpacing.sm),
          _authorityGrid(oneColumn: sideBySide),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            tip,
            const SizedBox(height: AppSpacing.lg),
            if (sideBySide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: steps,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xl),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: authorities,
                    ),
                  ),
                ],
              )
            else ...[
              ...steps,
              const SizedBox(height: AppSpacing.md),
              ...authorities,
            ],
            const SizedBox(height: AppSpacing.lg),
            note,
          ],
        );
      },
    );
  }

  /// PNP-ACG, NBI, CICC and BSP, two per row (Figma 4.5), or one per row
  /// with the full name on one line ([oneColumn], beside the steps on wide
  /// windows).
  Widget _authorityGrid({bool oneColumn = false}) {
    Widget tile(GuideAuthority authority, IconData icon, String label) {
      return Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: AppColors.pureWhite,
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(color: Slot4Colors.line),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppColors.burgundy),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                oneColumn ? label.replaceAll('\n', ' ') : label,
                semanticsLabel: authority.name,
                style: AppType.caption.copyWith(
                  color: AppColors.textDark,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      );
    }

    Widget pair(Widget left, Widget right) => IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm - 2,
        children: [
          Expanded(child: left),
          Expanded(child: right),
        ],
      ),
    );

    final List<Widget> tiles = [
      tile(
        GuideContent.pnpAcg,
        Icons.shield_outlined,
        'PNP Anti-Cybercrime\nGroup',
      ),
      tile(
        GuideContent.nbi,
        Icons.apartment_outlined,
        'NBI Cybercrime\nDivision',
      ),
      tile(GuideContent.cicc, Icons.call_outlined, 'CICC Hotline 1326'),
      tile(
        GuideContent.bsp,
        Icons.account_balance_outlined,
        'Bangko Sentral\nng Pilipinas',
      ),
    ];
    if (oneColumn) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.xs,
        children: tiles,
      );
    }
    return Column(
      spacing: AppSpacing.xs,
      children: [pair(tiles[0], tiles[1]), pair(tiles[2], tiles[3])],
    );
  }

  // ----------------------------------------------------------- 4.6, 4.7

  Widget _chooseType() {
    final List<GuideCategory> categories = GuideContent.categories;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            'What happened?',
            style: AppType.headline.copyWith(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          "Choose the incident type. It's the same list as the report form, "
          'so we can show the right steps for you.',
          style: AppType.small.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: AppSpacing.md),
        // Two per row on phones; three on wide windows.
        LayoutBuilder(
          builder: (context, constraints) {
            final int perRow = constraints.maxWidth >= 680 ? 3 : 2;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.xs,
              children: [
                for (int i = 0; i < categories.length; i += perRow)
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpacing.sm - 2,
                      children: [
                        for (int j = i; j < i + perRow; j++)
                          Expanded(
                            child: j < categories.length
                                ? _typeTile(categories[j])
                                : const SizedBox.shrink(),
                          ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _typeTile(GuideCategory category) {
    return GuideTypeTile(
      label: category.label,
      icon: incidentCategoryIcon(category.name),
      selected: _controller.category == category,
      onTap: () => _controller.selectCategory(category),
    );
  }

  /// Progress and the chosen type, at the top of Steps 1 to 3.
  List<Widget> _stepTop(int step) {
    final GuideCategory? category = _controller.category;
    return [
      GuideProgress(step: step),
      const SizedBox(height: AppSpacing.md),
      if (category != null) ...[
        GuideTypeBar(
          icon: incidentCategoryIcon(category.name),
          name: category.name,
          onChange: _controller.changeType,
        ),
        const SizedBox(height: 18),
      ],
    ];
  }

  // ---------------------------------------------------------------- 4.8

  Widget _secureEvidence() {
    final List<EvidenceItem> items =
        _controller.category?.evidence ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ..._stepTop(1),
        const GuideStepHeading(
          icon: Icons.photo_camera_outlined,
          title: 'Secure your evidence',
          text: 'Keep proof of what happened before anything gets deleted.',
        ),
        const SizedBox(height: AppSpacing.md),
        for (int i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.xs),
          EvidenceCheckCard(
            item: items[i],
            checked: _controller.isChecked(i),
            onTap: () => _controller.toggleEvidence(i),
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Checkboxes are just for you. Nothing here is saved or sent.',
          textAlign: TextAlign.center,
          style: AppType.caption.copyWith(
            fontSize: 11,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        const GuideNote(
          kind: GuideNoteKind.warning,
          message:
              "Stop replying to the scammer and don't send any more money.",
        ),
      ],
    );
  }

  // ---------------------------------------------------------------- 4.9

  Widget _contactBank() {
    const List<IconData> icons = [
      Icons.tag_rounded,
      Icons.calendar_today_outlined,
      Icons.payments_outlined,
      Icons.person_outline_rounded,
    ];
    const List<String> details = GuideContent.detailsToHaveReady;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ..._stepTop(2),
        const GuideStepHeading(
          icon: Icons.account_balance_outlined,
          title: 'Contact your bank or e-wallet',
          text:
              'Ask them to block the transaction or freeze the recipient '
              'account as soon as possible.',
        ),
        const SizedBox(height: AppSpacing.md),
        const Slot4SectionTitle('Have these ready'),
        const SizedBox(height: AppSpacing.xs),
        Container(
          decoration: BoxDecoration(
            color: AppColors.pureWhite,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Slot4Colors.line),
          ),
          child: Column(
            children: [
              for (int i = 0; i < details.length; i++) ...[
                if (i > 0)
                  const Divider(
                    height: 1,
                    thickness: 1,
                    indent: 14,
                    endIndent: 14,
                    color: Slot4Colors.line,
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: 13,
                  ),
                  child: Row(
                    children: [
                      Icon(icons[i], size: 18, color: AppColors.burgundy),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          details[i],
                          style: AppType.small.copyWith(
                            color: AppColors.textDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        const GuideNote(
          kind: GuideNoteKind.official,
          title: 'Use official channels only',
          message:
              'Call only the hotline printed on your card or shown in the '
              "official app. iTracePH doesn't contact banks or e-wallets for "
              'you.',
        ),
        const SizedBox(height: AppSpacing.xs),
        Semantics(
          checked: _controller.contactedBank,
          label: "I've contacted my bank or e-wallet (optional)",
          excludeSemantics: true,
          onTap: _controller.toggleContactedBank,
          child: InkWell(
            onTap: _controller.toggleContactedBank,
            borderRadius: BorderRadius.circular(AppRadii.sm),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Row(
                children: [
                  GuideCheckbox(checked: _controller.contactedBank),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      "I've contacted my bank or e-wallet (optional)",
                      style: AppType.small.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------------- 4.10, 4.12

  Widget _whereToReport() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ..._stepTop(3),
        const GuideStepHeading(
          icon: Icons.location_on_outlined,
          title: 'Choose where to report',
          text: 'Based on your incident type, these offices can help you.',
        ),
        const SizedBox(height: AppSpacing.md),
        for (final GuideAuthority authority in _controller.authorities) ...[
          AuthorityCard(
            authority: authority,
            icon: _authorityIcon(authority),
            recommended: _controller.isRecommended(authority),
            onTap: () => _openAuthority(authority),
          ),
          const SizedBox(height: 10),
        ],
        Text(
          'Only official contact details are shown. Links open outside the '
          'app.',
          textAlign: TextAlign.center,
          style: AppType.caption.copyWith(
            fontSize: 11,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }

  static IconData _authorityIcon(GuideAuthority authority) {
    if (authority == GuideContent.bsp) return Icons.account_balance_outlined;
    if (authority == GuideContent.nbi) return Icons.apartment_outlined;
    if (authority == GuideContent.cicc) return Icons.call_outlined;
    return Icons.shield_outlined;
  }

  Future<void> _openAuthority(GuideAuthority authority) async {
    final bool opened = await _controller.openAuthority(authority);
    if (!mounted) return;
    if (opened) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            "Couldn't open the link. ${authority.name}: "
            '${authority.contactLine}',
          ),
        ),
      );
  }

  // --------------------------------------------------------------- 4.11

  Widget _fileReport() {
    final String type = _controller.category?.name ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const GuideProgress(step: 4),
        const SizedBox(height: AppSpacing.lg),
        Center(
          child: Container(
            width: 112,
            height: 112,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.paleBlush,
              shape: BoxShape.circle,
            ),
            child: const CircleIcon(
              Icons.upload_file_outlined,
              size: 76,
              background: AppColors.burgundy,
              color: AppColors.pureWhite,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Semantics(
          header: true,
          child: Text(
            'File your report on iTracePH',
            textAlign: TextAlign.center,
            style: AppType.title.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Only the iTracePH report form creates a report. This guide does '
          'not file a report with any agency.',
          textAlign: TextAlign.center,
          style: AppType.small.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: AppSpacing.lg),
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.pureWhite,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Slot4Colors.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Your guide summary',
                style: AppType.bodyStrong.copyWith(color: AppColors.textDark),
              ),
              const SizedBox(height: AppSpacing.sm),
              _summaryRow('Incident type', type),
              _summaryRow('Evidence checked', _controller.evidenceSummary),
              _summaryRow('Recommended', _controller.recommendedSummary),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                'Nothing from this guide is saved.',
                style: AppType.caption.copyWith(
                  fontSize: 11,
                  color: Slot4Colors.subtle,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        GuideNote(
          kind: GuideNoteKind.form,
          message:
              'The report form opens with $type already selected. You can '
              'still change it.',
        ),
      ],
    );
  }

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      // Both sides wrap, so large text never pushes the value off screen.
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.sm,
        children: [
          Flexible(
            flex: 2,
            child: Text(
              label,
              style: AppType.caption.copyWith(color: AppColors.textMuted),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: AppType.captionStrong.copyWith(color: AppColors.textDark),
            ),
          ),
        ],
      ),
    );
  }
}

/// One of the four steps on the start screen, joined to the next by a line.
class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.number,
    required this.title,
    required this.icon,
    required this.isLast,
  });

  final int number;
  final String title;
  final IconData icon;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Step $number: $title',
      excludeSemantics: true,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Column(
              children: [
                CircleIcon(icon, size: 36),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      constraints: const BoxConstraints(minHeight: 12),
                      margin: const EdgeInsets.symmetric(vertical: 2),
                      color: Slot4Colors.stepConnector,
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Step $number',
                      style: AppType.nav.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.burgundy,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      title,
                      style: AppType.body.copyWith(
                        color: AppColors.textDark,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
