import 'package:hive_flutter/hive_flutter.dart';

import 'cache_service.dart';

enum ExternalPlayerOption {
  system,
  kmplayer,
  vlc,
  mxplayer;

  String get storageValue => name;

  String get labelFa {
    switch (this) {
      case ExternalPlayerOption.system:
        return 'انتخاب سیستم';
      case ExternalPlayerOption.kmplayer:
        return 'KMPlayer';
      case ExternalPlayerOption.vlc:
        return 'VLC';
      case ExternalPlayerOption.mxplayer:
        return 'MX Player';
    }
  }

  static ExternalPlayerOption fromStorage(String? value) {
    switch (value) {
      case 'kmplayer':
        return ExternalPlayerOption.kmplayer;
      case 'vlc':
        return ExternalPlayerOption.vlc;
      case 'mxplayer':
        return ExternalPlayerOption.mxplayer;
      case 'system':
      default:
        return ExternalPlayerOption.system;
    }
  }
}

class AppSettingsService {
  static const String keyAutoStreamTrailer = 'auto_stream_trailer';
  static const String keyTrailerStartMuted = 'trailer_start_muted';
  static const String keyExternalPlayer = 'external_player';
  static const String keyPreferredAudioType = 'preferred_audio_type';
  static const String keyPreferredQuality = 'preferred_quality';
  static const String keyRecentSearches = 'recent_searches';
  static const int maxRecentSearches = 10;

  final Box? _injectedBox;
  final Map<String, dynamic> _memoryFallback = {};

  AppSettingsService({Box? box}) : _injectedBox = box;

  Box? get _box {
    if (_injectedBox != null && _injectedBox.isOpen) {
      return _injectedBox;
    }
    try {
      if (Hive.isBoxOpen(CacheService.settingsBox)) {
        return Hive.box(CacheService.settingsBox);
      }
    } catch (_) {
      // Fallback to in-memory storage when Hive is not initialized (e.g. tests).
    }
    return null;
  }

  dynamic _read(String key) {
    final box = _box;
    if (box != null) return box.get(key);
    return _memoryFallback[key];
  }

  Future<void> _write(String key, dynamic value) async {
    final box = _box;
    if (box != null) {
      await box.put(key, value);
    } else {
      _memoryFallback[key] = value;
    }
  }

  bool get autoStreamTrailer {
    final val = _read(keyAutoStreamTrailer);
    return val is bool ? val : true;
  }

  Future<void> setAutoStreamTrailer(bool value) =>
      _write(keyAutoStreamTrailer, value);

  bool get trailerStartMuted {
    final val = _read(keyTrailerStartMuted);
    return val is bool ? val : true;
  }

  Future<void> setTrailerStartMuted(bool value) =>
      _write(keyTrailerStartMuted, value);

  ExternalPlayerOption get externalPlayer {
    final raw = _read(keyExternalPlayer);
    return ExternalPlayerOption.fromStorage(raw is String ? raw : null);
  }

  Future<void> setExternalPlayer(ExternalPlayerOption player) =>
      _write(keyExternalPlayer, player.storageValue);

  String? get preferredAudioType {
    final raw = _read(keyPreferredAudioType);
    if (raw is String && raw.trim().isNotEmpty) return raw.trim();
    return null;
  }

  Future<void> setPreferredAudioType(String? value) =>
      _write(keyPreferredAudioType, value?.trim());

  String? get preferredQuality {
    final raw = _read(keyPreferredQuality);
    if (raw is String && raw.trim().isNotEmpty) return raw.trim();
    return null;
  }

  Future<void> setPreferredQuality(String? value) =>
      _write(keyPreferredQuality, value?.trim());

  List<String> get recentSearches {
    final raw = _read(keyRecentSearches);
    if (raw is List) {
      return raw
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }
    return const [];
  }

  Future<void> addRecentSearch(String query) async {
    final cleaned = query.trim();
    if (cleaned.isEmpty) return;
    final lower = cleaned.toLowerCase();
    final updated = <String>[
      cleaned,
      ...recentSearches.where((item) => item.toLowerCase() != lower),
    ];
    final capped = updated.length > maxRecentSearches
        ? updated.sublist(0, maxRecentSearches)
        : updated;
    await _write(keyRecentSearches, capped);
  }

  Future<void> removeRecentSearch(String query) async {
    final lower = query.trim().toLowerCase();
    final updated =
        recentSearches.where((item) => item.toLowerCase() != lower).toList();
    await _write(keyRecentSearches, updated);
  }

  Future<void> clearRecentSearches() =>
      _write(keyRecentSearches, <String>[]);
}
