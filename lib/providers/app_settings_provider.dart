import 'package:flutter/foundation.dart';

import '../core/platform/platform_models.dart';
import '../core/services/app_settings_service.dart';

class AppSettingsProvider extends ChangeNotifier {
  final AppSettingsService _service;

  AppSettingsProvider(this._service);

  bool get autoStreamTrailer => _service.autoStreamTrailer;
  bool get trailerStartMuted => _service.trailerStartMuted;
  PlayerChoice get externalPlayer => _service.externalPlayer;
  DefaultPlayMode get defaultPlayMode => _service.defaultPlayMode;
  String? get preferredAudioType => _service.preferredAudioType;
  String? get preferredQuality => _service.preferredQuality;
  bool get autoDownloadUpdates => _service.autoDownloadUpdates;
  int? get lastUpdateCheckAt => _service.lastUpdateCheckAt;
  String? get skippedUpdateVersion => _service.skippedUpdateVersion;
  BackKeyBinding? get backKeyBinding => _service.backKeyBinding;
  List<ScannedPlayer> get installedPlayersCache =>
      _service.installedPlayersCache;
  List<String> get recentSearches => _service.recentSearches;

  Future<void> setAutoStreamTrailer(bool value) async {
    await _service.setAutoStreamTrailer(value);
    notifyListeners();
  }

  Future<void> setTrailerStartMuted(bool value) async {
    await _service.setTrailerStartMuted(value);
    notifyListeners();
  }

  Future<void> setExternalPlayer(PlayerChoice choice) async {
    await _service.setExternalPlayer(choice);
    notifyListeners();
  }

  Future<void> setDefaultPlayMode(DefaultPlayMode mode) async {
    await _service.setDefaultPlayMode(mode);
    notifyListeners();
  }

  Future<void> setPreferredAudioType(String? value) async {
    await _service.setPreferredAudioType(value);
    notifyListeners();
  }

  Future<void> setPreferredQuality(String? value) async {
    await _service.setPreferredQuality(value);
    notifyListeners();
  }

  Future<void> setAutoDownloadUpdates(bool value) async {
    await _service.setAutoDownloadUpdates(value);
    notifyListeners();
  }

  Future<void> setLastUpdateCheckAt(int epochMs) async {
    await _service.setLastUpdateCheckAt(epochMs);
    notifyListeners();
  }

  Future<void> setSkippedUpdateVersion(String? version) async {
    await _service.setSkippedUpdateVersion(version);
    notifyListeners();
  }

  Future<void> setBackKeyBinding(BackKeyBinding? binding) async {
    await _service.setBackKeyBinding(binding);
    notifyListeners();
  }

  Future<void> setInstalledPlayersCache(List<ScannedPlayer> players) async {
    await _service.setInstalledPlayersCache(players);
    notifyListeners();
  }

  Future<void> addRecentSearch(String query) async {
    await _service.addRecentSearch(query);
    notifyListeners();
  }

  Future<void> removeRecentSearch(String query) async {
    await _service.removeRecentSearch(query);
    notifyListeners();
  }

  Future<void> clearRecentSearches() async {
    await _service.clearRecentSearches();
    notifyListeners();
  }
}
