import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';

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
    HomeData homeData;
    String html;

    if (cache.isHomeCacheValid()) {
      homeData = cache.getCachedHome()!;
    } else {
      html = await scraper.fetchHtml(
        AppConstants.baseurl,
      );

      homeData = HomeData(
        featured: scraper.parseFeatured(html),
        sections: scraper.parseSections(html),
      );

      await cache.cacheHome(homeData);
    }

    return homeData;
  }

  @override
  Future<HomeData> getHomeNew() async {
    final html = await scraper.fetchHtml(
      AppConstants.baseurl,
    );

    final homeData = HomeData(
      featured: scraper.parseFeatured(html),
      sections: scraper.parseSections(html),
    );
    await cache.cacheHome(homeData);

    return homeData;
  }

  @override
  Future<List<Media>> searchMedia(String query) async {
    final html = await scraper.fetchHtml('${AppConstants.baseurl}/?s=$query');
    final basicSearchResult = await scraper.parseSearch(html) ?? [];

    final response = await scraper.postJson(
      '${AppConstants.baseurl}/quick-search',
      data: {
        'q': query,
        'sort': 'modified_at:desc',
      },
      headers: {
        'Content-Type': Headers.formUrlEncodedContentType,
        'X-Requested-With': 'XMLHttpRequest',
        'Accept': '*/*',
      },
    );
    // debugPrint(response.toString());

    final homeSearchResult = await scraper.parseSearchResults(response);

    return [...homeSearchResult, ...basicSearchResult];
  }

  @override
  Future<MediaDetail> getMediaDetail(String url) async {
    if (cache.isDetailCacheValid(url)) {
      final cached = cache.getCachedDetail(url);

      if (cached != null) {
        return cached;
      }
    }

    final html = await scraper.fetchHtml(url);

    final detail = await scraper.parseMediaDetails(
      html,
      url,
    );

    await cache.cacheDetails(detail, url);

    return detail;
  }

  @override
  Future<void> clearCache() async {
    await cache.forceClear();
  }
}