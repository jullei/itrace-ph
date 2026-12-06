import '../../shared/utils/base_controller.dart';
import '../models/report_action_models.dart';
import '../services/report_action_source.dart';

/// Loads one report's status history.
class ReportHistoryController extends BaseController {
  ReportHistoryController(this.reference, {this._source = reportActionSource});

  final String reference;
  final ReportActionSource _source;

  List<HistoryEntry> _entries = const [];

  /// Oldest first, as the server returned them.
  List<HistoryEntry> get entries => _entries;

  Future<bool> load() => runAction(() async {
    _entries = await _source.history(reference);
  });
}
