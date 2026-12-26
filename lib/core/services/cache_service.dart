import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../data/models/home/home_data.dart';
import '../../data/models/media/media_detail.dart';
import '../../data/models/media/movie_detail.dart';
import '../../data/models/media/person_detail.dart';
import '../../data/models/media/series_detail.dart';

class CacheService {
  static const homeBox = 'home_cache';
  static const detailBox = 'detail_cache';
  static const watchedBox = 'user_watched';
  static const watchlistBox = 'user_watchlist';
  static const favoritesBox = 'user_favorites';
  static const settingsBox = 'app_settings';
  static const seriesUpdatesBox = 'series_updates';
  static const downloadsBox = 'downloads_box';
  static const _cacheVersion = 7;
  static const _cacheVersionKey = 'cache_version';

  Future<void> init() async {
    try {
      await Hive.initFlutter();

      final home = await Hive.openBox(homeBox);
      final detail = await Hive.openBox(detailBox);
      await Hive.openBox(watchedBox);
      await Hive.openBox(watchlistBox);
      await Hive.openBox(favoritesBox);
      await Hive.openBox(settingsBox);
      await Hive.openBox(seriesUpdatesBox);
      await Hive.openBox(downloadsBox);

      final storedVersion = home.get(_cacheVersionKey);
      if (storedVersion != _cacheVersion) {
        await home.clear();
        await detail.clear();
        await home.put(_cacheVersionKey, _cacheVersion);
        debugPrint('Cache schema updated to v$_cacheVersion; cleared old entries');
      }
    } catch (e) {
      debugPrint('CacheService.init failed: $e');
    }
  }

  Future<void> forceClear() async {
    try {
      final boxHome = Hive.box(homeBox);
      final boxDetail = Hive.box(detailBox);

      await boxDetail.clear();
      await boxHome.clear();
      await boxHome.put(_cacheVersionKey, _cacheVersion);
      debugPrint('everything cleared');
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  Future<void> cacheHome(HomeData data) async {
    try {
      final box = Hive.box(homeBox);

      await box.put('home_data', data.toJson());
      await box.put(
        'home_timestamp',
        DateTime.now().millisecondsSinceEpoch,
      );
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  HomeData? getCachedHome() {
    try {
      final json = Hive.box(homeBox).get('home_data');

      if (json == null) return null;

      return HomeData.fromJson(
        Map<String, dynamic>.from(json),
      );
    } catch (e) {
      debugPrint(e.toString());
      return null;
    }
  }

  bool isHomeCacheValid() {
    final timestamp = Hive.box(homeBox).get('home_timestamp');

    if (timestamp is! int) return false;

    final age = DateTime.now().millisecondsSinceEpoch - timestamp;

    return age < const Duration(minutes: 30).inMilliseconds;
  }

  Future<void> cacheDetails(MediaDetail detail, String key) async {
    final box = Hive.box(detailBox);

    await box.put('detail:$key', detail.toJson());
    await box.put(
      'detail_timestamp:$key',
      DateTime.now().millisecondsSinceEpoch,
    );
  }

  MediaDetail? getCachedDetail(String key) {
    try {
      final json = Hive.box(detailBox).get('detail:$key');

      if (json == null) return null;

      final map = Map<String, dynamic>.from(json);

      if (map['type'] == 'series') {
        return SeriesDetail.fromJson(map);
      }

      return MovieDetail.fromJson(map);
    } catch (e) {
      debugPrint(e.toString());
      return null;
    }
  }

  bool isDetailCacheValid(String key) {
    final timestamp = Hive.box(detailBox).get('detail_timestamp:$key');

    if (timestamp is! int) return false;

    final age = DateTime.now().millisecondsSinceEpoch - timestamp;

    return age < const Duration(minutes: 30).inMilliseconds;
  }

  Future<void> cachePerson(PersonDetail detail, String key) async {
    final box = Hive.box(detailBox);
    await box.put('person:$key', detail.toJson());
    await box.put(
      'person_timestamp:$key',
      DateTime.now().millisecondsSinceEpoch,
    );
  }

  PersonDetail? getCachedPerson(String key) {
    try {
      final json = Hive.box(detailBox).get('person:$key');
      if (json == null || json is! Map) return null;
      return PersonDetail.fromJson(Map<String, dynamic>.from(json));
    } catch (e) {
      debugPrint(e.toString());
      return null;
    }
  }

  bool isPersonCacheValid(String key) {
    final timestamp = Hive.box(detailBox).get('person_timestamp:$key');
    if (timestamp is! int) return false;
    final age = DateTime.now().millisecondsSinceEpoch - timestamp;
    return age < const Duration(minutes: 30).inMilliseconds;
  }

  /// Returns all cached [MediaDetail] entries keyed by their original cache key
  /// (and also safe when [detailBox] is not yet open in unit tests).
  Map<String, MediaDetail> getAllCachedDetails() {
    final result = <String, MediaDetail>{};
    try {
      if (!Hive.isBoxOpen(detailBox)) return result;
      final box = Hive.box(detailBox);
      for (final rawKey in box.keys) {
        final key = rawKey.toString();
        if (!key.startsWith('detail:')) continue;
        final json = box.get(rawKey);
        if (json is! Map) continue;
        try {
          final map = Map<String, dynamic>.from(json);
          final detail = map['type'] == 'series'
              ? SeriesDetail.fromJson(map)
              : MovieDetail.fromJson(map);
          final cleanKey = key.substring('detail:'.length);
          result[cleanKey] = detail;
          if (detail.url.isNotEmpty) {
            result[detail.url] = detail;
          }
        } catch (_) {
          // Skip malformed cached entries.
        }
      }
    } catch (_) {
      // Ignore if Hive is uninitialized.
    }
    return result;
  }
}
