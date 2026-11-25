/// Fixed values used across the app.
abstract final class AppConstants {
  static const String appName = 'iTrace PH';

  /// The app name as drawn in the Figma logo.
  static const String brandName = 'iTracePH';
  static const String versionLabel =
      'Version 1.0.0 · Reporting User & Authorized Personnel';

  /// How long the Splash screen stays visible. Not specified in Figma.
  static const Duration splashDuration = Duration(seconds: 2);

  // Spacing and sizes.
  static const double spacingSmall = 8;
  static const double spacingMedium = 16;
  static const double spacingLarge = 24;

  // From Figma.
  static const double screenPadding = 21.1;
  static const double personnelPadding = 16;
  static const double buttonHeight = 50.64;
  static const double buttonRadius = 12;
}
