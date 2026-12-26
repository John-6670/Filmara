import 'package:android_intent_plus/android_intent.dart';
import 'package:flutter/foundation.dart';

import '../constants/app_constants.dart';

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

Future<void> openInKMPlayer(String? videoUrl) async {
  if (videoUrl == null) return;

  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    try {
      final intent = AndroidIntent(
        action: 'android.intent.action.VIEW',
        data: videoUrl,
        package: 'com.kmplayer',
        type: 'video/*',
      );
      await intent.launch();
    } catch (e) {
      try {
        final parsed = Uri.parse(videoUrl);
        final intentUri = Uri.parse(
          'intent://${parsed.host}${parsed.path}#'
          'Intent;action=android.intent.action.VIEW;'
          'scheme=https;'
          'type=video/*;'
          'package=com.kmplayer;end;',
        );

        final intent = AndroidIntent(
          action: 'android.intent.action.VIEW',
          data: intentUri.toString(),
        );
        await intent.launch();
      } catch (e2) {
        debugPrint('Failed to launch KMPlayer: $e2');
      }
    }
  }
}
