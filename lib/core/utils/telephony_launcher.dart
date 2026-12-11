import 'package:url_launcher/url_launcher.dart';

abstract class TelephonyLauncher {
  Future<bool> canLaunch(Uri uri);
  Future<bool> launch(Uri uri);
}

class UrlLauncherTelephonyLauncher implements TelephonyLauncher {
  const UrlLauncherTelephonyLauncher();

  @override
  Future<bool> canLaunch(Uri uri) {
    return canLaunchUrl(uri);
  }

  @override
  Future<bool> launch(Uri uri) {
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
