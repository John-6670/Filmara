import 'package:android_intent_plus/android_intent.dart';
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

import '../constants/app_constants.dart';
import '../services/app_settings_service.dart';

String resolveImage(String? p) {
  if (p == null) return '';
  final trimmed = p.trim();
  if (trimmed.isEmpty) return '';
  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
    final uri = Uri.tryParse(trimmed);
    if (uri != null &&
        (uri.host == 'www.f2mx.top' || uri.host == 'f2mx.top') &&
        uri.path.startsWith('/wp-content/')) {
      return '${AppConstants.cdnUrl}${uri.path}';
    }
    return trimmed;
  }
  final path = trimmed.startsWith('/') ? trimmed : '/$trimmed';
  return '${AppConstants.cdnUrl}$path';
}

String decodeEntities(String input) {
  if (input.isEmpty) return input;
  var result = input
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&apos;', "'")
      .replaceAll('&nbsp;', ' ');

  // Hex numeric entities: &#x2019;
  result = result.replaceAllMapped(
    RegExp(r'&#[xX]([0-9a-fA-F]+);'),
    (m) {
      final code = int.tryParse(m.group(1)!, radix: 16);
      if (code == null || code < 0 || code > 0x10FFFF) return m.group(0)!;
      return String.fromCharCode(code);
    },
  );

  // Decimal numeric entities: &#8217;, &#8211;, &#038;
  result = result.replaceAllMapped(
    RegExp(r'&#(\d+);'),
    (m) {
      final code = int.tryParse(m.group(1)!);
      if (code == null || code < 0 || code > 0x10FFFF) return m.group(0)!;
      return String.fromCharCode(code);
    },
  );

  return result;
}

String persianToLatinDigits(String input) {
  const persian = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
  const arabic = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  var out = input;
  for (var i = 0; i < 10; i++) {
    out = out.replaceAll(persian[i], '$i').replaceAll(arabic[i], '$i');
  }
  return out;
}

String? packageNameForExternalPlayer(ExternalPlayerOption player) {
  switch (player) {
    case ExternalPlayerOption.system:
      return null;
    case ExternalPlayerOption.kmplayer:
      return 'com.kmplayer';
    case ExternalPlayerOption.vlc:
      return 'org.videolan.vlc';
    case ExternalPlayerOption.mxplayer:
      return 'com.mxtech.videoplayer.pro';
  }
}

/// Returns the ordered list of Android package names to try for [player].
List<String> candidatePackagesForExternalPlayer(ExternalPlayerOption player) {
  switch (player) {
    case ExternalPlayerOption.system:
      return const [];
    case ExternalPlayerOption.kmplayer:
      return const ['com.kmplayer'];
    case ExternalPlayerOption.vlc:
      return const ['org.videolan.vlc'];
    case ExternalPlayerOption.mxplayer:
      return const [
        'com.mxtech.videoplayer.pro',
        'com.mxtech.videoplayer.ad',
      ];
  }
}

/// Opens [videoUrl] in the chosen external [player].
/// Returns `true` if the requested player (or system handler on desktop/web)
/// launched cleanly, or `false` if it had to fall back or failed.
Future<bool> openInExternalPlayer(
  String? videoUrl,
  ExternalPlayerOption player,
) async {
  if (videoUrl == null || videoUrl.trim().isEmpty) return false;
  final trimmed = videoUrl.trim();

  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    final packages = candidatePackagesForExternalPlayer(player);
    for (final pkg in packages) {
      try {
        final intent = AndroidIntent(
          action: 'android.intent.action.VIEW',
          data: trimmed,
          package: pkg,
          type: 'video/*',
        );
        await intent.launch();
        return true;
      } catch (e) {
        debugPrint('Failed to launch $pkg: $e');
      }
    }

    // Fallback to generic system video chooser
    try {
      final fallbackIntent = AndroidIntent(
        action: 'android.intent.action.VIEW',
        data: trimmed,
        type: 'video/*',
      );
      await fallbackIntent.launch();
      return player == ExternalPlayerOption.system;
    } catch (e) {
      debugPrint('Failed to launch system video chooser: $e');
      return false;
    }
  }

  try {
    final uri = Uri.parse(trimmed);
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (e) {
    debugPrint('Failed to launch external URL: $e');
    return false;
  }
}

Future<void> openInKMPlayer(String? videoUrl) async {
  await openInExternalPlayer(videoUrl, ExternalPlayerOption.kmplayer);
}
