import 'dart:async';

import 'package:flutter/material.dart';

import '../../shared/models/report_form_request.dart';
import '../../shared/utils/app_exception.dart';
import '../../shared/utils/ph_phone.dart';
import '../models/report_form_models.dart';
import '../services/evidence_picker.dart';
import '../services/slot2_api.dart';

/// The screens of the report flow (Figma Slot 2).
enum ReportStep { details, evidence, review, submitted, failed }

/// A red banner on Add Evidence: [title] and one line per problem.
class EvidenceNotice {
  const EvidenceNotice(this.title, this.lines);

  final String title;
  final List<String> lines;
}

/// All state of the three-step Report an Incident flow. The server is the
/// judge (it re-checks everything on Submit); this only gives early,
/// friendly messages. Nothing here keeps passwords or OTPs: the description
/// field warns the user not to type them.
class ReportFlowController extends ChangeNotifier {
  ReportFlowController({EvidencePicker? picker, this.request})
    : picker = picker ?? DeviceEvidencePicker();

  final EvidencePicker picker;

  /// What opened the form: a saved draft to continue (Continue Your Draft,
  /// My Reports > Drafts) or the incident type chosen in the Reporting
  /// Guide (Final Paper 2.3.3.1, 2.3.4.1, 2.3.4.2.5). Null for a new report.
  final ReportFormRequest? request;
  bool _requestApplied = false;

  static const int descriptionMin = 20;
  static const int descriptionMax = 1000;
  static const int maxFileBytes = 10 * 1024 * 1024;
  static const Set<String> _imageExt = {'png', 'jpg', 'jpeg'};

  // Loading the choices.
  ReportFormMeta? meta;
  String? loadError;

  // Where the user is.
  ReportStep step = ReportStep.details;

  /// Step 2 starts with "Do you have proof?" until the user attaches a file.
  bool evidenceStarted = false;

  // Step 1 values.
  int? categoryId;
  final TextEditingController categoryOther = TextEditingController();
  /// The date and the time are picked separately; [incidentAt] is set once
  /// both are there. It is kept in local time and sent in UTC, so the
  /// server stores the moment that was picked.
  DateTime? incidentAt;
  DateTime? incidentDate;
  TimeOfDay? incidentTime;
  final TextEditingController description = TextEditingController();
  int? cityId;
  String? platform;
  final TextEditingController platformOther = TextEditingController();
  final TextEditingController contact = TextEditingController();
  String? ewallet;
  final TextEditingController ewalletOther = TextEditingController();
  final TextEditingController suspectName = TextEditingController();
  final TextEditingController suspectLink = TextEditingController();
  final TextEditingController amount = TextEditingController();

  /// Field key (same keys as the server's `fields`) -> message.
  Map<String, String> fieldErrors = {};
  bool showMissingBanner = false;

  // Step 2 values.
  final TextEditingController evidenceNote = TextEditingController();
  final List<EvidenceItem> evidence = [];
  final Map<int, List<int>> _bytes = {};
  EvidenceNotice? notice;

  /// Set when a permission is off: true = camera, false = photos and files.
  bool? permissionDeniedCamera;

  // Saving and submitting.
  String? draftId;
  bool isBusy = false;
  String? submitError;
  SubmissionResult? result;
  int _nextLocalId = 1;
  bool _disposed = false;

  // ---- derived -----------------------------------------------------------

  IncidentCategory? get category {
    for (final IncidentCategory c in meta?.categories ?? const []) {
      if (c.id == categoryId) return c;
    }
    return null;
  }

  CityOption? get city {
    for (final CityOption c in meta?.cities ?? const []) {
      if (c.id == cityId) return c;
    }
    return null;
  }

  bool get isOtherCategory => category?.requiresSpecification ?? false;
  bool get isOtherPlatform => platform == 'Other';
  bool get isOtherEwallet => ewallet == 'Other (please specify)';
  bool get isUploading =>
      evidence.any((e) => e.state == EvidenceState.uploading);
  bool get hasFailedUpload =>
      evidence.any((e) => e.state == EvidenceState.failed);
  int get uploadedCount =>
      evidence.where((e) => e.state == EvidenceState.uploaded).length;

