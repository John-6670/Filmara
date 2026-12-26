import 'package:hive_flutter/hive_flutter.dart';
import 'package:filmara/core/services/cache_service.dart';
import 'package:filmara/data/models/user/user_activity.dart';

class UserActivityService {
  final CacheService cache;

  UserActivityService({required this.cache});

  Map<String, dynamic>? _asMap(dynamic raw) {
    if (raw is Map) {
      return Map<String, dynamic>.from(raw);
    }
    return null;
  }

  // ==================== Watched History ====================

  Future<void> markWatched({
    required String mediaUrl,
    int? postId,
    required String mediaTitle,
    String? mediaPoster,
    required String mediaType,
    String? episodeId,
    String? seasonLabel,
    String? episodeLabel,
    int? totalEpisodes,
  }) async {
    await setWatched(
      mediaUrl: mediaUrl,
      postId: postId,
      mediaTitle: mediaTitle,
      mediaPoster: mediaPoster,
      mediaType: mediaType,
      episodeId: episodeId,
      seasonLabel: seasonLabel,
      episodeLabel: episodeLabel,
      totalEpisodes: totalEpisodes,
      isWatched: true,
    );
  }

  Future<void> setWatched({
    required String mediaUrl,
    int? postId,
    required String mediaTitle,
    String? mediaPoster,
    required String mediaType,
    String? episodeId,
    String? seasonLabel,
    String? episodeLabel,
    int? totalEpisodes,
    required bool isWatched,
  }) async {
    final key = episodeId != null ? '$mediaUrl#$episodeId' : mediaUrl;
    final box = Hive.box(CacheService.watchedBox);

    final existing = _asMap(box.get(key));
    final watchedAt = (isWatched &&
            existing != null &&
            existing['isWatched'] == true &&
            existing['watchedAt'] is String)
        ? DateTime.parse(existing['watchedAt'] as String)
        : DateTime.now();

    final resolvedTotal = (totalEpisodes != null && totalEpisodes > 0)
        ? totalEpisodes
        : (existing?['totalEpisodes'] is int
            ? existing!['totalEpisodes'] as int
            : int.tryParse('${existing?['totalEpisodes'] ?? ''}'));

    await box.put(key, {
      'mediaUrl': mediaUrl,
      'postId': postId ?? existing?['postId'],
      'mediaTitle': mediaTitle,
      'mediaPoster': (mediaPoster != null && mediaPoster.isNotEmpty)
          ? mediaPoster
          : existing?['mediaPoster'],
      'mediaType': mediaType,
      'watchedAt': watchedAt.toIso8601String(),
      'episodeId': episodeId,
      'seasonLabel': seasonLabel ?? existing?['seasonLabel'],
      'episodeLabel': episodeLabel ?? existing?['episodeLabel'],
      'totalEpisodes': resolvedTotal,
      'isWatched': isWatched,
    });

    // Backfill totalEpisodes on existing entries for the same series
    if (mediaType == 'series' && totalEpisodes != null && totalEpisodes > 0) {
      await _backfillTotalEpisodes(box, mediaUrl, totalEpisodes);
    }
  }

  Future<void> _backfillTotalEpisodes(
    Box box,
    String mediaUrl,
    int totalEpisodes,
  ) async {
    final updates = <dynamic, Map<String, dynamic>>{};
    for (final entry in box.toMap().entries) {
      final map = _asMap(entry.value);
      if (map == null) continue;
      if (map['mediaUrl'] == mediaUrl && map['totalEpisodes'] != totalEpisodes) {
        map['totalEpisodes'] = totalEpisodes;
        updates[entry.key] = map;
      }
    }
    if (updates.isNotEmpty) {
      await box.putAll(updates);
    }
  }

  Future<void> setEpisodesWatchedBatch(
    List<WatchedItem> items, {
    required bool isWatched,
  }) async {
    if (items.isEmpty) return;
    final box = Hive.box(CacheService.watchedBox);
    final now = DateTime.now().toIso8601String();
    final updates = <String, Map<String, dynamic>>{};

    for (final item in items) {
      final map = item.toJson();
      map['isWatched'] = isWatched;
      map['watchedAt'] = now;
      updates[item.storageKey] = map;
    }

    await box.putAll(updates);

    final first = items.first;
    if (first.mediaType == 'series' &&
        first.totalEpisodes != null &&
        first.totalEpisodes! > 0) {
      await _backfillTotalEpisodes(box, first.mediaUrl, first.totalEpisodes!);
    }
  }

  Future<void> toggleWatched(String storageKey) async {
    final box = Hive.box(CacheService.watchedBox);
    final existing = _asMap(box.get(storageKey));

    if (existing != null) {
      existing['isWatched'] = !(existing['isWatched'] as bool? ?? true);
      existing['watchedAt'] = DateTime.now().toIso8601String();
      await box.put(storageKey, existing);
    }
  }

  Future<bool> isWatched(String storageKey) async {
    final box = Hive.box(CacheService.watchedBox);
    final data = _asMap(box.get(storageKey));
    return data?['isWatched'] as bool? ?? false;
  }

