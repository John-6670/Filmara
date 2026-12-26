import 'package:flutter/foundation.dart';

import '../core/services/app_settings_service.dart';

class AppSettingsProvider extends ChangeNotifier {
  final AppSettingsService _service;

  AppSettingsProvider(this._service);

  bool get autoStreamTrailer => _service.autoStreamTrailer;
  bool get trailerStartMuted => _service.trailerStartMuted;
  ExternalPlayerOption get externalPlayer => _service.externalPlayer;
  String? get preferredAudioType => _service.preferredAudioType;
  String? get preferredQuality => _service.preferredQuality;
  List<String> get recentSearches => _service.recentSearches;

  Future<void> setAutoStreamTrailer(bool value) async {
    await _service.setAutoStreamTrailer(value);
    notifyListeners();
  }

  Future<void> setTrailerStartMuted(bool value) async {
    await _service.setTrailerStartMuted(value);
    notifyListeners();
  }

  Future<void> setExternalPlayer(ExternalPlayerOption player) async {
    await _service.setExternalPlayer(player);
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
