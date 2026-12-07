import 'package:flutter/material.dart';

import '../../../app/app_routes.dart';
import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_spacing.dart';
import '../../../shared/constants/app_type.dart';
import '../../controllers/admin_controllers.dart';
import '../../models/admin_models.dart';
import '../../services/admin_source.dart';
import '../../services/link_opener.dart';
import '../widgets/dashboard_parts.dart';
import '../widgets/slot4_colors.dart';
import 'admin_parts.dart';
import 'admin_shell.dart';

/// Lays [children] out in as many columns as fit, each at least
/// [minWidth] wide: one on phones, two or three on wider windows.
class AdminGrid extends StatelessWidget {
  const AdminGrid({super.key, required this.children, this.minWidth = 360});

  final List<Widget> children;
  final double minWidth;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const double gap = AppSpacing.sm;
        int columns = (constraints.maxWidth / minWidth).floor();
        if (columns < 1) columns = 1;
        if (columns > 3) columns = 3;
        final double width =
            (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final Widget child in children)
              SizedBox(width: width, child: child),
          ],
        );
      },
    );
  }
}

/// Figma 4.26 Second Screening and 4.27 empty list (Final Paper
/// 2.3.4.4.2): reports that passed the officer's five checks, from all NCR
/// cities, oldest first.
class SecondScreeningView extends StatefulWidget {
  const SecondScreeningView({super.key, this.source});

  final AdminSource? source;

  @override
  State<SecondScreeningView> createState() => _SecondScreeningViewState();
}

class _SecondScreeningViewState extends State<SecondScreeningView> {
  late final AdminSessionEnd _sessionEnd = AdminSessionEnd(
    Navigator.of(context),
  );
  late final AdminLoader<List<ScreeningItem>> _loader = AdminLoader(
    (widget.source ?? adminSource).screeningQueue,
    onSessionExpired: _sessionEnd.sessionExpired,
  );

  @override
  void initState() {
    super.initState();
    _loader.load();
  }

  @override
  void dispose() {
    _loader.dispose();
    super.dispose();
  }

  Future<void> _review(ScreeningItem item) async {
    await Navigator.of(
      context,
    ).pushNamed(AppRoutes.adminScreeningDetails, arguments: item.screeningId);
    if (mounted) await _loader.load();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _loader,
      builder: (context, _) {
        final List<ScreeningItem>? items = _loader.data;
        return AdminShell(
          tab: AdminTab.screening,
          title: 'Second Screening',
          subtitle: 'Final review before a report becomes Verified',
          onBack: Navigator.of(context).canPop()
              ? () => Navigator.of(context).maybePop()
              : null,
          children: [
            const AdminInfoNote(
              'Approving marks the report Verified. Returning sends it back '
              'to the officer, still Under Review.',
            ),
            ...switch (_loader.state) {
              AdminLoad.loading => const [AdminLoading()],
              AdminLoad.failed => [AdminLoadError(onRetry: _loader.load)],
              AdminLoad.loaded => [
                Text(
                  items!.isEmpty
                      ? '0 waiting'
                      : '${items.length} waiting · oldest first',
                  style: AppType.label.copyWith(color: AppColors.textMuted),
                ),
                if (items.isEmpty)
                  const AdminEmpty(
                    icon: Icons.fact_check_outlined,
                    title: 'No pending screenings.',
                    message:
                        'Reports appear here after an officer completes all '
                        'five checks.',
                  )
                else
                  AdminGrid(
                    children: [
                      for (final ScreeningItem item in items)
                        ScreeningCard(
                          item: item,
                          onReview: () => _review(item),
                        ),
                    ],
                  ),
              ],
            },
          ],
        );
      },
    );
  }
}

/// Figma 4.28 Screening Details, with 4.29–4.32 (Final Paper 2.3.4.4.2).
/// The Admin approves the report as Verified or returns it to the officer.
/// Opening, downloading or closing evidence changes nothing.
class ScreeningDetailsView extends StatefulWidget {
  const ScreeningDetailsView({
    super.key,
    required this.screeningId,
    this.source,
  });

  final String screeningId;
  final AdminSource? source;

  @override
  State<ScreeningDetailsView> createState() => _ScreeningDetailsViewState();
}