  Future<List<WatchedItem>> getWatchedHistory({int limit = 100}) async {
    final all = await getAllWatchedItems();
    return all.where((item) => item.isWatched).take(limit).toList();
  }

  Future<List<WatchedItem>> getAllWatchedItems() async {
    final box = Hive.box(CacheService.watchedBox);
    final items = <WatchedItem>[];

    for (final value in box.values) {
      final map = _asMap(value);
      if (map == null) continue;
      try {
        items.add(WatchedItem.fromJson(map));
      } catch (_) {
        // Skip corrupted legacy records safely
      }
    }

    items.sort((a, b) => b.watchedAt.compareTo(a.watchedAt));
    return items;
  }

  Future<List<WatchedItem>> getWatchedMovies() async {
    final all = await getAllWatchedItems();
    return all
        .where((item) => item.isWatched && item.mediaType != 'series')
        .toList();
  }

  Future<List<SeriesProgress>> getSeriesProgressList() async {
    final all = await getAllWatchedItems();
    final grouped = <String, List<WatchedItem>>{};

    for (final item in all) {
      if (item.isWatched && item.mediaType == 'series') {
        grouped.putIfAbsent(item.mediaUrl, () => []).add(item);
      }
    }

    final list = <SeriesProgress>[];
    grouped.forEach((mediaUrl, items) {
      items.sort((a, b) => b.watchedAt.compareTo(a.watchedAt));
      final latest = items.first;

      final watchedEpisodes = <String>{};
      int maxTotal = 0;
      int? postId;
      String? poster;
      String? lastEpLabel;

      for (final item in items) {
        if (item.episodeId != null && item.episodeId!.isNotEmpty) {
          watchedEpisodes.add(item.episodeId!);
        }
        if ((item.totalEpisodes ?? 0) > maxTotal) {
          maxTotal = item.totalEpisodes!;
        }
        postId ??= item.postId;
        if (poster == null &&
            item.mediaPoster != null &&
            item.mediaPoster!.isNotEmpty) {
          poster = item.mediaPoster;
        }
        if (lastEpLabel == null &&
            item.episodeLabel != null &&
            item.episodeLabel!.isNotEmpty) {
          lastEpLabel = item.episodeLabel;
        } else if (lastEpLabel == null &&
            item.episodeId != null &&
            item.episodeId!.isNotEmpty) {
          lastEpLabel = item.episodeId;
        }
      }

      list.add(
        SeriesProgress(
          mediaUrl: mediaUrl,
          postId: postId,
          mediaTitle: latest.mediaTitle,
          mediaPoster: poster,
          watchedEpisodeIds: watchedEpisodes,
          totalEpisodes: maxTotal,
          lastWatchedAt: latest.watchedAt,
          lastEpisodeLabel: lastEpLabel,
        ),
      );
    });

    list.sort((a, b) => b.lastWatchedAt.compareTo(a.lastWatchedAt));
    return list;
  }

  Future<void> clearWatchedHistory() async {
    final box = Hive.box(CacheService.watchedBox);
    await box.clear();
  }

  // ==================== Watchlist (Explicit User Action) ====================

  Future<void> addToWatchlist(WatchlistItem item) async {
    final box = Hive.box(CacheService.watchlistBox);
    await box.put(item.storageKey, item.toJson());
  }

  Future<void> removeFromWatchlist(String mediaId) async {
    final box = Hive.box(CacheService.watchlistBox);
    await box.delete(mediaId);
  }

  Future<bool> isInWatchlist(String mediaId) async {
    final box = Hive.box(CacheService.watchlistBox);
    return box.containsKey(mediaId);
  }

  Future<List<WatchlistItem>> getWatchlist() async {
    final box = Hive.box(CacheService.watchlistBox);
    final items = <WatchlistItem>[];

    for (final value in box.values) {
      final map = _asMap(value);
      if (map == null) continue;
      try {
        items.add(WatchlistItem.fromJson(map));
      } catch (_) {
        // Skip corrupted records safely
      }
    }

    items.sort((a, b) => b.addedAt.compareTo(a.addedAt));
    return items;
  }

  // ==================== Favorites (Explicit User Action) ====================

  Future<void> addToFavorites(WatchlistItem item) async {
    final box = Hive.box(CacheService.favoritesBox);
    await box.put(item.storageKey, item.toJson());
  }

  Future<void> removeFromFavorites(String mediaId) async {
    final box = Hive.box(CacheService.favoritesBox);
    await box.delete(mediaId);
  }

  Future<bool> isFavorite(String mediaId) async {
    final box = Hive.box(CacheService.favoritesBox);
    return box.containsKey(mediaId);
  }

  Future<List<WatchlistItem>> getFavorites() async {
    final box = Hive.box(CacheService.favoritesBox);
    final items = <WatchlistItem>[];

    for (final value in box.values) {
      final map = _asMap(value);
      if (map == null) continue;
      try {
        items.add(WatchlistItem.fromJson(map));
      } catch (_) {
        // Skip corrupted records safely
      }
    }

    items.sort((a, b) => b.addedAt.compareTo(a.addedAt));
    return items;
  }
}
