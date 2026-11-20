import 'package:url_launcher/url_launcher.dart';

import 'app_logger.dart';
import 'app_messenger.dart';

/// Opens [uri] in the external browser, with a Snackbar if that fails.
Future<void> openLink(Uri uri) async {
  try {
    if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
  } catch (e) {
    appLogger.logRed('openLink failed: $e');
  }
  AppMessenger.showError('Could not open the link');
}