class _ScreeningDetailsViewState extends State<ScreeningDetailsView> {
  late final AdminSource _source = widget.source ?? adminSource;
  late final AdminSessionEnd _sessionEnd = AdminSessionEnd(
    Navigator.of(context),
  );
  late final AdminLoader<ScreeningDetails> _loader = AdminLoader(
    () => _source.screeningDetails(widget.screeningId),
    onSessionExpired: _sessionEnd.sessionExpired,
  );
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loader.load();
  }

  @override
  void dispose() {
    _loader.dispose();
    super.dispose();
  }

  /// Shows what went wrong. A report decided elsewhere closes this screen.
  void _failed(Object error) {
    if (!mounted) return;
    final String? message = adminErrorMessage(error);
    if (message == null) {
      _sessionEnd.sessionExpired();
      return;
    }
    showAdminMessage(context, message);
    if (error is AdminNotFound) Navigator.of(context).pop(true);
  }

  Future<void> _approve(ScreeningDetails details) async {
    final bool confirmed = await AdminConfirm.show(
      context,
      icon: Icons.verified_outlined,
      title: 'Approve final verification?',
      message:
          '${details.item.referenceNo} will be marked Verified. '
          '${details.reporterName} and ${details.item.officerLabel} will be '
          'notified.',
      confirmLabel: 'Approve as Verified',
    );
    if (!confirmed || !mounted) return;
    setState(() => _isSaving = true);
    try {
      final ScreeningDecision decision = await _source.approve(
        widget.screeningId,
      );
      adminDataChanged();
      if (!mounted) return;
      Navigator.of(
        context,
      ).pushReplacementNamed(AppRoutes.adminReportVerified, arguments: decision);
    } catch (error) {
      _failed(error);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _return(ScreeningDetails details) async {
    final (String, String)? answer = await showAdminSheet<(String, String)>(
      context,
      builder: (context) => _ReturnSheet(details: details),
    );
    if (answer == null || !mounted) return;
    setState(() => _isSaving = true);
    try {
      await _source.returnToOfficer(
        widget.screeningId,
        reason: answer.$1,
        note: answer.$2,
      );
      adminDataChanged();
      if (!mounted) return;
      showAdminMessage(
        context,
        '${details.item.referenceNo} was returned to '
        '${details.item.officerLabel}. It stays Under Review.',
      );
      Navigator.of(context).pop(true);
    } catch (error) {
      _failed(error);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _loader,
      builder: (context, _) {
        final ScreeningDetails? details = _loader.data;
        return AdminShell(
          tab: AdminTab.screening,
          title: details?.item.referenceNo ?? 'Screening Details',
          subtitle: 'Second screening',
          onBack: () => Navigator.of(context).maybePop(),
          hideNavOnPhone: true,
          bottomBar: details == null
              ? null
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.sm,
                  children: [
                    FilledButton(
                      onPressed: _isSaving ? null : () => _approve(details),
                      child: _isSaving
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Approve as Verified'),
                    ),
                    OutlinedButton(
                      onPressed: _isSaving ? null : () => _return(details),
                      child: const Text('Return to Officer'),
                    ),
                  ],
                ),
          children: switch (_loader.state) {
            AdminLoad.loading => const [AdminLoading()],
            AdminLoad.failed => [AdminLoadError(onRetry: _loader.load)],
            AdminLoad.loaded => [_DetailsBody(details: details!)],
          },
        );
      },
    );
  }
}

/// The report and first screening beside the evidence on wide windows;
/// one under the other on phones.
class _DetailsBody extends StatelessWidget {
  const _DetailsBody({required this.details});

  final ScreeningDetails details;

  @override
  Widget build(BuildContext context) {
    final List<Widget> left = [
      _ReportCard(details: details),
      _FirstScreeningCard(details: details),
    ];
    final List<Widget> right = [
      _EvidenceSection(details: details),
      Text(
        'Reporting user: ${details.reporterName} · ${details.reporterCity}',
        style: AppType.small.copyWith(color: AppColors.textMuted),
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 860) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.md,
            children: [...left, ...right],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.lg,
          children: [
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.md,
                children: left,
              ),
            ),
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.md,
                children: right,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.details});

  final ScreeningDetails details;

  @override
  Widget build(BuildContext context) {
    final DateTime? at = details.incidentAt;
    return Slot4Card(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(child: AdminChip(details.item.category)),
              const Spacer(),
              const AdminChip.underReview(),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            details.item.title,
            style: AppType.bodyStrong.copyWith(color: AppColors.textDark),
          ),
          const SizedBox(height: 2),
          Text(
            details.description,
            style: AppType.small.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: AppSpacing.sm),
          AdminFactsCard(
            facts: [
              (
                'Incident date',
                at == null ? 'Not given' : '${adminDate(at)} · ${adminTime(at)}',
              ),
              ('City', details.item.city),
            ],
          ),
        ],
      ),
    );
  }
}

