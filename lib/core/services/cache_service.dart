import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter/foundation.dart';

import '../../data/models/home/home_data.dart';
import '../../data/models/media/media_detail.dart';
import '../../data/models/media/movie_detail.dart';
import '../../data/models/media/series_detail.dart';

class CacheService {
  static const homeBox = 'home_cache';
  static const detailBox = 'detail_cache';
  static const watchedBox = 'user_watched';
  static const watchlistBox = 'user_watchlist';
  static const favoritesBox = 'user_favorites';

  Future<void> init() async {
    await Hive.initFlutter();

    await Hive.openBox(homeBox);
    await Hive.openBox(detailBox);
    await Hive.openBox(watchedBox);
    await Hive.openBox(watchlistBox);
    await Hive.openBox(favoritesBox);
  }

  Future<void> forceClear() async {
    try {
      final boxHome = Hive.box(homeBox);
      final boxDetail = Hive.box(detailBox);

      boxDetail.clear();
      boxHome.clear();
      debugPrint('everything cleared');
    } catch(e) {
      debugPrint(e.toString());
    }
  }

  Future<void> cacheHome(HomeData data) async {
    try {
      final box = Hive.box(homeBox);

      await box.put('home_data', data.toJson());
      await box.put(
        'home_timestamp',
        DateTime
            .now()
            .millisecondsSinceEpoch,
      );
    } catch(e) {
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
    } catch(e) {
      debugPrint(e.toString());
      return null;
    }
  }

  bool isHomeCacheValid() {
    final timestamp = Hive.box(homeBox)
        .get('homepage_timestamp');

    if (timestamp == null) return false;

    final age = DateTime.now().millisecondsSinceEpoch - timestamp;

    return age < const Duration(minutes: 30).inMilliseconds;
  }

  Future<void> cacheDetails(MediaDetail detail, String url) async {
    final box = Hive.box(detailBox);

    await box.put('detail:$url', detail.toJson());
    await box.put(
      'detail_timestamp:$url',
      DateTime.now().millisecondsSinceEpoch,
    );
  }

  MediaDetail? getCachedDetail(String url) {
    final json = Hive.box(detailBox).get('detail:$url');

    if (json == null) return null;

    final map = Map<String, dynamic>.from(json);

    if (map['type'] == 'series') {
      return SeriesDetail.fromJson(map);
    }

    return MovieDetail.fromJson(map);
  }

  bool isDetailCacheValid(String url) {
    final timestamp = Hive.box(detailBox)
        .get('detail_timestamp:$url');

    if (timestamp == null) return false;

    final age = DateTime.now().millisecondsSinceEpoch - timestamp;

    return age < const Duration(minutes: 30).inMilliseconds;
  }
}