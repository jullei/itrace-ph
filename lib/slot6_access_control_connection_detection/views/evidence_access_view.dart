import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_constants.dart';
import '../../shared/constants/personnel_sizes.dart';
import '../../shared/constants/personnel_text_styles.dart';
import '../../shared/widgets/demo_note.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../../shared/widgets/personnel_content_width.dart';
import '../../shared/widgets/personnel_top_bar.dart';
import '../../slot5_incident_management/models/evidence_file.dart';
import '../../slot5_incident_management/views/widgets/action_button.dart';
import '../../slot5_incident_management/views/widgets/evidence_preview_sheet.dart';
import '../controllers/evidence_access_controller.dart';
import '../models/evidence_access.dart';
import '../models/evidence_record.dart';
import 'widgets/access_log_card.dart';
import 'widgets/evidence_files_card.dart';
import 'widgets/permissions_card.dart';

/// Figma 6.10 Manage Evidence & Access. Shows static sample data.
///
/// A tab page: Back returns to where it was opened from, and there is no
/// Home icon.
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
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final EvidenceAccess access = widget.access;

    return Scaffold(
      bottomNavigationBar: PersonnelBottomNav(
        selectedTab: PersonnelTab.access,
        onSelect: _controller.openTab,
      ),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppConstants.personnelPadding,
            8,
            AppConstants.personnelPadding,
            16,
          ),
          child: PersonnelContentWidth(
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
                      // Figma names no report; this says which one it is.
                      Text(
                        _controller.subtitle,
                        textAlign: TextAlign.center,
                        style: PersonnelTextStyles.meta.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                  EvidenceFilesCard(files: access.files, onOpen: _open),
                  PermissionsCard(
                    permissions: access.permissions,
                    isOn: _controller.canOpen,
                    onToggle: _controller.toggle,
                  ),
                  AccessLogCard(
                    entries: access.log,
                    timeLabel: _controller.timeLabel,
                  ),
                  const DemoNote(message: EvidenceAccessView.demoNote),
                  // Off: nothing can be saved in this demo.
                  const ActionButton(
                    label: 'Save access',
                    kind: ActionKind.primary,
                    onTap: null,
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
