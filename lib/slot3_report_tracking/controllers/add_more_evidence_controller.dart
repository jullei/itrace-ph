import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../shared/models/report_status.dart';
import '../../shared/models/reporter_tab.dart';
import '../../shared/utils/reporter_tabs.dart';
import '../models/attached_evidence.dart';
import '../models/evidence_file.dart';
import '../models/evidence_request_context.dart';
import '../models/evidence_sent.dart';
import '../models/information_request.dart';
import '../models/tracking_result.dart';
import '../services/evidence_response_source.dart';
import '../services/tracking_exception.dart';
import '../utils/tracking_dates.dart';
import 'tracking_controller.dart';

/// What Add More Evidence shows.
enum AddEvidenceStage {
  loading,

  /// The request could not be loaded: "Unable to load this report. ..."
  loadError,

  /// The form: reminder, upload, attached files, note, Submit and Cancel.
  form,

  /// "The response deadline has passed. Evidence can no longer be added to
  /// this report." with Back to Status Timeline.
  deadlinePassed,

  /// "This report no longer needs additional information. Nothing was
  /// saved." with Back to Status Timeline.
  noLongerNeeded,

  /// "Session expired" with Log in again. Files must be chosen again.
  sessionExpired,

  /// The report is not the user's: Access Blocked.
  accessBlocked,

  /// "Evidence Sent" success screen.
  sent,
}

/// Answers an officer's request for more information (Final Paper 2.3.3.4):
/// more evidence, a written response, or both.
///
/// Files are checked and prepared as they are chosen (with a progress
/// indicator); nothing is added to the report until Submit succeeds, and a
/// failed Submit leaves the files and the note on screen with nothing partly
/// saved. After Submit the user cannot remove or edit the files.
///
/// The view must route the system Back button through [cancel] (for example
/// with PopScope), so unsaved changes ask "Discard changes?".
class AddMoreEvidenceController extends TrackingController {
  AddMoreEvidenceController(
    NavigatorState navigator,
    this.reportId, {
    EvidenceResponseSource? source,
    DateTime Function()? clock,
  }) : _source = source ?? evidenceResponseSource,
       _tabs = ReporterTabs(navigator),
       super(navigator, clock: clock) {
    note.addListener(notifyIfAlive);
  }

  final String reportId;
  final EvidenceResponseSource _source;
  final ReporterTabs _tabs;

  /// The optional written response. The limit follows the report form's
  /// description field.
  static const int maxNoteLength = 1000;

  /// 10 MB per file, as in the report form.
  static const int maxFileBytes = 10 * 1024 * 1024;

  /// PNG, JPG/JPEG or PDF.
  static const Set<String> acceptedExtensions = {'png', 'jpg', 'jpeg', 'pdf'};

  static const String unableToLoadMessage =
      'Unable to load this report. Check your connection and try again.';
  static const String unableToSendMessage =
      'Unable to send your information. Check your connection and try again.';
  static const String deadlinePassedMessage =
      'The response deadline has passed.';
  static const String deadlinePassedDetail =
      'Evidence can no longer be added to this report.';
  static const String noLongerNeededMessage =
      'This report no longer needs additional information.';
  static const String nothingSavedMessage = 'Nothing was saved.';
  static const String privacyNote =
      'Only Authorized Officers allowed to access this report can view your files.';

  /// The optional response. The view binds it to its text field.
  final TextEditingController note = TextEditingController();

  EvidenceRequestContext? _context;
  List<AttachedEvidence> _files = const [];
  List<String> _fileErrors = const [];
  EvidenceSent? _sent;
  bool _showDiscard = false;
  int _nextFileId = 0;

  // ---- Stage ------------------------------------------------------------

  AddEvidenceStage get stage {
    if (_sent != null) return AddEvidenceStage.sent;
    if (isSessionExpired) return AddEvidenceStage.sessionExpired;
    if (isAccessBlocked) return AddEvidenceStage.accessBlocked;
    if (failure == TrackingFailure.deadlinePassed) {
      return AddEvidenceStage.deadlinePassed;
    }
    if (failure == TrackingFailure.noLongerNeeded) {
      return AddEvidenceStage.noLongerNeeded;
    }
    if (_context == null) {
      return errorMessage != null
          ? AddEvidenceStage.loadError
          : AddEvidenceStage.loading;
    }
    return AddEvidenceStage.form;
  }

