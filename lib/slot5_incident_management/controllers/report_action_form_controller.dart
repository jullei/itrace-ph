import '../../shared/utils/base_controller.dart';
import '../models/report_action_models.dart';
import '../services/report_action_source.dart';

/// Runs one action form (Request Information, Reject, Resolve).
///
/// [succeeded] turns true only after the server answered success, so a
/// screen can show "done" text only then. Loading and errors come from
/// BaseController.runAction; an error carries the API's own message.
class ReportActionFormController extends BaseController {
  ReportActionFormController({this._source = reportActionSource});

  final ReportActionSource _source;

  ActionOutcome? _outcome;
  List<RejectionReason> _reasons = const [];

  /// The server's answer, once the action succeeded.
  ActionOutcome? get outcome => _outcome;

  bool get succeeded => _outcome != null;

  /// Only for the Reject form; empty until [loadReasons] finished.
  List<RejectionReason> get reasons => _reasons;

  Future<bool> loadReasons() => runAction(() async {
    _reasons = await _source.rejectionReasons();
  });

  /// Sends the action. Does nothing if one is already running or it already
  /// succeeded (so a double tap cannot send it twice).
  Future<bool> submit(
    Future<ActionOutcome> Function(ReportActionSource source) action,
  ) async {
    if (succeeded) return true;
    return runAction(() async {
      _outcome = await action(_source);
    });
  }
}