  /// "Online shopping scam", or what the user typed for Other.
  String get categoryLabel => isOtherCategory && categoryOther.text.trim().isNotEmpty
      ? 'Other: ${categoryOther.text.trim()}'
      : category?.name ?? '';
  String get platformLabel => isOtherPlatform && platformOther.text.trim().isNotEmpty
      ? platformOther.text.trim()
      : platform ?? '';
  String get ewalletLabel => isOtherEwallet
      ? ewalletOther.text.trim()
      : (ewallet == null || ewallet == 'No e-wallet used' ? '' : ewallet!);

  // ---- loading -----------------------------------------------------------

  /// Loads the choices and, the first time, the draft or the chosen type.
  /// The form shows only after both, so it never flashes empty.
  Future<void> load() async {
    loadError = null;
    _notify();
    try {
      final ReportFormMeta loaded = meta ?? await Slot2Api.meta();
      if (!_requestApplied) {
        await _applyRequest(loaded);
        _requestApplied = true;
      }
      meta = loaded;
    } on AppException catch (e) {
      loadError = e.message;
    } catch (_) {
      loadError = 'Something went wrong. Please try again.';
    }
    _notify();
  }

  Future<void> _applyRequest(ReportFormMeta choices) async {
    final String? id = request?.draftId;
    if (id != null && id.isNotEmpty) {
      _fillFromDraft(await Slot2Api.getDraft(id), choices);
      return;
    }
    // The user can still change the type the guide chose.
    final String wanted = request?.category?.trim().toLowerCase() ?? '';
    if (wanted.isEmpty) return;
    for (final IncidentCategory c in choices.categories) {
      if (c.name.trim().toLowerCase() == wanted) {
        categoryId = c.id;
        return;
      }
    }
  }

  static int? _int(Object? value) =>
      value is num ? value.toInt() : int.tryParse('${value ?? ''}');

  static String _text(Object? value) => value == null ? '' : '$value';

  /// Puts a saved draft (GET /api/slot2/drafts/:id) back into the form,
  /// with its files already uploaded.
  void _fillFromDraft(Map<String, dynamic> json, ReportFormMeta choices) {
    final Map<String, dynamic> r =
        (json['report'] as Map?)?.cast<String, dynamic>() ?? const {};
    draftId = r['report_id'] as String?;
    categoryId = _int(r['category_id']);
    categoryOther.text = _text(r['category_other_text']);
    incidentAt = DateTime.tryParse(_text(r['incident_at']))?.toLocal();
    if (incidentAt != null) {
      incidentDate = DateUtils.dateOnly(incidentAt!);
      incidentTime = TimeOfDay.fromDateTime(incidentAt!);
    }
    description.text = _text(r['description']);
    cityId = _int(r['city_id']);
    platform = r['incident_platform'] as String?;
    platformOther.text = _text(r['platform_other_text']);
    // Stored as digits; shown the way it is typed, as 0917 123 4567.
    contact.text = PhPhone.format(_text(r['suspect_contact_number']));
    final String wallet = _text(r['ewallet_provider']);
    if (wallet.isNotEmpty) {
      if (choices.ewallets.contains(wallet)) {
        ewallet = wallet;
      } else {
        ewallet = 'Other (please specify)';
        ewalletOther.text = wallet;
      }
    }
    suspectName.text = _text(r['suspect_name']);
    suspectLink.text = _text(r['suspect_link']);
    amount.text = _text(r['amount_lost']);
    evidenceNote.text = _text(r['evidence_note']);
    for (final Object? file in (json['evidence'] as List?) ?? const []) {
      final Map<String, dynamic> f = (file! as Map).cast<String, dynamic>();
      evidence.add(
        EvidenceItem(
          localId: _nextLocalId++,
          name: _text(f['file_name']),
          type: _text(f['file_type']),
          sizeBytes: _int(f['file_size_bytes']) ?? 0,
          state: EvidenceState.uploaded,
          progress: 1,
          serverId: f['evidence_id'] as String?,
        ),
      );
    }
    evidenceStarted = evidence.isNotEmpty;
  }

  // ---- step 1 ------------------------------------------------------------

  void update(VoidCallback change) {
    change();
    _notify();
  }