  /// The ITP- reference shown on the success screen.
  String get reference => _context?.reference ?? '';

  /// What the officer asked for: reason, information needed, guidance and
  /// deadline. Null until loaded.
  InformationRequest? get request => _context?.request;

  /// "Reason: Missing payment proof"
  String get reasonLine => request == null ? '' : 'Reason: ${request!.reason}';

  /// "Deadline: Nov 18, 2026 · 3 days left"
  String get deadlineLine =>
      request == null ? '' : TrackingDates.deadlineLabel(request!.dueAt, now);

  Future<void> load() => runTracked(() async {
    final EvidenceRequestContext context = await _source.loadRequest(reportId);
    _context = context;
    // Do not let the user fill a form that cannot be sent.
    if (TrackingDates.isPast(context.request.dueAt, now)) {
      noteFailure(const TrackingException(TrackingFailure.deadlinePassed));
    }
  });

  Future<void> retry() => load();

  // ---- Files ------------------------------------------------------------

  List<AttachedEvidence> get files => _files;

  /// A file is still preparing: Submit stays disabled.
  bool get isUploading => _files.any((f) => f.isUploading);

  /// Why files were rejected, one message per file. For example
  /// "receipt.mp4 is not an accepted file type. Use PNG, JPG/JPEG or PDF."
  /// The other files are kept.
  List<String> get fileErrors => _fileErrors;

  void dismissFileErrors() {
    if (_fileErrors.isEmpty) return;
    _fileErrors = const [];
    notifyIfAlive();
  }

  /// The view calls this with the files the user picked.
  void addFiles(List<EvidenceFile> picked) {
    if (stage != AddEvidenceStage.form || isSubmitting) return;

    final List<String> errors = [];
    for (final EvidenceFile file in picked) {
      final String? problem = _problemWith(file);
      if (problem != null) {
        errors.add(problem);
        continue;
      }
      final AttachedEvidence attached = AttachedEvidence(
        id: _nextFileId++,
        file: file,
      );
      _files = [..._files, attached];
      unawaited(_prepare(attached));
    }
    _fileErrors = errors;
    notifyIfAlive();
  }

  /// "Remove". Works until the user submits.
  void removeFile(AttachedEvidence attached) {
    if (isSubmitting) return;
    _files = _files.where((f) => f.id != attached.id).toList();
    notifyIfAlive();
  }

  String? _problemWith(EvidenceFile file) {
    if (!acceptedExtensions.contains(file.extension)) {
      return '${file.name} is not an accepted file type. '
          'Use PNG, JPG/JPEG or PDF.';
    }
    if (file.sizeBytes > maxFileBytes) {
      return '${file.name} is larger than 10 MB. Choose a smaller file.';
    }
    if (file.sizeBytes <= 0) return '${file.name} is empty.';
    final bool duplicate = _files.any(
      (f) => f.file.name == file.name && f.file.sizeBytes == file.sizeBytes,
    );
    if (duplicate) return '${file.name} is already attached.';
    return null;
  }

  Future<void> _prepare(AttachedEvidence attached) async {
    try {
      final staged = await _source.stageFile(
        attached.file,
        onProgress: (double value) => _update(
          attached.id,
          (f) => f.copyWith(progress: value.clamp(0.0, 1.0).toDouble()),
        ),
      );
      _update(attached.id, (f) => f.copyWith(staged: staged, progress: 1));
    } catch (error) {
      noteFailure(error);
      final bool stillThere = _files.any((f) => f.id == attached.id);
      _files = _files.where((f) => f.id != attached.id).toList();
      if (stillThere && !isSessionExpired) {
        _fileErrors = [
          'Unable to upload ${attached.file.name}. '
              'Check your connection and try again.',
        ];
      }
      notifyIfAlive();
    }
  }

