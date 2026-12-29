import '../platform/platform_bridge.dart';
import 'app_settings_service.dart';

class PlayerScanService {
  final AppSettingsService _settings;

  PlayerScanService(this._settings);

  List<ScannedPlayer> get cachedPlayers => _settings.installedPlayersCache;

  Future<List<ScannedPlayer>> scan() async {
    final players = await PlatformBridge.listVideoPlayers();
    await _settings.setInstalledPlayersCache(players);
    return players;
  }
}
