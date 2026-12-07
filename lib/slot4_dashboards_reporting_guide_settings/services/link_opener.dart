import 'package:url_launcher/url_launcher.dart';

/// Opens [link] outside the app (browser or mail app). Completes with false
/// when nothing could open it.
typedef LinkOpener = Future<bool> Function(Uri link);

Future<bool> _openOutsideTheApp(Uri link) async {
  try {
    return await launchUrl(link, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}

/// How the app opens outside links (Final Paper 2.3.4.2: links to outside
/// websites open outside the app). Tests replace it.
LinkOpener linkOpener = _openOutsideTheApp;
