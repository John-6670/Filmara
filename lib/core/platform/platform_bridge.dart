import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'platform_models.dart';
import 'platform_windows_stub.dart'
    if (dart.library.io) 'platform_windows_io.dart' as win_impl;

export 'platform_models.dart';

class PlatformBridge {
  static const MethodChannel _channel =
      MethodChannel('ir.matinhazrati.filmara/platform');

  static Future<List<ScannedPlayer>> listVideoPlayers() async {
    if (kIsWeb) return const [];
    if (defaultTargetPlatform == TargetPlatform.windows) {
      return win_impl.scanWindowsVideoPlayers();
    }
    if (defaultTargetPlatform != TargetPlatform.android) return const [];
    try {
      final raw = await _channel.invokeMethod<List<dynamic>>('listVideoPlayers');
      if (raw == null) return const [];
      return raw
          .whereType<Map>()
          .map((e) => ScannedPlayer.fromJson(Map<String, dynamic>.from(e)))
          .where((p) => p.id.isNotEmpty)
          .toList(growable: false);
    } catch (e) {
      debugPrint('PlatformBridge.listVideoPlayers failed: $e');
      return const [];
    }
  }

  static Future<OpenVideoResult> openVideo({
    required String urlOrPath,
    String? package,
    String mime = 'video/*',
    String? title,
  }) async {
    if (kIsWeb) return OpenVideoResult.error;
    if (defaultTargetPlatform == TargetPlatform.windows) {
      return win_impl.openWindowsVideo(urlOrPath, playerId: package);
    }
    if (defaultTargetPlatform != TargetPlatform.android) {
      return OpenVideoResult.noPlayer;
    }
    try {
      final result = await _channel.invokeMethod<String>('openVideo', {
        'urlOrPath': urlOrPath,
        if (package != null && package.isNotEmpty) 'package': package,
        'mime': mime,
        if (title != null && title.trim().isNotEmpty) 'title': title.trim(),
      });
      switch (result) {
        case 'ok':
          return OpenVideoResult.ok;
        case 'notFound':
          return OpenVideoResult.notFound;
        default:
          return OpenVideoResult.error;
      }
    } catch (e) {
      debugPrint('PlatformBridge.openVideo failed: $e');
      return OpenVideoResult.error;
    }
  }

  static Future<DeviceProfile> deviceProfile() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return const DeviceProfile();
    }
    try {
      final raw = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'deviceProfile',
      );
      if (raw == null) return const DeviceProfile();
      final abisRaw = raw['abis'];
      final abis = abisRaw is List
          ? abisRaw.map((e) => e.toString()).toList(growable: false)
          : const <String>[];
      return DeviceProfile(
        isTv: raw['isTv'] == true,
        isQuest: raw['isQuest'] == true,
        abis: abis,
      );
    } catch (e) {
      debugPrint('PlatformBridge.deviceProfile failed: $e');
      return const DeviceProfile();
    }
  }

  /// Returns `'ok'`, `'permissionRequired'`, or `'error'`.
  static Future<String> installApk(String path) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return 'error';
    }
    try {
      final res = await _channel.invokeMethod<String>('installApk', {
        'path': path,
      });
      return res ?? 'error';
    } catch (e) {
      debugPrint('PlatformBridge.installApk failed: $e');
      return 'error';
    }
  }
}
