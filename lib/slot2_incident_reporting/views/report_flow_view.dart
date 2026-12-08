import 'package:flutter/material.dart';
import 'package:app_settings/app_settings.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_spacing.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/error_view.dart';
import '../../shared/widgets/loading_view.dart';
import '../../shared/models/report_form_request.dart';
import '../../shared/models/reporter_tab.dart';
import '../../shared/utils/reporter_tabs.dart';
import '../../shared/widgets/page_top_bar.dart';
import '../controllers/report_flow_controller.dart';
import '../services/evidence_picker.dart';
import 'details_step.dart';
import 'evidence_step.dart';
import 'report_confirm_sheets.dart';
import 'review_step.dart';
import 'submit_result_views.dart';
import 'widgets/flow_widgets.dart';
import 'widgets/slot2_frame.dart';

/// Slot 2: Report an Incident. One screen that moves through the three
/// steps (Incident details, Evidence, Review), then Report submitted or
/// "We couldn't submit your report". Open it with
/// `Navigator.pushNamed(context, AppRoutes.reportForm)`, with a
/// [ReportFormRequest] to continue a draft or to pre-select a type.
class ReportFlowView extends StatefulWidget {
  const ReportFlowView({super.key, this.picker, this.request});

  /// Replaceable in tests.
  final EvidencePicker? picker;

  /// The draft to continue or the type to pre-select; null for a new report.
  final ReportFormRequest? request;

  @override
  State<ReportFlowView> createState() => _ReportFlowViewState();
}

class _ReportFlowViewState extends State<ReportFlowView> {
  late final ReportFlowController _c = ReportFlowController(
    picker: widget.picker,
    request: widget.request,
  );
  bool _sheetOpen = false;

  @override
  void initState() {
    super.initState();
    _c.addListener(_onChange);
    _c.load();
  }

  @override
  void dispose() {
    _c.removeListener(_onChange);
    _c.dispose();
    super.dispose();
  }