  void _update(int id, AttachedEvidence Function(AttachedEvidence) change) {
    final int index = _files.indexWhere((f) => f.id == id);
    if (index < 0) return; // removed while it was preparing
    _files = [
      for (int i = 0; i < _files.length; i++)
        if (i == index) change(_files[i]) else _files[i],
    ];
    notifyIfAlive();
  }

  // ---- Note -------------------------------------------------------------

  /// "50 / 1000"
  String get noteCountLabel => '${note.text.length} / $maxNoteLength';

  // ---- Submit -----------------------------------------------------------

  /// Sending is in progress.
  bool get isSubmitting => isLoading && _context != null;

  /// Submit stays disabled until at least one file is ready or a response is
  /// written, and while files are still preparing.
  bool get canSubmit =>
      stage == AddEvidenceStage.form &&
      !isSubmitting &&
      !isUploading &&
      (_files.isNotEmpty || note.text.trim().isNotEmpty);

  /// Sending failed: show [unableToSendMessage] with Retry. The files and
  /// the note stay on screen and nothing was partly saved.
  bool get submitFailed =>
      stage == AddEvidenceStage.form && !isLoading && errorMessage != null;

  /// "Submit Evidence", and Retry.
  Future<void> submit() async {
    if (!canSubmit) return;
    final EvidenceRequestContext context = _context!;

    // The deadline can pass while the form is open.
    if (TrackingDates.isPast(context.request.dueAt, now)) {
      noteFailure(const TrackingException(TrackingFailure.deadlinePassed));
      notifyIfAlive();
      return;
    }

    _fileErrors = const [];
    await runTracked(() async {
      _sent = await _source.submit(
        reportId: reportId,
        requestId: context.request.id,
        files: [for (final f in _files) f.staged!],
        note: note.text.trim(),
      );
    });
  }

  Future<void> retrySubmit() => submit();

  // ---- Leaving ----------------------------------------------------------

  /// There is something the user would lose.
  bool get hasUnsavedChanges =>
      stage == AddEvidenceStage.form &&
      (_files.isNotEmpty || note.text.trim().isNotEmpty);

  /// The "Discard changes?" sheet is open.
  bool get isAskingToDiscard => _showDiscard;

  /// Cancel, the back arrow and the system Back button. With unsaved changes
  /// it asks "Discard changes?"; without, it returns to the Status Timeline.
  void cancel() {
    if (isSubmitting) return;
    if (stage == AddEvidenceStage.sent) {
      viewReport();
    } else if (hasUnsavedChanges) {
      _showDiscard = true;
      notifyIfAlive();
    } else {
      navigator.maybePop();
    }
  }

  /// "Discard" on the sheet.
  void discard() {
    _showDiscard = false;
    navigator.pop();
  }

  /// "Keep Editing" on the sheet.
  void keepEditing() {
    _showDiscard = false;
    notifyIfAlive();
  }

  /// "Back to Status Timeline" on the deadline passed and no longer needed
  /// screens.
  void backToTimeline() => navigator.maybePop();

  // ---- Success screen ---------------------------------------------------

  /// "2 files were added to report ITP-2026-0118."
  String get sentSummary {
    final EvidenceSent? sent = _sent;
    if (sent == null) return '';
    return switch (sent.fileCount) {
      0 => 'Your response was added to report ${sent.reference}.',
      1 => '1 file was added to report ${sent.reference}.',
      final int n => '$n files were added to report ${sent.reference}.',
    };
  }

  /// "Its status is now Under Review."
  String get sentStatusLine {
    final ReportStatus? status = _sent?.newStatus;
    return status == null ? '' : 'Its status is now ${status.label}.';
  }

  /// "View Report": back to the Status Timeline, which reloads. The system
  /// Back button also lands there, never on this form again, so the
  /// information cannot be sent twice.
  void viewReport() => navigator.pop(TrackingResult.evidenceSent);

  /// "Go to My Reports".
  void goToMyReports() => _tabs.open(ReporterTab.myReports);

  void openTab(ReporterTab tab) => _tabs.open(tab);

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }
}
