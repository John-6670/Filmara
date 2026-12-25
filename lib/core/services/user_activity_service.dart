import 'package:hive_flutter/hive_flutter.dart';
import 'package:filmara/core/services/cache_service.dart';
import 'package:filmara/data/models/user/user_activity.dart';

class UserActivityService {
  final CacheService cache;

  UserActivityService({required this.cache});

  // ==================== Watched History ====================

  Future<void> markWatched({
    required String mediaUrl,
    required String mediaTitle,
    String? mediaPoster,
    required String mediaType,
    String? episodeId
  }) async {
    final key = episodeId != null ? '$mediaUrl#$episodeId' : mediaUrl;
    final box = Hive.box(CacheService.watchedBox);

    // If already exists and isWatched=true, just update timestamp
    final existing = box.get(key) as Map<String, dynamic>?;
    final watchedAt = existing != null && existing['isWatched'] == true
        ? DateTime.parse(existing['watchedAt'] as String)
        : DateTime.now();

    await box.put(key, {
      'mediaUrl': mediaUrl,
      'mediaTitle': mediaTitle,
      'mediaPoster': mediaPoster,
      'mediaType': mediaType,
      'watchedAt': watchedAt.toIso8601String(),
      'episodeId': episodeId,
      'isWatched': true,
    });
  }

  Future<void> toggleWatched(String storageKey) async {
    final box = Hive.box(CacheService.watchedBox);
    final existing = box.get(storageKey) as Map<String, dynamic>?;

    if (existing != null) {
      existing['isWatched'] = !(existing['isWatched'] as bool? ?? true);
      existing['watchedAt'] = DateTime.now().toIso8601String();
      await box.put(storageKey, existing);
    }
  }

  Future<bool> isWatched(String storageKey) async {
    final box = Hive.box(CacheService.watchedBox);
    final data = box.get(storageKey) as Map<String, dynamic>?;
    return data?['isWatched'] as bool? ?? false;
  }

  Future<List<WatchedItem>> getWatchedHistory({int limit = 20}) async {
    final box = Hive.box(CacheService.watchedBox);
    final Map<String, dynamic> all = box.toMap().cast<String, dynamic>();

    final items = all.entries
        .map((e) => WatchedItem.fromJson(e.value as Map<String, dynamic>))
        .where((item) => item.isWatched)
        .toList()
      ..sort((a, b) => b.watchedAt.compareTo(a.watchedAt));

    return items.take(limit).toList();
  }

  Future<List<WatchedItem>> getAllWatchedItems() async {
    final box = Hive.box(CacheService.watchedBox);
    final Map<String, dynamic> all = box.toMap().cast<String, dynamic>();

    final items = all.entries
        .map((e) => WatchedItem.fromJson(e.value as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => b.watchedAt.compareTo(a.watchedAt));

    return items;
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
    final Map<String, dynamic> all = box.toMap().cast<String, dynamic>();

    final items = all.entries
        .map((e) => WatchlistItem.fromJson(e.value as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => b.addedAt.compareTo(a.addedAt));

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
    final Map<String, dynamic> all = box.toMap().cast<String, dynamic>();

    final items = all.entries
        .map((e) => WatchlistItem.fromJson(e.value as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => b.addedAt.compareTo(a.addedAt));

    return items;
  }
}