  // Opens the "access is off" sheet when a permission was refused.
  void _onChange() {
    final bool? camera = _c.permissionDeniedCamera;
    if (camera == null || _sheetOpen || !mounted) return;
    _sheetOpen = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final bool open = await showPermissionSheet(context, camera: camera);
      _sheetOpen = false;
      _c.dismissPermission();
      if (open) await AppSettings.openAppSettings();
    });
  }

  Future<void> _saveDraftAndClose() async {
    final NavigatorState nav = Navigator.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    if (await _c.saveAsDraft()) {
      messenger.showSnackBar(const SnackBar(content: Text('Draft saved.')));
      nav.pop();
    } else if (_c.submitError != null) {
      messenger.showSnackBar(SnackBar(content: Text(_c.submitError!)));
    }
  }

  Future<void> _deleteDraft() async {
    final NavigatorState nav = Navigator.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    if (!await confirmDeleteDraft(context)) return;
    if (await _c.deleteDraft()) {
      messenger.showSnackBar(const SnackBar(content: Text('Draft deleted.')));
      nav.pop();
    } else if (_c.submitError != null) {
      messenger.showSnackBar(SnackBar(content: Text(_c.submitError!)));
    }
  }

  Future<void> _confirmSubmit() async {
    final bool? yes = await showSubmitConfirmSheet(context);
    if (yes == true) {
      await _c.submit();
    } else if (yes == false) {
      await _saveDraftAndClose();
    }
  }

  Future<void> _chooseAnother() async {
    final String? source = await showEvidenceSourceSheet(context);
    switch (source) {
      case 'camera':
        await _c.takePhoto();
      case 'gallery':
        await _c.choosePhotos();
      case 'pdf':
        await _c.choosePdfs();
    }
  }

  Future<void> _onBack() async {
    if (_c.back()) return;
    await _leave();
  }

  /// Bottom tabs: same switching as Slot 3 (ReporterTabs). If something was
  /// typed, ask first whether to keep it as a draft.
  Future<void> _openTab(ReporterTab tab) async {
    final NavigatorState nav = Navigator.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    if (!_c.isEmptyForm) {
      final bool? save = await confirmLeave(context);
      if (save == null) return;
      if (save) {
        if (!await _c.saveAsDraft()) {
          if (_c.submitError != null) messenger.showSnackBar(SnackBar(content: Text(_c.submitError!)));
          return;
        }
        messenger.showSnackBar(const SnackBar(content: Text('Draft saved.')));
      } else {
        await _c.discard();
      }
    }
    if (!mounted) return;
    ReporterTabs(nav).open(tab);
  }

  /// Leave the flow, offering to keep the draft.
  Future<void> _leave() async {
    final NavigatorState nav = Navigator.of(context);
    if (_c.isEmptyForm) {
      nav.pop();
      return;
    }
    final bool? save = await confirmLeave(context);
    if (save == true) {
      await _saveDraftAndClose();
    } else if (save == false) {
      await _c.discard();
      nav.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        if (_c.step == ReportStep.submitted && _c.result != null) {
          return ReportSubmittedView(result: _c.result!);
        }
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _onBack();
          },
          child: Slot2Frame(onTab: _openTab, body: _body()),
        );
      },
    );
  }

  Widget _body() {
    if (_c.loadError != null) {
      return Column(children: [
        PageTopBar(title: 'Report an Incident', onBack: () => Navigator.of(context).pop()),
        Expanded(child: ErrorView(message: _c.loadError!, onRetry: _c.load)),
      ]);
    }
    if (_c.meta == null) {
      return Column(children: [
        PageTopBar(title: 'Report an Incident', onBack: () => Navigator.of(context).pop()),
        const Expanded(child: LoadingView()),
      ]);
    }

    final bool wide = Slot2Frame.isWide(context);
    final double pad = wide ? AppSpacing.xl : AppSpacing.page;
    final bool failed = _c.step == ReportStep.failed;
    final (int, String) header = switch (_c.step) {
      ReportStep.details => (1, 'Incident details'),
      ReportStep.evidence => (2, 'Evidence'),
      _ => (3, 'Review'),
    };
    final String title = switch (_c.step) {
      ReportStep.evidence when _c.evidenceStarted || _c.evidence.isNotEmpty => 'Add Evidence',
      _ => 'Report an Incident',
    };

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: pad),
          child: PageTopBar(title: title, onBack: _onBack),
        ),
        if (!failed)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: pad),
            child: StepHeader(step: header.$1, label: header.$2),
          ),
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(pad, AppSpacing.md, pad, AppSpacing.md),
            child: _card(
              wide,
              switch (_c.step) {
                ReportStep.details => DetailsStep(controller: _c),
                ReportStep.evidence => EvidenceStep(controller: _c),
                ReportStep.review => ReviewStep(controller: _c),
                _ => SubmitFailedStep(controller: _c, onSaveDraft: _saveDraftAndClose),
              },
            ),
          ),
        ),
        if (!failed) _actions(),
      ],
    );
  }

  /// On wide windows the step sits in a white card so the form does not
  /// float on the page background. The same widgets are used on phones (with
  /// no decoration), so resizing the window does not rebuild the form.
  Widget _card(bool wide, Widget child) {
    return DecoratedBox(
      decoration: wide
          ? BoxDecoration(
              color: AppColors.pureWhite,
              borderRadius: BorderRadius.circular(AppRadii.xl),
              border: Border.all(color: AppColors.softGrey),
            )
          : const BoxDecoration(),
      child: Padding(
        padding: wide ? const EdgeInsets.all(AppSpacing.xl) : EdgeInsets.zero,
        child: child,
      ),
    );
  }

  Widget _actions() {
    final bool wide = Slot2Frame.isWide(context);
    final List<Widget> buttons;
    switch (_c.step) {
      case ReportStep.details:
        buttons = [
          AppButton(label: 'Continue', isLoading: _c.isBusy, onPressed: _c.continueFromDetails),
        ];
      case ReportStep.evidence:
        final bool intro = !_c.evidenceStarted && _c.evidence.isEmpty;
        if (intro) {
          buttons = [
            AppButton(label: 'Attach evidence', onPressed: _c.startEvidence),
            const SizedBox(height: AppSpacing.xs),
            AppButton.outlined(label: 'Skip for now', onPressed: _c.skipEvidence),
          ];
        } else if (_c.hasFailedUpload) {
          buttons = [
            AppButton(label: 'Retry upload', onPressed: _c.retryFailed),
            const SizedBox(height: AppSpacing.xs),
            AppButton.outlined(
              label: 'Continue without this file',
              onPressed: () => _c.continueToReview(dropFailed: true),
            ),
          ];
        } else if (_c.notice != null) {
          buttons = [
            AppButton(label: 'Choose another file', onPressed: _chooseAnother),
            const SizedBox(height: AppSpacing.xs),
            AppButton.outlined(label: 'Continue to review', onPressed: _c.isUploading ? null : _c.continueToReview),
          ];
        } else {
          buttons = [
            AppButton(
              label: 'Continue to review',
              backgroundColor: _c.isUploading ? AppColors.coralRed : null,
              onPressed: _c.isUploading ? null : _c.continueToReview,
            ),
          ];
        }
      case ReportStep.review:
        buttons = [AppButton(label: 'Submit report', isLoading: _c.isBusy, onPressed: _confirmSubmit)];
      default:
        buttons = const [];
    }
    final Widget column = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ...buttons,
        // A report that is already saved as a draft can be deleted here.
        if (_c.hasSavedDraft && (_c.step == ReportStep.details || _c.step == ReportStep.review)) ...[
          const SizedBox(height: AppSpacing.xs),
          AppButton.outlined(label: 'Delete draft', onPressed: _c.isBusy ? null : _deleteDraft),
        ],
        // The wireframe shows "Save as draft" only on Details and Review.
        if (_c.step == ReportStep.details || _c.step == ReportStep.review)
          LinkButton(label: 'Save as draft', onPressed: _c.isBusy ? null : _saveDraftAndClose),
      ],
    );
    return Container(
      padding: EdgeInsets.fromLTRB(
        wide ? AppSpacing.xl : AppSpacing.page,
        AppSpacing.xs,
        wide ? AppSpacing.xl : AppSpacing.page,
        AppSpacing.xs,
      ),
      decoration: const BoxDecoration(color: AppColors.background),
      // Large text or a short window must not push the form off screen: the
      // buttons get at most 40% of the height and scroll if they need more.
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.4),
        child: SingleChildScrollView(
          // Full width of the form column on every screen size.
          child: column,
        ),
      ),
    );
  }
}
