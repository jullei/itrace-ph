import 'package:flutter/widgets.dart';

import '../../shared/utils/app_exception.dart';
import '../../shared/utils/personnel_tabs.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../models/access_log_entry.dart';
import '../models/access_permission.dart';
import '../models/case_report.dart';
import '../models/evidence_access.dart';
import '../models/evidence_record.dart';
import '../services/evidence_access_source.dart';

/// Handles Figma 6.10 Manage Evidence & Access.
///
/// Officer switches change this screen only: nothing is saved, enforced or
/// logged, and opening a file adds nothing to the access log.
///
/// NOT PROTECTED: real authentication must guard this page before release.
class EvidenceAccessController extends ChangeNotifier {
  EvidenceAccessController(
    NavigatorState navigator,
    this.access, {
    DateTime Function()? clock,
    EvidenceAccessSource? source,
  }) : _navigator = navigator,
       _tabs = PersonnelTabs(navigator),
       _clock = clock ?? DateTime.now,
       _source = source ?? evidenceAccessSource;

  final EvidenceAccessSource _source;

  final NavigatorState _navigator;
  final PersonnelTabs _tabs;
  final DateTime Function() _clock;
  final EvidenceAccess access;

  /// Switches changed on this screen and not saved yet, by permission id.
  final Map<String, bool> _changed = {};

  /// Switches saved on the server during this visit.
  final Map<String, bool> _saved = {};
  bool _isOpening = false;
  bool _isSaving = false;
  bool _isDisposed = false;

  /// Figma: for example "ITP-2026-0131 · Fake loan app: upfront fee".
  String get subtitle => '${access.reportReference} · ${access.reportTitle}';

  bool canOpen(AccessPermission permission) =>
      _changed[permission.id] ??
      _saved[permission.id] ??
      permission.canOpen;

  bool _savedValue(AccessPermission p) => _saved[p.id] ?? p.canOpen;

  /// Whether a switch differs from what is saved.
  bool get hasChanges => access.permissions.any(
    (p) => !p.isFixed && canOpen(p) != _savedValue(p),
  );

  bool get isSaving => _isSaving;

  /// Saves the changed switches. Completes with true when they were saved;
  /// with false, after calling [onError], when they could not be.
  Future<bool> save({void Function(String message)? onError}) async {
    if (_isSaving || !hasChanges) return false;
    final Map<String, bool> pending = {
      for (final AccessPermission p in access.permissions)
        if (!p.isFixed && canOpen(p) != _savedValue(p)) p.id: canOpen(p),
    };
    _isSaving = true;
    notifyListeners();
    try {
      await _source.saveAccess(access.reportReference, pending);
    } on AppException catch (e) {
      _isSaving = false;
      if (!_isDisposed) {
        notifyListeners();
        onError?.call(e.message);
      }
      return false;
    }
    _isSaving = false;
    _saved.addAll(pending);
    _changed.clear();
    if (!_isDisposed) notifyListeners();
    return true;
  }

  /// Flips an officer's switch on this screen. Fixed ones do not change.
  void toggle(AccessPermission permission) {
    if (permission.isFixed) return;
    _changed[permission.id] = !canOpen(permission);
    notifyListeners();
  }

  /// Opens a file's preview. A double tap opens it once. Nothing is logged.
  Future<void> openFile(
    EvidenceRecord file, {
    required Future<void> Function(EvidenceRecord file) show,
  }) async {
    if (_isOpening) return;
    _isOpening = true;
    try {
      await show(file);
    } finally {
      _isOpening = false;
    }
  }

  /// "Today, 10:40", or "Nov 20, 16:12" on another day.
  String timeLabel(AccessLogEntry entry) {
    final DateTime now = _clock();
    final DateTime at = entry.at;
    final String time =
        '${at.hour.toString().padLeft(2, '0')}:'
        '${at.minute.toString().padLeft(2, '0')}';
    final bool isToday =
        at.year == now.year && at.month == now.month && at.day == now.day;
    return isToday
        ? 'Today, $time'
        : '${CaseReport.months[at.month - 1]} ${at.day}, $time';
  }

  void goBack() => _navigator.maybePop();

  void openTab(PersonnelTab tab) => _tabs.open(tab);

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
