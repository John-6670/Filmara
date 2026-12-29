import 'package:flutter/foundation.dart';

import '../core/platform/platform_models.dart';
import '../core/services/app_settings_service.dart';
import '../core/services/player_scan_service.dart';
import 'app_settings_provider.dart';

class PlayerScanProvider extends ChangeNotifier {
  final PlayerScanService _service;
  final AppSettingsProvider _settings;

  List<ScannedPlayer> _players = [];
  bool _isScanning = false;
  bool _hasScanned = false;
  String? _removedPlayerNotice;

  PlayerScanProvider(this._service, this._settings) {
    _players = _service.cachedPlayers;
  }

  List<ScannedPlayer> get players => List.unmodifiable(_players);
  bool get isScanning => _isScanning;
  bool get hasScanned => _hasScanned;

  String? consumeRemovedPlayerNotice() {
    final msg = _removedPlayerNotice;
    _removedPlayerNotice = null;
    return msg;
  }

  Future<List<ScannedPlayer>> scan() async {
    if (_isScanning) return _players;
    _isScanning = true;
    notifyListeners();
    try {
      _players = await _service.scan();
      _hasScanned = true;

      // Reconcile saved player choice if it was uninstalled.
      final current = _settings.externalPlayer;
      if (!current.isAsk &&
          !kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.windows)) {
        final stillInstalled = _players.any((p) => p.id == current.id);
        if (!stillInstalled && _players.isNotEmpty) {
          _removedPlayerNotice =
              'پخش‌کننده انتخاب‌شده (${current.label}) دیگر نصب نیست؛ روی «هر بار بپرس» تنظیم شد.';
          await _settings.setExternalPlayer(const PlayerChoice.ask());
        }
      }
    } finally {
      _isScanning = false;
      notifyListeners();
    }
    return _players;
  }
}
