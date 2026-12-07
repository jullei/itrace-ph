import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_type.dart';
import '../controllers/add_more_evidence_controller.dart';
import '../models/attached_evidence.dart';
import '../models/evidence_file.dart';
import '../utils/tracking_breakpoints.dart';
import 'tracking_view_widgets.dart';

class AddMoreEvidenceView extends StatefulWidget {
  const AddMoreEvidenceView({super.key, required this.reportId, this.clock});
  final String reportId;
  final DateTime Function()? clock;
  @override
  State<AddMoreEvidenceView> createState() => _AddMoreEvidenceViewState();
}

class _AddMoreEvidenceViewState extends State<AddMoreEvidenceView> {
  late final AddMoreEvidenceController c;
  @override
  void initState() {
    super.initState();
    c = AddMoreEvidenceController(
      Navigator.of(context),
      widget.reportId,
      clock: widget.clock,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => c.load());
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  /// Opens the system file picker. The controller checks type and size and
  /// shows "receipt.mp4 is not an accepted file type..." itself, so every
  /// file type can be picked here.
  Future<void> _pickFiles() async {
    // file_picker 12+ returns List<PlatformFile> directly. In v13, file
    // contents and size are read through methods instead of .bytes/.size.
    final List<PlatformFile> pickedFiles = await FilePicker.pickFiles();
    if (!mounted || pickedFiles.isEmpty) return;

    final List<EvidenceFile> evidenceFiles = [];
    for (final PlatformFile file in pickedFiles) {
      final int sizeBytes = file.lengthSync() ?? await file.length() ?? 0;
      if (!mounted) return;

      evidenceFiles.add(
        EvidenceFile(
          name: file.name,
          extension: (file.extension ?? '').toLowerCase(),
          sizeBytes: sizeBytes,
          path: kIsWeb ? null : file.path,
          // The upload to Supabase Storage sends the bytes on every platform.
          // Files over the limit are rejected by the controller, so they are
          // not read.
          bytes:
              sizeBytes > 0 && sizeBytes <= AddMoreEvidenceController.maxFileBytes
              ? await file.readAsBytes()
              : null,
        ),
      );
    }

    if (mounted) c.addFiles(evidenceFiles);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    // The note field is listened to as well, so the character count and the
    // Submit button follow what the user types.
    listenable: Listenable.merge([c, c.note]),
    builder: (context, _) {
      final bool sent = c.stage == AddEvidenceStage.sent;
      return PopScope(
        canPop: !c.hasUnsavedChanges,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) c.cancel();
        },
        child: Stack(
          children: [
            Positioned.fill(
              child: TrackingPage(
                title: 'Add More Evidence',
                showHeader: !sent,
                onBack: c.cancel,
                footer: _footer(),
                child: _body(),
              ),
            ),
            TrackingSheetOverlay(
              visible: c.isAskingToDiscard,
              onDismiss: c.keepEditing,
              child: TrackingSheetBody(
                title: 'Discard changes?',
                message: 'Your changes will not be saved.',
                children: [
                  TrackingButton(
                    label: 'Discard',
                    destructive: true,
                    onPressed: c.discard,
                  ),
                  TrackingButton(
                    label: 'Keep Editing',
                    outlined: true,
                    onPressed: c.keepEditing,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );

  // ---- Stages --------------------------------------------------------------

  Widget _body() {
    switch (c.stage) {
      case AddEvidenceStage.loading:
        return const Center(child: CircularProgressIndicator());
      case AddEvidenceStage.loadError:
        return TrackingStatePanel.loadError(
          message: AddMoreEvidenceController.unableToLoadMessage,
          onRetry: c.retry,
          withIcon: true,
        );
      case AddEvidenceStage.sessionExpired:
        return TrackingStatePanel.sessionExpired(onLogIn: c.logInAgain);
      case AddEvidenceStage.accessBlocked:
        return TrackingStatePanel.accessBlocked(onBack: c.goToMyReports);
      case AddEvidenceStage.deadlinePassed:
        return TrackingStatePanel(
          title: AddMoreEvidenceController.deadlinePassedMessage,
          message: AddMoreEvidenceController.deadlinePassedDetail,
          buttonLabel: 'Back to Status Timeline',
          onPressed: c.backToTimeline,
        );
      case AddEvidenceStage.noLongerNeeded:
        return TrackingStatePanel(
          title: AddMoreEvidenceController.noLongerNeededMessage,
          message: AddMoreEvidenceController.nothingSavedMessage,
          buttonLabel: 'Back to Status Timeline',
          onPressed: c.backToTimeline,
        );
      case AddEvidenceStage.sent:
        return _sent();
      case AddEvidenceStage.form:
        return _form();
    }
  }

  Widget? _footer() {
    switch (c.stage) {
      case AddEvidenceStage.form:
        return TrackingFooter(
          note: AddMoreEvidenceController.privacyNote,
          children: [
            TrackingButton(
              label: 'Submit Evidence',
              enabled: c.canSubmit,
              isLoading: c.isSubmitting,
              onPressed: c.submit,
            ),
            TrackingButton(
              label: 'Cancel',
              outlined: true,
              enabled: !c.isSubmitting,
              onPressed: c.cancel,
            ),
          ],
        );
      case AddEvidenceStage.sent:
        return TrackingFooter(
          children: [
            TrackingButton(label: 'View Report', onPressed: c.viewReport),
            TrackingButton(
              label: 'Go to My Reports',
              outlined: true,
              onPressed: c.goToMyReports,
            ),
          ],
        );
      default:
        return null;
    }
  }

  // ---- Success -------------------------------------------------------------

  Widget _sent() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24),
    child: Column(
      children: [
        const Spacer(flex: 2),
        Container(
          width: 128,
          height: 128,
          decoration: const BoxDecoration(
            color: AppColors.paleBlush,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Container(
              width: 88,
              height: 88,
              decoration: const BoxDecoration(
                color: AppColors.deepBurgundy,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_rounded,
                size: 52,
                color: AppColors.pureWhite,
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Evidence Sent',
          style: AppType.headline.copyWith(color: AppColors.textDark),
        ),
        const Spacer(flex: 3),
        Text(
          c.sentSummary,
          textAlign: TextAlign.center,
          style: AppType.small.copyWith(color: AppColors.textMuted),
        ),
        if (c.sentStatusLine.isNotEmpty)
          Text(
            c.sentStatusLine,
            textAlign: TextAlign.center,
            style: AppType.small.copyWith(color: AppColors.textMuted),
          ),
        const SizedBox(height: 16),
      ],
    ),
  );

  // ---- Form ----------------------------------------------------------------

  Widget _form() {
    final List<AttachedEvidence> uploading = [
      for (final f in c.files)
        if (f.isUploading) f,
    ];
    final List<AttachedEvidence> ready = [
      for (final f in c.files)
        if (!f.isUploading) f,
    ];
    final bool wide = TrackingBreakpoints.twoColumns(
      MediaQuery.sizeOf(context).width,
    );
    // Left: what the officer asked for and the note. Right: the upload tiles
    // and the files. On a phone it is one column in the original order.
    final List<Widget> request = [
      if (c.request != null) _requestCard(),
    ];
    final List<Widget> upload = [
      Row(
        children: [
          for (final String label in const ['PNG', 'JPG', 'PDF']) ...[
            Expanded(
              child: TrackingDashedTile(label: label, onTap: _pickFiles),
            ),
            if (label != 'PDF') const SizedBox(width: 12),
          ],
        ],
      ),
      const SizedBox(height: 8),
      Text(
        'PNG, JPG/JPEG or PDF · max 10 MB per file',
        style: AppType.caption.copyWith(color: AppColors.stoneGrey),
      ),
      if (c.fileErrors.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: TrackingBanner(
            message: c.fileErrors.join('\n'),
            onDismiss: c.dismissFileErrors,
          ),
        ),
      if (c.submitFailed)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: TrackingBanner(
            message: AddMoreEvidenceController.unableToSendMessage,
            onRetry: c.retrySubmit,
          ),
        ),
      if (uploading.isNotEmpty) ...[
        const SizedBox(height: 14),
        TrackingCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              for (final AttachedEvidence f in uploading) _uploadRow(f),
            ],
          ),
        ),
      ],
      if (ready.isNotEmpty) ...[
        const SizedBox(height: 14),
        TrackingCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Attached (${ready.length})',
                style: AppType.bodyStrong.copyWith(color: AppColors.textDark),
              ),
              const SizedBox(height: 6),
              for (final AttachedEvidence f in ready) _attachedRow(f),
            ],
          ),
        ),
      ],
    ];
    if (wide) {
      return TrackingBody(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ...request,
                    const SizedBox(height: 14),
                    _noteField(),
                  ],
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: upload,
                ),
              ),
            ],
          ),
        ],
      );
    }
    return TrackingBody(
      children: [
        ...request,
        const SizedBox(height: 14),
        ...upload,
        const SizedBox(height: 14),
        _noteField(),
      ],
    );
  }

  /// Reason, what the officer needs and the deadline. The deadline text from
  /// the controller already starts with "Deadline:".
  Widget _requestCard() => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.paleBlush,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          c.reasonLine,
          style: AppType.small.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          c.request!.infoNeeded,
          style: AppType.small.copyWith(color: AppColors.textDark),
        ),
        const SizedBox(height: 8),
        Text(
          c.deadlineLine,
          style: AppType.small.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.deepBurgundy,
          ),
        ),
      ],
    ),
  );

  /// "gcash-receipt.jpg ........ 64%" with a thin progress line.
  Widget _uploadRow(AttachedEvidence f) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                f.file.name,
                overflow: TextOverflow.ellipsis,
                style: AppType.small.copyWith(color: AppColors.textDark),
              ),
            ),
            Text(
              '${(f.progress * 100).round()}%',
              style: AppType.small.copyWith(color: AppColors.textMuted),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: LinearProgressIndicator(
            value: f.progress,
            minHeight: 3,
            color: AppColors.deepBurgundy,
            backgroundColor: AppColors.softGrey,
          ),
        ),
      ],
    ),
  );

  Widget _attachedRow(AttachedEvidence f) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        Expanded(
          flex: 3,
          child: Text(
            f.file.name,
            overflow: TextOverflow.ellipsis,
            style: AppType.small.copyWith(color: AppColors.textDark),
          ),
        ),
        Expanded(
          flex: 2,
          child: Text(
            _sizeLabel(f.file.sizeBytes),
            style: AppType.small.copyWith(color: AppColors.textMuted),
          ),
        ),
        InkWell(
          onTap: c.isSubmitting ? null : () => c.removeFile(f),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
            child: Text(
              'Remove',
              style: AppType.small.copyWith(
                color: AppColors.burgundy,
                decoration: TextDecoration.underline,
                decorationColor: AppColors.burgundy,
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _noteField() => TrackingCard(
    padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
    child: Column(
      children: [
        TextField(
          controller: c.note,
          enabled: !c.isSubmitting,
          maxLines: 4,
          minLines: 3,
          maxLength: AddMoreEvidenceController.maxNoteLength,
          style: AppType.small.copyWith(color: AppColors.textDark),
          decoration: InputDecoration(
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            counterText: '',
            hintText:
                'Add a note (optional): e.g. payment was sent on Nov 11 at 8:40 PM.',
            hintStyle: AppType.small.copyWith(color: AppColors.stoneGrey),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: Text(
            c.noteCountLabel,
            style: AppType.caption.copyWith(color: AppColors.textMuted),
          ),
        ),
      ],
    ),
  );

  static String _sizeLabel(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).round()} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
