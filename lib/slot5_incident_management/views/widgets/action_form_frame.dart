import 'package:flutter/material.dart';

import '../../../shared/constants/app_constants.dart';
import '../../../shared/widgets/personnel_content_width.dart';
import '../../../shared/widgets/personnel_top_bar.dart';
import '../../controllers/report_action_form_controller.dart';
import 'action_button.dart';
import 'action_error_banner.dart';
import 'action_success_panel.dart';

/// Page frame shared by the action forms: top bar, the form, the API's error,
/// a loading state on the submit button, and the success panel.
///
/// Back and the system Back close the page with `true` if the action
/// succeeded, so the report behind it reloads, and with `false` otherwise.
/// They do nothing while the action is being sent.
class ActionFormFrame extends StatelessWidget {
  const ActionFormFrame({
    super.key,
    required this.title,
    required this.controller,
    required this.form,
    required this.submitLabel,
    required this.sendingLabel,
    required this.onSubmit,
    required this.successTitle,
    required this.successMessage,
    this.isSubmitEnabled = true,
    this.isDestructive = false,
  });

  final String title;
  final ReportActionFormController controller;

  /// The fields. Shown until the action succeeded.
  final Widget form;
  final String submitLabel;
  final String sendingLabel;
  final VoidCallback onSubmit;
  final bool isSubmitEnabled;
  final bool isDestructive;

  /// Shown only after the server confirmed.
  final String successTitle;
  final String Function() successMessage;

  void _close(BuildContext context) {
    if (controller.isLoading) return;
    Navigator.of(context).pop(controller.succeeded);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close(context);
      },
      child: Scaffold(
        body: SafeArea(
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) => SingleChildScrollView(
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
                      title: title,
                      onBack: () => _close(context),
                    ),
                    if (controller.succeeded)
                      ActionSuccessPanel(
                        title: successTitle,
                        message: successMessage(),
                        onDone: () => _close(context),
                      )
                    else ...[
                      form,
                      const SizedBox(height: 12),
                      if (controller.errorMessage != null)
                        ActionErrorBanner(message: controller.errorMessage!),
                      ActionButton(
                        label: controller.isLoading
                            ? sendingLabel
                            : submitLabel,
                        kind: isDestructive
                            ? ActionKind.destructive
                            : ActionKind.primary,
                        onTap: controller.isLoading || !isSubmitEnabled
                            ? null
                            : onSubmit,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
