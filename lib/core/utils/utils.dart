import 'package:android_intent_plus/android_intent.dart';
import 'package:flutter/foundation.dart';

Future<void> openInKMPlayer(String? videoUrl) async {
  debugPrint('hi');

  if (videoUrl == null) return;
  debugPrint('hi');


  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    try {
      // Method 1: Using the same intent:// URI (very close to your web version)
      final intent = AndroidIntent(
        action: "android.intent.action.VIEW",
        data: videoUrl,
        package: "com.kmplayer",           // Target KMPlayer
        type: "video/*",
      );
      await intent.launch();

    } catch (e) {
      // Fallback: Try the full intent URI like on web
      try {
        final intentUri = Uri.parse(
            'intent://${Uri.parse(videoUrl).host}${Uri.parse(videoUrl).path}#'
                'Intent;action=android.intent.action.VIEW;'
                'scheme=https;'
                'type=video/*;'
                'package=com.kmplayer;end;'
        );

        final intent = AndroidIntent(
          action: "android.intent.action.VIEW",
          data: intentUri.toString(),
        );
        await intent.launch();
      } catch (e2) {
        // Final fallback: copy to clipboard
        // You can use clipboard package or Flutter's built-in
        // await _copyToClipboard(videoUrl);
      }
    }
  }
}