class _FirstScreeningCard extends StatelessWidget {
  const _FirstScreeningCard({required this.details});

  final ScreeningDetails details;

  @override
  Widget build(BuildContext context) {
    final DateTime at = details.item.screenedAt;
    return Slot4Card(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'First screening',
            style: AppType.bodyStrong.copyWith(color: AppColors.textDark),
          ),
          Text(
            'Verified by ${details.item.officerLabel} · ${adminDay(at)}, '
            '${adminTime(at)}',
            style: AppType.small.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: AppSpacing.xs),
          for (int i = 0; i < firstScreeningChecks.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Semantics(
                checked: i < details.checks.length && details.checks[i],
                child: Row(
                  children: [
                    Icon(
                      i < details.checks.length && details.checks[i]
                          ? Icons.check_box_rounded
                          : Icons.check_box_outline_blank_rounded,
                      size: 20,
                      color: AppColors.burgundy,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        firstScreeningChecks[i],
                        style: AppType.body.copyWith(color: AppColors.textDark),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _EvidenceSection extends StatelessWidget {
  const _EvidenceSection({required this.details});

  final ScreeningDetails details;

  Future<void> _reviewAll(BuildContext context) async {
    final EvidenceFile? file = await showAdminSheet<EvidenceFile>(
      context,
      builder: (context) => AdminSheetBody(
        title: 'Evidence (${details.evidence.length})',
        subtitle: 'Select a file to preview it.',
        fields: [
          for (final EvidenceFile file in details.evidence)
            Slot4Card(
              onTap: () => Navigator.of(context).pop(file),
              child: Row(
                children: [
                  _FileTypeTile(file: file, size: 40),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      '${file.fileName}\n${file.fileType} · ${file.sizeLabel}',
                      style: AppType.small.copyWith(color: AppColors.textDark),
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: Slot4Colors.subtle,
                  ),
                ],
              ),
            ),
        ],
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (file != null && context.mounted) await _preview(context, file);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xs,
      children: [
        Slot4SectionTitle(
          'Evidence (${details.evidence.length})',
          action: details.evidence.isEmpty ? null : 'Review all',
          onAction: () => _reviewAll(context),
        ),
        if (details.evidence.isEmpty)
          Text(
            'No evidence files were attached.',
            style: AppType.small.copyWith(color: AppColors.textMuted),
          )
        else
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final EvidenceFile file in details.evidence)
                Semantics(
                  button: true,
                  label: 'Preview ${file.fileName}',
                  excludeSemantics: true,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    onTap: () => _preview(context, file),
                    child: _FileTypeTile(file: file, size: 64),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _FileTypeTile extends StatelessWidget {
  const _FileTypeTile({required this.file, required this.size});

  final EvidenceFile file;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.paleBlush,
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Text(
        file.fileType,
        style: AppType.captionStrong.copyWith(color: AppColors.deepBurgundy),
      ),
    );
  }
}

Future<void> _preview(BuildContext context, EvidenceFile file) {
  final AdminSource source =
      context.findAncestorStateOfType<_ScreeningDetailsViewState>()?._source ??
      adminSource;
  return showAdminSheet<void>(
    context,
    builder: (context) => _EvidencePreview(file: file, source: source),
  );
}

/// Figma 4.29 Evidence preview and 4.30 a file that cannot be opened.
class _EvidencePreview extends StatefulWidget {
  const _EvidencePreview({required this.file, required this.source});

  final EvidenceFile file;
  final AdminSource source;

  @override
  State<_EvidencePreview> createState() => _EvidencePreviewState();
}

class _EvidencePreviewState extends State<_EvidencePreview> {
  Uri? _link;
  bool _isLoading = true;
  bool _cannotOpen = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Try Again.
  void _open() {
    setState(() {
      _isLoading = true;
      _cannotOpen = false;
    });
    _load();
  }

  Future<void> _load() async {
    try {
      final Uri link = await widget.source.evidenceLink(widget.file);
      if (mounted) setState(() => _link = link);
    } catch (_) {
      if (mounted) setState(() => _cannotOpen = true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _download() async {
    final Uri? link = _link;
    if (link == null) return;
    final bool opened = await linkOpener(link);
    if (!opened && mounted) setState(() => _cannotOpen = true);
  }

  @override
  Widget build(BuildContext context) {
    final EvidenceFile file = widget.file;
    if (_cannotOpen) {
      return AdminSheetBody(
        icon: Icons.broken_image_outlined,
        title: "This file can't be opened",
        message:
            'The file may be damaged, missing, or larger than 10 MB. '
            'Nothing was changed on the report.',
        actions: [
          FilledButton(onPressed: _open, child: const Text('Try Again')),
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
        ],
      );
    }
    final Uri? link = _link;
    return AdminSheetBody(
      title: file.fileName,
      subtitle: 'Evidence preview · ${file.fileType} · ${file.sizeLabel}',
      fields: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.md),
          child: Container(
            height: 260,
            color: AppColors.paleBlush,
            alignment: Alignment.center,
            child: _isLoading || link == null
                ? const CircularProgressIndicator()
                : file.isImage
                ? Image.network(
                    link.toString(),
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stack) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) setState(() => _cannotOpen = true);
                      });
                      return const SizedBox.shrink();
                    },
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.picture_as_pdf_outlined,
                        size: 48,
                        color: AppColors.deepBurgundy,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'PDF files open in your browser or PDF viewer.',
                        textAlign: TextAlign.center,
                        style: AppType.small.copyWith(
                          color: AppColors.deepBurgundy,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ],
      actions: [
        FilledButton(
          onPressed: link == null ? null : _download,
          child: const Text('Download'),
        ),
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}

/// Figma 4.32 Return to officer?: a reason and a note are required.
class _ReturnSheet extends StatefulWidget {
  const _ReturnSheet({required this.details});

  final ScreeningDetails details;

  @override
  State<_ReturnSheet> createState() => _ReturnSheetState();
}

class _ReturnSheetState extends State<_ReturnSheet> {
  final TextEditingController _note = TextEditingController();
  String? _reason;
  String? _reasonError;
  String? _noteError;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _submit() {
    setState(() {
      _reasonError = _reason == null ? 'Choose a reason.' : null;
      _noteError = _note.text.trim().isEmpty
          ? 'Write a note to the officer.'
          : null;
    });
    if (_reasonError != null || _noteError != null) return;
    Navigator.of(context).pop((_reason!, _note.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    return AdminSheetBody(
      title: 'Return to officer?',
      subtitle:
          '${widget.details.item.referenceNo} · '
          '${widget.details.item.officerLabel}',
      fields: [
        AdminPickerField(
          label: 'Reason',
          hint: 'Choose a reason',
          value: _reason,
          options: returnReasons,
          error: _reasonError,
          onChanged: (reason) => setState(() {
            _reason = reason;
            _reasonError = null;
          }),
        ),
        AdminNoteField(
          label: 'Note to officer',
          controller: _note,
          hint: 'Tell the officer what to check',
          error: _noteError,
        ),
        const AdminInfoNote(
          'The report stays Under Review. The officer sees your reason and '
          'note.',
        ),
      ],
      actions: [
        FilledButton(
          onPressed: _submit,
          style: FilledButton.styleFrom(backgroundColor: AppColors.deepBurgundy),
          child: const Text('Return Report'),
        ),
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}

/// Figma 4.33 Report verified.
class ReportVerifiedView extends StatelessWidget {
  const ReportVerifiedView({super.key, required this.decision});

  final ScreeningDecision decision;

  @override
  Widget build(BuildContext context) {
    final AdminTabs tabs = AdminTabs(Navigator.of(context));
    return AdminShell(
      tab: AdminTab.screening,
      hideNavOnPhone: true,
      maxWidth: 560,
      bottomBar: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          FilledButton(
            onPressed: () => tabs.open(AdminTab.screening),
            child: const Text('Back to Second Screening'),
          ),
          OutlinedButton(
            onPressed: () => tabs.open(AdminTab.home),
            child: const Text('Go to Dashboard'),
          ),
        ],
      ),
      children: [
        const SizedBox(height: AppSpacing.xxl),
        const Center(
          child: CircleIcon(
            Icons.check_rounded,
            size: 88,
            background: AppColors.successTint,
            color: AppColors.successGreen,
          ),
        ),
        Semantics(
          header: true,
          child: Text(
            'Report verified',
            textAlign: TextAlign.center,
            style: AppType.headline.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
        ),
        Text(
          '${decision.referenceNo} passed both screenings.',
          textAlign: TextAlign.center,
          style: AppType.body.copyWith(color: AppColors.textMuted),
        ),
        const Center(child: AdminChip.verified()),
        Slot4Card(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.notifications_none_rounded,
                    size: 18,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Notified',
                    style: AppType.label.copyWith(color: AppColors.textMuted),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                '${decision.reporterName} (reporter) and '
                'Officer ${decision.officerName}',
                style: AppType.body.copyWith(color: AppColors.textDark),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
