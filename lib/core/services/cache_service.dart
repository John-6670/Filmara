import 'package:hive_flutter/hive_flutter.dart';

class CacheService {
  static const homeBox = 'home_cache';
  static const detailBox = 'detail_cache';

  Future<void> init() async {
    await Hive.initFlutter();

    await Hive.openBox(homeBox);
    await Hive.openBox(detailBox);
  }

  Future<void> cacheHome(String html) async {
    final box = Hive.box(homeBox);

    await box.put('homepage_html', html);
    await box.put(
      'homepage_timestamp',
      DateTime.now().millisecondsSinceEpoch,
    );
  }

  String? getCachedHome() {
    return Hive.box(homeBox).get('homepage_html');
  }

  bool isHomeCacheValid() {
    final timestamp = Hive.box(homeBox)
        .get('homepage_timestamp');

    if (timestamp == null) return false;

    final age = DateTime.now().millisecondsSinceEpoch - timestamp;

    return age < const Duration(minutes: 30).inMilliseconds;
  }

  Future<void> cacheDetails(String html, String url) async {
    final box = Hive.box(detailBox);

    await box.put('detail_html:$url', html);
    await box.put(
      'detail_timestamp:$url',
      DateTime.now().millisecondsSinceEpoch,
    );
  }

  String? getCachedDetail(String url) {
    return Hive.box(detailBox).get('detail_html$url');
  }

  bool isDetailCacheValid(String url) {
    final timestamp = Hive.box(detailBox)
        .get('detail_timestamp:$url');

    if (timestamp == null) return false;

    final age = DateTime.now().millisecondsSinceEpoch - timestamp;

    return age < const Duration(minutes: 30).inMilliseconds;
  }
}