  void clearError(String key) {
    if (fieldErrors.remove(key) != null) {
      if (fieldErrors.isEmpty) showMissingBanner = false;
      _notify();
    }
  }

  /// Sets the day it happened. The time stays if it was picked already.
  void setIncidentDate(DateTime date) {
    update(() {
      incidentDate = DateUtils.dateOnly(date);
      _combineIncidentAt();
    });
    clearError('incidentAt');
  }

  /// Sets the time it happened.
  void setIncidentTime(TimeOfDay time) {
    update(() {
      incidentTime = time;
      _combineIncidentAt();
    });
    clearError('incidentAt');
  }

  void _combineIncidentAt() {
    final DateTime? date = incidentDate;
    final TimeOfDay? time = incidentTime;
    incidentAt = date == null || time == null
        ? null
        : DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  /// Early version of the server's rules. Returns the errors found.
  Map<String, String> validateDetails() {
    final Map<String, String> e = {};
    if (category == null) {
      e['categoryId'] = 'Select the incident type.';
    } else if (isOtherCategory && categoryOther.text.trim().isEmpty) {
      e['categoryOther'] = 'Enter the incident type.';
    }
    if (incidentDate == null && incidentTime == null) {
      e['incidentAt'] = 'Tell us when it happened.';
    } else if (incidentDate == null) {
      e['incidentAt'] = 'Choose the date it happened.';
    } else if (incidentTime == null) {
      e['incidentAt'] = 'Choose the time it happened.';
    } else if (incidentAt!.isAfter(DateTime.now().add(const Duration(minutes: 5)))) {
      e['incidentAt'] = DateUtils.isSameDay(incidentAt, DateTime.now())
          ? 'The time cannot be later than now.'
          : 'The date cannot be in the future.';
    }
    if (description.text.trim().length < descriptionMin) {
      e['description'] = 'Add at least $descriptionMin characters.';
    }
    if (city == null) e['cityId'] = 'Select where it happened.';
    if (isOtherPlatform && platformOther.text.trim().isEmpty) {
      e['platformOther'] = 'Enter the platform.';
    }
    if (isOtherEwallet && ewalletOther.text.trim().isEmpty) {
      e['ewalletOther'] = 'Enter the e-wallet name, or choose No e-wallet used.';
    }
    final String? contactError = PhPhone.error(contact.text);
    if (contactError != null) e['suspectContact'] = contactError;
    if (amount.text.trim().isNotEmpty && _amountValue() == null) {
      e['amountLost'] = 'Enter a valid amount.';
    }
    return e;
  }

  double? _amountValue() {
    final String t = amount.text.replaceAll(',', '').replaceAll('₱', '').trim();
    if (t.isEmpty) return null;
    final double? v = double.tryParse(t);
    return v == null || v < 0 ? null : v;
  }

  Map<String, dynamic> toJson() => {
    'categoryId': categoryId,
    'categoryOther': isOtherCategory ? categoryOther.text : null,
    'incidentAt': incidentAt?.toUtc().toIso8601String(),
    'description': description.text,
    'cityId': cityId,
    'platform': platform,
    'platformOther': isOtherPlatform ? platformOther.text : null,
    // One stored form (09171234567), so Related Incidents can match it.
    'suspectContact': PhPhone.normalize(contact.text) ?? contact.text,
    'ewallet': isOtherEwallet ? ewalletOther.text : ewallet,
    'suspectName': suspectName.text,
    'suspectLink': suspectLink.text,
    'amountLost': _amountValue(),
    'evidenceNote': evidenceNote.text,
  };

  /// Continue on step 1: check, save the draft, open step 2.
  Future<void> continueFromDetails() async {
    fieldErrors = validateDetails();
    showMissingBanner = fieldErrors.isNotEmpty;
    if (fieldErrors.isNotEmpty) {
      _notify();
      return;
    }
    if (!await _saveDraft()) return;
    step = ReportStep.evidence;
    _notify();
  }

  /// Saves what is filled in so far. Returns true when it was saved.
  Future<bool> saveAsDraft() => _saveDraft(showError: true);

  Future<bool> _saveDraft({bool showError = true}) async {
    if (isBusy) return false;
    isBusy = true;
    submitError = null;
    _notify();
    try {
      draftId = await Slot2Api.saveDraft(draftId, toJson());
      return true;
    } on Slot2Exception catch (e) {
      if (e.fields.isNotEmpty) {
        fieldErrors = e.fields;
        showMissingBanner = true;
        step = ReportStep.details;
      }
      if (showError) submitError = e.message;
      return false;
    } on AppException catch (e) {
      if (showError) submitError = e.message;
      return false;
    } finally {
      isBusy = false;
      _notify();
    }
  }

  // ---- step 2: evidence --------------------------------------------------

  void startEvidence() {
    evidenceStarted = true;
    _notify();
  }

  void skipEvidence() {
    step = ReportStep.review;
    _notify();
  }

  Future<void> takePhoto() => _pick(picker.takePhoto);
  Future<void> choosePhotos() => _pick(picker.choosePhotos);
  Future<void> choosePdfs() => _pick(picker.choosePdfs);

  Future<void> _pick(Future<List<PickedEvidence>> Function() chooser) async {
    try {
      final List<PickedEvidence> files = await chooser();
      if (files.isNotEmpty) await addFiles(files);
    } on PickerPermissionDenied catch (e) {
      permissionDeniedCamera = e.camera;
      _notify();
    }
  }

  void dismissPermission() {
    permissionDeniedCamera = null;
    _notify();
  }

  /// Checks each file (type, size, duplicates), then uploads the good ones.
  Future<void> addFiles(List<PickedEvidence> files) async {
    evidenceStarted = true;
    final List<String> rejected = [];
    final List<String> duplicates = [];
    final List<PickedEvidence> good = [];
    for (final PickedEvidence f in files) {
      final String ext = f.name.contains('.') ? f.name.split('.').last.toLowerCase() : '';
      final bool known = _imageExt.contains(ext) || ext == 'pdf';
      if (!known) {
        rejected.add("${f.name}: ${ext.isEmpty ? 'This file type' : '${ext.toUpperCase()} files'} aren’t supported.");
      } else if (f.bytes.length > maxFileBytes) {
        rejected.add('${f.name}: ${(f.bytes.length / (1024 * 1024)).toStringAsFixed(1)} MB is over the 10 MB limit.');
      } else if (evidence.any((e) => e.name == f.name && e.sizeBytes == f.bytes.length) ||
          good.any((g) => g.name == f.name && g.bytes.length == f.bytes.length)) {
        duplicates.add(f.name);
      } else {
        good.add(f);
      }
    }

    if (rejected.isNotEmpty) {
      notice = EvidenceNotice(
        rejected.length == 1
            ? "1 file couldn’t be added"
            : "${rejected.length} files couldn’t be added",
        [...rejected, if (good.isNotEmpty || evidence.isNotEmpty) 'Your other files were kept.'],
      );
    } else if (duplicates.isNotEmpty) {
      notice = EvidenceNotice('File already attached', [
        "${duplicates.first} is already in your list, so it wasn’t added again.",
      ]);
    } else {
      notice = null;
    }
    _notify();
    if (good.isEmpty) return;

    // Uploads need the draft to exist on the server.
    if (draftId == null && !await _saveDraft(showError: false)) {
      notice = const EvidenceNotice("Files couldn’t be uploaded", [
        'Check your connection and try again.',
      ]);
      _notify();
      return;
    }
    for (final PickedEvidence f in good) {
      final String ext = f.name.split('.').last.toLowerCase();
      final EvidenceItem item = EvidenceItem(
        localId: _nextLocalId++,
        name: f.name,
        type: ext == 'pdf' ? 'PDF' : (ext == 'png' ? 'PNG' : 'JPG'),
        sizeBytes: f.bytes.length,
      );
      evidence.add(item);
      _bytes[item.localId] = f.bytes;
      unawaited(_upload(item));
    }
    _notify();
  }

  Future<void> _upload(EvidenceItem item) async {
    item.state = EvidenceState.uploading;
    item.progress = 0;
    _notify();
    try {
      final String id = await Slot2Api.uploadEvidence(
        draftId!,
        item.name,
        _bytes[item.localId]!,
        onProgress: (p) {
          item.progress = p;
          _notify();
        },
        isCancelled: () => item.cancelled,
      );
      if (item.cancelled) {
        // Cancelled while the last bytes were in flight: take it back off the server.
        unawaited(Slot2Api.removeEvidence(draftId!, id).catchError((Object _) {}));
        return;
      }
      item.serverId = id;
      item.state = EvidenceState.uploaded;
      _bytes.remove(item.localId);
    } on Slot2Exception catch (e) {
      if (item.cancelled) return;
      item.state = EvidenceState.failed;
      notice = EvidenceNotice(
        "1 file couldn’t be uploaded",
        [
          e.isNetwork
              ? '${item.name} failed because your connection dropped. Check your signal and try again.'
              : '${item.name} failed: ${e.message}',
        ],
      );
    }
    _notify();
  }

  void retry(EvidenceItem item) {
    notice = null;
    unawaited(_upload(item));
  }

  /// Retry every failed upload (bottom button).
  void retryFailed() {
    notice = null;
    for (final EvidenceItem i in evidence.where((e) => e.state == EvidenceState.failed).toList()) {
      unawaited(_upload(i));
    }
  }

  /// Cancel an upload in progress.
  void cancelUpload(EvidenceItem item) {
    item.cancelled = true;
    evidence.remove(item);
    _bytes.remove(item.localId);
    _notify();
  }

  Future<void> removeFile(EvidenceItem item) async {
    evidence.remove(item);
    _bytes.remove(item.localId);
    notice = null;
    _notify();
    if (item.serverId != null && draftId != null) {
      try {
        await Slot2Api.removeEvidence(draftId!, item.serverId!);
      } catch (_) {
        // Not on the server any more or offline: the file stays hidden here
        // and is harmless on the server (draft only).
      }
    }
  }

  void continueToReview({bool dropFailed = false}) {
    if (dropFailed) {
      evidence.removeWhere((e) => e.state == EvidenceState.failed);
    }
    notice = null;
    step = ReportStep.review;
    _notify();
  }

  /// True when nothing was typed or chosen yet (leaving needs no question).
  bool get isEmptyForm =>
      draftId == null &&
      categoryId == null &&
      description.text.trim().isEmpty &&
      evidence.isEmpty;

  /// Leave without saving: a draft already created on the server is deleted.
  Future<void> discard() async {
    final String? id = draftId;
    if (id == null) return;
    try {
      await Slot2Api.deleteDraft(id);
    } catch (_) {
      // Offline: the draft stays in My Reports > Drafts and can be deleted there.
    }
  }

  // ---- navigation --------------------------------------------------------

  /// Back arrow. Returns false when the flow should close.
  bool back() {
    switch (step) {
      case ReportStep.evidence:
        step = ReportStep.details;
      case ReportStep.review:
        step = ReportStep.evidence;
      case ReportStep.failed:
        step = ReportStep.review;
      case ReportStep.details:
      case ReportStep.submitted:
        return false;
    }
    _notify();
    return true;
  }

  void goTo(ReportStep s) {
    step = s;
    _notify();
  }

  // ---- step 3: submit ----------------------------------------------------

  /// Saves the latest edits, then submits. On a connection failure the
  /// "couldn’t submit" screen opens and the report stays a draft.
  Future<void> submit() async {
    if (isBusy) return;
    final Map<String, String> early = validateDetails();
    if (early.isNotEmpty) {
      fieldErrors = early;
      showMissingBanner = true;
      step = ReportStep.details;
      _notify();
      return;
    }
    isBusy = true;
    submitError = null;
    _notify();
    try {
      draftId = await Slot2Api.saveDraft(draftId, toJson());
      result = await Slot2Api.submit(draftId!);
      step = ReportStep.submitted;
    } on Slot2Exception catch (e) {
      if (e.fields.isNotEmpty) {
        fieldErrors = e.fields;
        showMissingBanner = true;
        step = ReportStep.details;
      } else {
        submitError = e.message;
        step = ReportStep.failed;
      }
    } catch (_) {
      submitError = 'Something went wrong while sending it.';
      step = ReportStep.failed;
    } finally {
      isBusy = false;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    for (final TextEditingController c in [
      categoryOther, description, platformOther, contact, ewalletOther,
      suspectName, suspectLink, amount, evidenceNote,
    ]) {
      c.dispose();
    }
    super.dispose();
  }
}
