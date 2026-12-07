import 'package:flutter/widgets.dart';

import '../../shared/utils/app_exception.dart';
import '../models/addable_report.dart';
import '../models/incident_case.dart';
import '../services/add_report_source.dart';
import '../services/incident_case_source.dart';

/// Handles Add Report: search the Verified reports, then add one to a case.
///
/// NOT PROTECTED: the server checks the officer, the city and the status.
class AddReportController extends ChangeNotifier {
  AddReportController(
    this.caseNumber, {
    AddReportSource source = const AddReportSource(),
  }) : _source = source;

  final String caseNumber;
  final AddReportSource _source;

  List<AddableReport> _reports = const [];
  bool _isLoading = false;
  bool _isDisposed = false;
  String? _error;
  String? _adding;

  /// Only the newest search may show its result.
  int _searchId = 0;

  List<AddableReport> get reports => _reports;
  bool get isLoading => _isLoading;

  /// A message safe to show, or null.
  String? get error => _error;

  /// The reference being added right now, or null.
  String? get adding => _adding;

  Future<void> search(String query) async {
    final int id = ++_searchId;
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final List<AddableReport> found = await _source.search(
        caseNumber,
        query,
      );
      if (id != _searchId || _isDisposed) return;
      _reports = found;
    } on AppException catch (e) {
      if (id != _searchId || _isDisposed) return;
      _reports = const [];
      _error = e.message;
    }
    _isLoading = false;
    notifyListeners();
  }

  /// Adds [reference]. Returns the updated case, or null with [error] set.
  /// A second tap while one is running does nothing.
  Future<IncidentCase?> add(String reference) async {
    if (_adding != null) return null;
    _adding = reference;
    _error = null;
    notifyListeners();
    try {
      final IncidentCase updated = await _source.add(caseNumber, reference);
      final IncidentCaseSource cases = incidentCaseSource;
      if (cases is HttpIncidentCaseSource) cases.store(updated);
      return updated;
    } on AppException catch (e) {
      _error = e.message;
      return null;
    } finally {
      _adding = null;
      if (!_isDisposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
