import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../constants/app_constants.dart';
import '../platform/platform_bridge.dart';
import '../services/app_settings_service.dart';
import '../theme/app_theme.dart';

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

  result = result.replaceAllMapped(
    RegExp(r'&#[xX]([0-9a-fA-F]+);'),
    (m) {
      final code = int.tryParse(m.group(1)!, radix: 16);
      if (code == null || code < 0 || code > 0x10FFFF) return m.group(0)!;
      return String.fromCharCode(code);
    },
  );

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

/// Opens [videoUrl] (or local file path) in the chosen external player.
/// On Android, uses the native MethodChannel (`PlatformBridge.openVideo`).
/// On Windows, launches the detected player exe directly via `Process.start`
/// and NEVER falls back to the browser for remote video links.
/// Returns `true` if playback launched cleanly.
Future<bool> openVideoInExternalPlayer(
  BuildContext? context,
  String? videoUrl, {
  required PlayerChoice choice,
  List<ScannedPlayer> scannedPlayers = const [],
  String? title,
}) async {
  if (videoUrl == null || videoUrl.trim().isEmpty) return false;
  final trimmed = videoUrl.trim();

  // Android native intent launch
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    if (!choice.isAsk && choice.id != null) {
      final res = await PlatformBridge.openVideo(
        urlOrPath: trimmed,
        package: choice.id,
        title: title,
      );
      if (res == OpenVideoResult.ok) return true;
      // Fallback to generic system chooser
      final fallback = await PlatformBridge.openVideo(
        urlOrPath: trimmed,
        title: title,
      );
      return fallback == OpenVideoResult.ok;
    }
    final res = await PlatformBridge.openVideo(
      urlOrPath: trimmed,
      title: title,
    );
    return res == OpenVideoResult.ok;
  }

  // Windows direct executable launch (never open browser for video URLs)
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows) {
    final players = scannedPlayers.isNotEmpty
        ? scannedPlayers
        : await PlatformBridge.listVideoPlayers();

    if (choice.isAsk) {
      if (players.isEmpty) {
        final isRemote =
            trimmed.startsWith('http://') || trimmed.startsWith('https://');
        if (!isRemote) {
          final res = await PlatformBridge.openVideo(urlOrPath: trimmed);
          return res == OpenVideoResult.ok;
        }
        if (context != null && context.mounted) {
          await _showNoWindowsPlayerDialog(context, trimmed);
        }
        return false;
      }

      if (context != null && context.mounted) {
        final selected = await _showWindowsPlayerPickerDialog(
          context,
          players,
          trimmed,
        );
        if (selected == null) return false;
        if (selected == '__copy__') {
          await Clipboard.setData(ClipboardData(text: trimmed));
          return false;
        }
        final res = await PlatformBridge.openVideo(
          urlOrPath: trimmed,
          package: selected,
        );
        if (res == OpenVideoResult.ok) return true;
      } else {
        final res = await PlatformBridge.openVideo(
          urlOrPath: trimmed,
          package: players.first.id,
        );
        return res == OpenVideoResult.ok;
      }
      return false;
    }

    final res = await PlatformBridge.openVideo(
      urlOrPath: trimmed,
      package: choice.id,
    );
    if (res == OpenVideoResult.ok) return true;

    if (res == OpenVideoResult.notFound && players.isNotEmpty) {
      final fallback = await PlatformBridge.openVideo(
        urlOrPath: trimmed,
        package: players.first.id,
      );
      if (fallback == OpenVideoResult.ok) return true;
    }

    if (context != null && context.mounted) {
      await _showNoWindowsPlayerDialog(context, trimmed);
    }
    return false;
  }

  // Web / iOS / macOS
  try {
    final uri = Uri.parse(trimmed);
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (e) {
    debugPrint('Failed to launch external URL: $e');
    return false;
  }
}

Future<String?> _showWindowsPlayerPickerDialog(
  BuildContext context,
  List<ScannedPlayer> players,
  String url,
) {
  return showDialog<String>(
    context: context,
    builder: (dialogContext) => Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.border),
        ),
        title: const Text('انتخاب پخش‌کننده'),
        content: SizedBox(
          width: 340,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final p in players)
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  leading: const Icon(
                    Icons.play_circle_outline_rounded,
                    color: AppColors.accent,
                  ),
                  title: Text(p.label),
                  onTap: () => Navigator.pop(dialogContext, p.id),
                ),
              const Divider(color: AppColors.border),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                leading: const Icon(
                  Icons.copy_rounded,
                  color: AppColors.inkSecondary,
                ),
                title: const Text('کپی لینک'),
                onTap: () => Navigator.pop(dialogContext, '__copy__'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<void> _showNoWindowsPlayerDialog(
  BuildContext context,
  String url,
) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.border),
        ),
        title: const Text('پخش‌کننده ویدیو یافت نشد'),
        content: const Text(
          'برای پخش مستقیم ویدیو در ویندوز، لطفاً یکی از پخش‌کننده‌هایی مانند VLC، MPC-HC، PotPlayer، KMPlayer یا mpv را نصب کنید.',
        ),
        actions: [
          TextButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: url));
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            },
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: const Text('کپی لینک'),
          ),
          FilledButton.icon(
            onPressed: () async {
              final vlcUri = Uri.parse('https://www.videolan.org/vlc/');
              await launchUrl(vlcUri, mode: LaunchMode.externalApplication);
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            },
            icon: const Icon(Icons.download_rounded, size: 18),
            label: const Text('دانلود VLC'),
          ),
        ],
      ),
    ),
  );
}
