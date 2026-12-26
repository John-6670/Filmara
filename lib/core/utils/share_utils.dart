import 'package:android_intent_plus/android_intent.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/models/media/media_detail.dart';
import '../../presentation/widgets/app_snackbar.dart';

/// Formats a Persian share card text for a movie or series.
String buildShareMediaText(MediaDetail media) {
  final buffer = StringBuffer();
  buffer.writeln(media.title);

  if (media.titleFa != null && media.titleFa!.trim().isNotEmpty) {
    buffer.writeln(media.titleFa!.trim());
  }

  final metaParts = <String>[
    if (media.year != null && media.year!.trim().isNotEmpty)
      'سال: ${media.year!.trim()}',
    if (media.rating != null && media.rating!.trim().isNotEmpty)
      'امتیاز IMDb: ${media.rating!.trim()}',
  ];
  if (metaParts.isNotEmpty) {
    buffer.writeln(metaParts.join(' | '));
  }

  if (media.genres.isNotEmpty) {
    buffer.writeln('ژانر: ${media.genres.join('، ')}');
  }

  final rawSynopsis = media.synopsis?.trim() ?? '';
  if (rawSynopsis.isNotEmpty) {
    const maxLen = 160;
    final snippet = rawSynopsis.length > maxLen
        ? '${rawSynopsis.substring(0, maxLen).trim()}...'
        : rawSynopsis;
    buffer.writeln();
    buffer.writeln(snippet);
  }

  if (media.url.trim().isNotEmpty) {
    buffer.writeln();
    buffer.write(media.url.trim());
  }

  return buffer.toString().trim();
}

Future<void> shareMediaCard(BuildContext context, MediaDetail media) async {
  final text = buildShareMediaText(media);

  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    try {
      final intent = AndroidIntent(
        action: 'android.intent.action.SEND',
        type: 'text/plain',
        arguments: <String, dynamic>{
          'android.intent.extra.SUBJECT': media.title,
          'android.intent.extra.TEXT': text,
        },
      );
      await intent.launch();
      return;
    } catch (_) {
      // Fall through to clipboard fallback.
    }
  }

  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) {
    AppSnackBar.showInfo(context, 'مشخصات کپی شد');
  }
}
