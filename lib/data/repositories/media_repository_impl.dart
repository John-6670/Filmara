import 'media_repository.dart';

import '../models/media/media.dart';
import '../models/media/media_detail.dart';
import '../models/home/home_data.dart';

import '../../core/services/scraper_service.dart';
import '../../core/services/cache_service.dart';
import '../../core/constants/app_constants.dart';

class MediaRepositoryImpl implements MediaRepository {
  final ScraperService scraper;
  final CacheService cache;

  MediaRepositoryImpl({
    required this.scraper,
    required this.cache
  });

  @override
  Future<HomeData> getHome() async {
    String html;

    if (cache.isHomeCacheValid()) {
      html = cache.getCachedHome()!;
    } else {
      html = await scraper.fetchHtml(
        AppConstants.baseurl,
      );

      await cache.cacheHome(html);
    }

    return HomeData(
      featured: scraper.parseFeatured(html),
      sections: scraper.parseSections(html),
    );
  }

  @override
  Future<HomeData> getHomeNew() async {
    final html = await scraper.fetchHtml(
      AppConstants.baseurl,
    );
    await cache.cacheHome(html);

    return HomeData(
      featured: scraper.parseFeatured(html),
      sections: scraper.parseSections(html),
    );
  }

  @override
  Future<List<Media>> searchMedia(String query) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final data = await getHome();
    return data.featured
        .where((movie) => movie.title.toLowerCase().contains(query.toLowerCase()))
        .toList();
  }

  @override
  Future<MediaDetail> getMediaDetail(String url) async {
    String html;

    if (cache.isDetailCacheValid(url)) {
      html = cache.getCachedDetail(url) ?? await scraper.fetchHtml(
        url,
      );
    } else {
      html = await scraper.fetchHtml(
        url,
      );

      await cache.cacheDetails(html, url);
    }

    return scraper.parseMediaDetails(html, url);
  }
}