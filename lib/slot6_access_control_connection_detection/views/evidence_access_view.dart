import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_constants.dart';
import '../../shared/constants/personnel_sizes.dart';
import '../../shared/constants/personnel_text_styles.dart';
import '../../shared/widgets/demo_note.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../../shared/widgets/personnel_content_width.dart';
import '../../shared/widgets/personnel_scaffold.dart';
import '../../shared/widgets/personnel_top_bar.dart';
import '../../slot5_incident_management/models/evidence_file.dart';
import '../../slot5_incident_management/views/widgets/action_button.dart';
import '../../slot5_incident_management/views/widgets/evidence_preview_sheet.dart';
import '../controllers/evidence_access_controller.dart';
import '../services/slot6_live.dart';
import '../models/evidence_access.dart';
import '../models/evidence_record.dart';
import 'widgets/access_log_card.dart';
import 'widgets/evidence_files_card.dart';
import 'widgets/permissions_card.dart';

/// Figma 6.10 Manage Evidence & Access. Shows static sample data.
///
/// A report page under the Reports tab, as in Figma: the Access tab opens
/// Personnel Access instead. Back returns to where it was opened from.
class EvidenceAccessView extends StatefulWidget {
  const EvidenceAccessView({super.key, required this.access, this.clock});

  final EvidenceAccess access;

  /// Tells the time for the log's "Today". The real clock when null.
  final DateTime Function()? clock;

  /// Why Save access is off, and that nothing here is real.
  static const String demoNote =
      'Demo only. Access changes cannot be saved, and nothing is logged.';

  @override
  State<EvidenceAccessView> createState() => _EvidenceAccessViewState();
}

class _EvidenceAccessViewState extends State<EvidenceAccessView> {
  late final EvidenceAccessController _controller;

  @override
  void initState() {
    super.initState();
    _controller = EvidenceAccessController(
      Navigator.of(context),
      widget.access,
      clock: widget.clock,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Slot 5's preview sheet: no file, and Download stays disabled.
  void _open(EvidenceRecord file) => _controller.openFile(
    file,
    show: (EvidenceRecord file) => EvidencePreviewSheet.show(
      context,
      EvidenceFile(
        name: file.fileName,
        type: file.kind.typeLabel,
        // Figma gives no upload date, and the sheet does not show it.
        uploadedLabel: '',
        storageKey: file.storageKey,
      ),
    ),
  );

  Future<void> _save() async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final bool saved = await _controller.save(
      onError: (message) =>
          messenger.showSnackBar(SnackBar(content: Text(message))),
    );
    if (saved) {
      messenger.showSnackBar(const SnackBar(content: Text('Access saved.')));
    }
  }

  /// Phones: one column, as in Figma. Wider pages: the files and the
  /// access log on the left; who can open them, and Save, on the right.
  Widget _buildCards(EvidenceAccess access) {
    final Widget files = EvidenceFilesCard(files: access.files, onOpen: _open);
    final Widget permissions = PermissionsCard(
      permissions: access.permissions,
      isOn: _controller.canOpen,
      onToggle: _controller.toggle,
    );
    final Widget log = AccessLogCard(
      entries: access.log,
      timeLabel: _controller.timeLabel,
    );
    final List<Widget> save = [
      if (!slot6IsLive) const DemoNote(message: EvidenceAccessView.demoNote),
      // Sample data cannot be saved, so Save stays off there.
      ActionButton(
        label: _controller.isSaving ? 'Saving…' : 'Save access',
        kind: ActionKind.primary,
        onTap: slot6IsLive && _controller.hasChanges ? _save : null,
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 840) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: PersonnelSizes.space12,
            children: [files, permissions, log, ...save],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: PersonnelSizes.space24,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: PersonnelSizes.space12,
                children: [files, log],
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: PersonnelSizes.space12,
                children: [
                  permissions,
                  // Save centered under the switches, as wide as the
                  // Admin's buttons.
                  for (final Widget item in save)
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: item,
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final EvidenceAccess access = widget.access;

    return PersonnelScaffold(
      selectedTab: PersonnelTab.reports,
      // The highlighted Reports tab goes back to the list of reports.
      isSelectedTappable: true,
      onSelect: _controller.openTab,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            AppConstants.personnelPadding,
            PersonnelContentWidth.topPaddingOf(context, phone: 8),
            AppConstants.personnelPadding,
            16,
          ),
          child: PersonnelContentWidth(
            wide: true,
            child: ListenableBuilder(
              listenable: _controller,
              builder: (context, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: PersonnelSizes.space12,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      PersonnelTopBar(
                        title: 'Manage Evidence & Access',
                        onBack: _controller.goBack,
                      ),
                      Text(
                        _controller.subtitle,
                        textAlign: TextAlign.center,
                        style: PersonnelTextStyles.meta.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                  _buildCards(access),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
