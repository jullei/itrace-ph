import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_constants.dart';
import '../../shared/constants/app_text_styles.dart';
import '../../shared/widgets/demo_note.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../../shared/widgets/personnel_content_width.dart';
import '../../shared/widgets/personnel_scaffold.dart';
import '../../shared/widgets/personnel_top_bar.dart';
import '../controllers/internal_notes_controller.dart';
import 'widgets/action_button.dart';
import 'widgets/bottom_action_bar.dart';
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
    return PersonnelScaffold(
      selectedTab: PersonnelTab.records,
      onSelect: _controller.openTab,
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final bool isBarFixed = BottomActionBar.fits(
              context,
              actions: _actions,
              width: constraints.maxWidth,
              height: constraints.maxHeight,
            );

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _buildContent(isBarFixed: isBarFixed)),
                if (isBarFixed)
                  BottomActionBar(
                    semanticLabel: _actionsLabel,
                    actions: _actions,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// The composer and notes. On short screens the button follows them.
  Widget _buildContent({required bool isBarFixed}) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppConstants.personnelPadding,
        8,
        AppConstants.personnelPadding,
        16,
      ),
      child: PersonnelContentWidth(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PersonnelTopBar(
              title: 'Internal Notes',
              onBack: _controller.goBack,
              onHome: _controller.goHome,
            ),
            const NoteComposer(),
            const SizedBox(height: 10),
            const DemoNote(
              message:
                  'Demo only. Notes cannot be written or saved, and this page '
                  'is not protected yet.',
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 36),
              child: Text(
                'No internal notes yet',
                textAlign: TextAlign.center,
                style: AppTextStyles.fileName.copyWith(
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
            if (!isBarFixed)
              BottomActionBar.inline(
                semanticLabel: _actionsLabel,
                actions: _actions,
              ),
          ],
        ),
      ),
    );
  }

  /// Read by screen readers.
  static const String _actionsLabel = 'Note actions';

  /// Disabled: notes cannot be written or saved yet.
  List<ActionButton> get _actions => const [
    ActionButton(label: 'Add Note', kind: ActionKind.primary, onTap: null),
  ];
}
