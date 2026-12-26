import 'package:hive_flutter/hive_flutter.dart';

import '../../data/models/media/series_detail.dart';
import '../../data/models/user/user_activity.dart';
import '../../data/repositories/media_repository.dart';
import '../utils/episode_utils.dart';
import 'cache_service.dart';

class SeriesUpdateService {
  static const String _keyLastCheckedMs = '__last_checked_ms__';
  static const Duration throttleDuration = Duration(hours: 6);
  static const int maxSeriesPerCheck = 10;

  final MediaRepository repository;
  final Box? _injectedBox;
  final Map<String, dynamic> _memoryFallback = {};

  SeriesUpdateService({
    required this.repository,
    Box? box,
  }) : _injectedBox = box;

  Box? get _box {
    if (_injectedBox != null && _injectedBox.isOpen) return _injectedBox;
    try {
      if (Hive.isBoxOpen(CacheService.seriesUpdatesBox)) {
        return Hive.box(CacheService.seriesUpdatesBox);
      }
    } catch (_) {}
    return null;
  }

  dynamic _read(String key) {
    final box = _box;
    return box != null ? box.get(key) : _memoryFallback[key];
  }

  Future<void> _write(String key, dynamic value) async {
    final box = _box;
    if (box != null) {
      await box.put(key, value);
    } else {
      _memoryFallback[key] = value;
    }
  }

  Future<void> _delete(String key) async {
    final box = _box;
    if (box != null) {
      await box.delete(key);
    } else {
      _memoryFallback.remove(key);
    }
  }

  Map<String, int> getCachedNewEpisodes() {
    final result = <String, int>{};
    final box = _box;
    final entries = box != null ? box.toMap().entries : _memoryFallback.entries;
    for (final entry in entries) {
      final key = entry.key.toString();
      if (key == _keyLastCheckedMs) continue;
      final value = entry.value;
      if (value is int && value > 0) {
        result[key] = value;
      }
    }
    return result;
  }

  Future<Map<String, int>> checkForUpdates(
    List<SeriesProgress> seriesList, {
    bool force = false,
    DateTime? now,
  }) async {
    final currentNow = now ?? DateTime.now();
    if (!force) {
      final lastMs = _read(_keyLastCheckedMs);
      if (lastMs is int) {
        final elapsed = currentNow.millisecondsSinceEpoch - lastMs;
        if (elapsed < throttleDuration.inMilliseconds) {
          return getCachedNewEpisodes();
        }
      }
    }

    final candidates = seriesList
        .where((s) => !s.isCompleted || s.totalEpisodes > 0)
        .take(maxSeriesPerCheck)
        .toList();

    for (final progress in candidates) {
      try {
        final detail = await repository.getMediaDetail(
          progress.mediaUrl,
          postId: progress.postId,
          type: 'series',
        );
        if (detail is SeriesDetail) {
          final seasons = extractSeriesSeasons(detail);
          final remoteCount = resolveTotalEpisodes(detail, seasons);
          final diff = remoteCount - progress.totalEpisodes;
          if (progress.totalEpisodes > 0 && diff > 0) {
            await _write(progress.mediaUrl, diff);
          } else if (diff <= 0) {
            await _delete(progress.mediaUrl);
          }
        }
      } catch (_) {
        // Ignore per-series network failures gracefully.
      }
    }

    await _write(_keyLastCheckedMs, currentNow.millisecondsSinceEpoch);
    return getCachedNewEpisodes();
  }

  Future<void> clearBadge(String mediaUrl) => _delete(mediaUrl);
}
