import 'package:flutter/foundation.dart';

/// Builds the app-store links shown by the native share sheet.
class AppShareMessage {
  const AppShareMessage._();

  static const String appleUrl =
      'https://apps.apple.com/us/app/showmyname-display/id6758596742';
  static const String googleUrl =
      'https://play.google.com/store/apps/details?id=com.liisgo.showmyname&pcampaignid=web_share';

  static String forPlatform(TargetPlatform platform) {
    const introduction = '✨ ShowMyName ✨\n\n'
        'Turn your phone into a digital sign.\n'
        'Perfect for events, airports, and concerts.\n\n'
        'Convierte tu teléfono en un letrero digital.\n'
        'Ideal para eventos, aeropuertos y conciertos.\n\n'
        'Download / Descárgala:';

    if (platform == TargetPlatform.iOS) {
      return '$introduction\n'
          'iOS: $appleUrl';
    }

    return '$introduction\n'
        'iOS: $appleUrl\n'
        'Android: $googleUrl';
  }
}
