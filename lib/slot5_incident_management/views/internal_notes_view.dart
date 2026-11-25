import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_constants.dart';
import '../../shared/constants/app_text_styles.dart';
import '../../shared/widgets/demo_note.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../../shared/widgets/personnel_top_bar.dart';
import '../controllers/internal_notes_controller.dart';
import 'widgets/note_composer.dart';

/// Figma 5.7 Internal Notes, in its only designed state (empty).
///
/// Read-only demonstration.
class InternalNotesView extends StatefulWidget {
  const InternalNotesView({super.key});

  @override
  State<InternalNotesView> createState() => _InternalNotesViewState();
}

class _InternalNotesViewState extends State<InternalNotesView> {
  late final InternalNotesController _controller;

  @override
  void initState() {
    super.initState();
    _controller = InternalNotesController(Navigator.of(context));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: PersonnelBottomNav(
        selectedTab: PersonnelTab.records,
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PersonnelTopBar(
                title: 'Internal Notes',
                onBack: _controller.goBack,
              ),
              const NoteComposer(),
              const SizedBox(height: 10),
              const DemoNote(
                message:
                    'Demo only. Notes cannot be written or saved, and this page '
                    'is not protected yet.',
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 36,
                ),
                child: Text(
                  'No internal notes yet',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.fileName.copyWith(
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
