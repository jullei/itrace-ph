import '../../shared/utils/app_exception.dart';

/// Why a Slot 3 call failed, when the screen has to react in a special way.
enum TrackingFailure {
  /// The 15-minute session ended (401). Show "Session expired" and Log in again.
  sessionExpired,

  /// The report is not the signed-in user's (403). Show Access Blocked.
  accessBlocked,

  /// The account was suspended (403). Open the Account suspended page.
  accountSuspended,

  /// The report is no longer Needs More Information (409).
  noLongerNeeded,

  /// The response deadline has passed (409).
  deadlinePassed,

  /// The report is already past Submitted (409).
  cannotWithdraw,

  /// No internet connection, a timeout or a server error.
  connection,

  /// Anything else.
  other,
}

/// An [AppException] that also says what went wrong, so a controller can
/// pick the right screen. Services throw it; views never see it.
class TrackingException extends AppException {
  const TrackingException(
    this.failure, [
    super.message = 'Something went wrong. Please try again.',
  ]);

  final TrackingFailure failure;
}
