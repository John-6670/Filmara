import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../platform/platform_models.dart';
import 'cache_service.dart';

enum DefaultPlayMode {
  play,
  download;

  String get storageValue => name;

  String get labelFa =>
      this == DefaultPlayMode.play ? 'پخش (Stream)' : 'دانلود';

  static DefaultPlayMode fromStorage(String? value) {
    if (value == 'download') return DefaultPlayMode.download;
    return DefaultPlayMode.play;
  }
}

class PlayerChoice {
  static const String askValue = 'ask';

  final bool isAsk;
  final String? id;
  final String label;

  const PlayerChoice.ask()
      : isAsk = true,
        id = null,
        label = 'هر بار بپرس';

  const PlayerChoice.package(String this.id, {String? label})
      : isAsk = false,
        label = label ?? id;

  String get storageValue => isAsk ? askValue : id!;

  static PlayerChoice fromStorage(
    String? raw, {
    List<ScannedPlayer> cache = const [],
  }) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty ||
        trimmed == askValue ||
        trimmed == 'system') {
      return const PlayerChoice.ask();
    }
    final match = cache.where((p) => p.id == trimmed).firstOrNull;
    return PlayerChoice.package(trimmed, label: match?.label ?? trimmed);
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PlayerChoice &&
        other.isAsk == isAsk &&
        other.id == id;
  }

  @override
  int get hashCode => Object.hash(isAsk, id);
}

class BackKeyBinding {
  final int keyId;
  final bool control;
  final bool alt;
  final bool shift;
  final bool meta;
  final String label;

  const BackKeyBinding({
    required this.keyId,
    this.control = false,
    this.alt = false,
    this.shift = false,
    this.meta = false,
    required this.label,
  });

  SingleActivator toSingleActivator() => SingleActivator(
        LogicalKeyboardKey(keyId),
        control: control,
        alt: alt,
        shift: shift,
        meta: meta,
      );

  Map<String, dynamic> toJson() => {
        'keyId': keyId,
        'control': control,
        'alt': alt,
        'shift': shift,
        'meta': meta,
        'label': label,
      };

  factory BackKeyBinding.fromJson(Map<String, dynamic> json) => BackKeyBinding(
        keyId: (json['keyId'] as num).toInt(),
        control: json['control'] == true,
        alt: json['alt'] == true,
        shift: json['shift'] == true,
        meta: json['meta'] == true,
        label: json['label']?.toString() ?? '',
      );

  String encode() => jsonEncode(toJson());

  static BackKeyBinding? tryDecode(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return BackKeyBinding.fromJson(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {}
    return null;
  }

  static String formatLabel(
    LogicalKeyboardKey key, {
    bool control = false,
    bool alt = false,
    bool shift = false,
    bool meta = false,
  }) {
    final parts = <String>[
      if (control) 'Ctrl',
      if (alt) 'Alt',
      if (shift) 'Shift',
      if (meta) 'Meta',
      key.keyLabel.isNotEmpty ? key.keyLabel : key.debugName ?? 'Key',
    ];
    return parts.join('+');
  }
}

class AppSettingsService {
  static const String keyAutoStreamTrailer = 'auto_stream_trailer';
  static const String keyTrailerStartMuted = 'trailer_start_muted';
  static const String keyExternalPlayerLegacy = 'external_player';
  static const String keyExternalPlayerV2 = 'external_player_v2';
  static const String keyDefaultPlayMode = 'default_play_mode';
  static const String keyPreferredAudioType = 'preferred_audio_type';
  static const String keyPreferredQuality = 'preferred_quality';
  static const String keyAutoDownloadUpdates = 'auto_download_updates';
  static const String keyLastUpdateCheckAt = 'last_update_check_at';
  static const String keySkippedUpdateVersion = 'skipped_update_version';
  static const String keyBackKeyBinding = 'back_key_binding';
  static const String keyInstalledPlayersCache = 'installed_players_cache';
  static const String keyRecentSearches = 'recent_searches';
  static const int maxRecentSearches = 10;

  final Box? _injectedBox;
  final Map<String, dynamic> _memoryFallback = {};

  AppSettingsService({Box? box}) : _injectedBox = box {
    _migrateLegacyPlayerIfNeeded();
  }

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

  void _migrateLegacyPlayerIfNeeded() {
    final current = _read(keyExternalPlayerV2);
    if (current is String && current.trim().isNotEmpty) return;
    final legacy = _read(keyExternalPlayerLegacy);
    if (legacy is! String || legacy.trim().isEmpty) return;

    final mapped = switch (legacy.trim()) {
      'vlc' => 'org.videolan.vlc',
      'kmplayer' => 'com.kmplayer',
      'mxplayer' => 'com.mxtech.videoplayer.pro',
      _ => PlayerChoice.askValue,
    };

    final box = _box;
    if (box != null) {
      box.put(keyExternalPlayerV2, mapped);
    } else {
      _memoryFallback[keyExternalPlayerV2] = mapped;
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

  PlayerChoice get externalPlayer {
    final raw = _read(keyExternalPlayerV2);
    return PlayerChoice.fromStorage(
      raw is String ? raw : null,
      cache: installedPlayersCache,
    );
  }

  Future<void> setExternalPlayer(PlayerChoice choice) =>
      _write(keyExternalPlayerV2, choice.storageValue);

  DefaultPlayMode get defaultPlayMode {
    final raw = _read(keyDefaultPlayMode);
    return DefaultPlayMode.fromStorage(raw is String ? raw : null);
  }

  Future<void> setDefaultPlayMode(DefaultPlayMode mode) =>
      _write(keyDefaultPlayMode, mode.storageValue);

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

  bool get autoDownloadUpdates {
    final val = _read(keyAutoDownloadUpdates);
    return val is bool ? val : true;
  }

  Future<void> setAutoDownloadUpdates(bool value) =>
      _write(keyAutoDownloadUpdates, value);

  int? get lastUpdateCheckAt {
    final val = _read(keyLastUpdateCheckAt);
    return val is int ? val : null;
  }

  Future<void> setLastUpdateCheckAt(int epochMs) =>
      _write(keyLastUpdateCheckAt, epochMs);

  String? get skippedUpdateVersion {
    final raw = _read(keySkippedUpdateVersion);
    if (raw is String && raw.trim().isNotEmpty) return raw.trim();
    return null;
  }

  Future<void> setSkippedUpdateVersion(String? version) =>
      _write(keySkippedUpdateVersion, version?.trim());

  BackKeyBinding? get backKeyBinding {
    final raw = _read(keyBackKeyBinding);
    return raw is String ? BackKeyBinding.tryDecode(raw) : null;
  }

  Future<void> setBackKeyBinding(BackKeyBinding? binding) =>
      _write(keyBackKeyBinding, binding?.encode());

  List<ScannedPlayer> get installedPlayersCache {
    final raw = _read(keyInstalledPlayersCache);
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => ScannedPlayer.fromJson(Map<String, dynamic>.from(e)))
          .where((p) => p.id.isNotEmpty)
          .toList(growable: false);
    }
    return const [];
  }

  Future<void> setInstalledPlayersCache(List<ScannedPlayer> players) =>
      _write(
        keyInstalledPlayersCache,
        players.map((p) => p.toJson()).toList(growable: false),
      );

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
