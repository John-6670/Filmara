import 'media_repository.dart';

import '../models/api/quick_search_hit.dart';
import '../models/home/home_data.dart';
import '../models/home/home_section.dart';
import '../models/media/cast.dart';
import '../models/media/media.dart';
import '../models/media/media_detail.dart';
import '../models/media/movie_detail.dart';
import '../models/media/person_detail.dart';
import '../models/media/series_detail.dart';
import '../models/user/user_activity.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/f2m_taxonomy.dart';
import '../../core/services/cache_service.dart';
import '../../core/services/download_box_parser.dart';
import '../../core/services/f2m_api_service.dart';
import '../../core/services/person_parser.dart';
import '../../core/utils/utils.dart';

class MediaRepositoryImpl implements MediaRepository {
  final F2mApiService api;
  final CacheService cache;

  final Map<int, Media> _mediaById = {};

  MediaRepositoryImpl({
    required this.api,
    required this.cache,
  });

  @override
  Future<HomeData> getHome() async {
    if (cache.isHomeCacheValid()) {
      final cached = cache.getCachedHome();
      if (cached != null) return cached;
    }

    return getHomeNew();
  }

  @override
  Future<HomeData> getHomeNew() async {
    final currentYear = DateTime.now().year;
    final prevYear = currentYear - 1;

    final curatedFeaturedFuture = api
        .getHomeHtml()
        .then(parseHomeFeatured)
        .catchError((_) => const <Media>[]);

    final resultsFuture = Future.wait<List<QuickSearchHit>>([
      // 0: Popular recent fallback (by IMDb votes instead of raw rating)
      api.quickSearch(limit: 10, sort: 'votes:desc', minYear: '$prevYear'),
      // 1: Updated movies (filter client-side type == 'post')
      api.quickSearch(limit: 60, sort: 'modified_at:desc'),
      // 2: Updated series
      api.quickSearch(limit: 20, type: 'series', sort: 'modified_at:desc'),
      // 3: Top movies of current year
      api.quickSearch(
        limit: 60,
        sort: 'rating:desc',
        minYear: '$currentYear',
        maxYear: '$currentYear',
      ),
      // 4: Persian dubbed movies
      api.quickSearch(limit: 60, dubbed: true, sort: 'modified_at:desc'),
      // 5: Persian dubbed series
      api.quickSearch(
        limit: 20,
        type: 'series',
        dubbed: true,
        sort: 'modified_at:desc',
      ),
    ]);

    final curatedFeatured = await curatedFeaturedFuture;
    final results = await resultsFuture;

    List<Media> mapAndCache(Iterable<QuickSearchHit> hits) {
      final list = hits.where((h) => h.isPost).map((h) => h.toMedia()).toList();
      for (final m in list) {
        if (m.postId != null) {
          _mediaById[m.postId!] = m;
        }
      }
      return list;
    }

    final List<Media> featured;
    if (curatedFeatured.isNotEmpty) {
      for (final m in curatedFeatured) {
        if (m.postId != null) {
          _mediaById[m.postId!] = m;
        }
      }
      featured = curatedFeatured;
    } else {
      featured = mapAndCache(results[0]);
    }
    final updatedMovies = mapAndCache(
      results[1].where((h) => h.isPost && h.type == 'post').take(20),
    );
    final updatedSeries = mapAndCache(results[2]);
    final topMoviesYear = mapAndCache(
      results[3].where((h) => h.isPost && h.type == 'post').take(20),
    );
    final dubbedMovies = mapAndCache(
      results[4].where((h) => h.isPost && h.type == 'post').take(20),
    );
    final dubbedSeries = mapAndCache(results[5]);

    String buildBrowseUrl({
      required String title,
      String? type,
      String? sort,
      bool? dubbed,
      String? minYear,
      String? maxYear,
    }) {
      final params = <String, String>{
        'title': title,
        'type': ?type,
        'sort': ?sort,
        if (dubbed == true) 'dubbed': '1',
        'minYear': ?minYear,
        'maxYear': ?maxYear,
      };
      return Uri(path: '/browse', queryParameters: params).toString();
    }

    final homeData = HomeData(
      featured: featured,
      sections: [
        if (updatedMovies.isNotEmpty)
          HomeSection(
            title: 'فیلم‌های به روز شده',
            seeAllUrl: buildBrowseUrl(
              title: 'فیلم‌های به روز شده',
              type: 'post',
              sort: 'modified_at:desc',
            ),
            items: updatedMovies,
          ),
        if (updatedSeries.isNotEmpty)
          HomeSection(
            title: 'سریال‌های به روز شده',
            seeAllUrl: buildBrowseUrl(
              title: 'سریال‌های به روز شده',
              type: 'series',
              sort: 'modified_at:desc',
            ),
            items: updatedSeries,
          ),
        if (topMoviesYear.isNotEmpty)
          HomeSection(
            title: 'برترین فیلم‌های $currentYear',
            seeAllUrl: buildBrowseUrl(
              title: 'برترین فیلم‌های $currentYear',
              type: 'post',
              sort: 'rating:desc',
              minYear: '$currentYear',
              maxYear: '$currentYear',
            ),
            items: topMoviesYear,
          ),
        if (dubbedMovies.isNotEmpty)
          HomeSection(
            title: 'فیلم‌های دوبله فارسی',
            seeAllUrl: buildBrowseUrl(
              title: 'فیلم‌های دوبله فارسی',
              type: 'post',
              sort: 'modified_at:desc',
              dubbed: true,
            ),
            items: dubbedMovies,
          ),
        if (dubbedSeries.isNotEmpty)
          HomeSection(
            title: 'سریال‌های دوبله',
            seeAllUrl: buildBrowseUrl(
              title: 'سریال‌های دوبله',
              type: 'series',
              sort: 'modified_at:desc',
              dubbed: true,
            ),
            items: dubbedSeries,
          ),
      ],
    );

    await cache.cacheHome(homeData);
    return homeData;
  }

  @override
  Future<List<Media>> searchMedia(String query) async {
    final res = await searchAll(query);
    return res.media;
  }

  @override
  Future<({List<Media> media, List<Cast> people})> searchAll(
    String query, {
    String? type,
    String? sort,
    String? genre,
    String? country,
    bool? dubbed,
    String? minYear,
    String? maxYear,
  }) async {
    final normalizedType = (type == 'movie') ? 'post' : type;
    final genreId = resolveGenreId(genre);
    final countryId = resolveCountryId(country);
    final hits = await api.quickSearch(
      q: query,
      limit: 40,
      type: normalizedType,
      sort: sort,
      genres: genreId != null ? [genreId] : null,
      countries: countryId != null ? [countryId] : null,
      dubbed: dubbed,
      minYear: minYear,
      maxYear: maxYear,
    );

    final mediaHits = hits.where((h) {
      if (!h.isPost) return false;
      if (normalizedType == 'post' && h.type != 'post') return false;
      if (normalizedType == 'series' && h.type != 'series') return false;
      return true;
    });

    final mediaResults = mediaHits.map((h) => h.toMedia()).toList();
    for (final media in mediaResults) {
      if (media.postId != null) {
        _mediaById[media.postId!] = media;
      }
    }

    final people = <Cast>[];
    final seenPeople = <String>{};
    for (final hit in hits) {
      if (hit.kind != 'term' || hit.url.isEmpty) continue;
      final fullUrl = hit.url.startsWith('http://') ||
              hit.url.startsWith('https://')
          ? hit.url
          : '${AppConstants.baseurl}${hit.url.startsWith('/') ? hit.url : '/${hit.url}'}';
      if (!seenPeople.add(fullUrl)) continue;
      final displayName = (hit.titleFa != null && hit.titleFa!.trim().isNotEmpty)
          ? decodeEntities(hit.titleFa!).trim()
          : decodeEntities(hit.title).trim();
      final resolvedImg = (hit.image != null && hit.image!.trim().isNotEmpty)
          ? resolveImage(hit.image)
          : null;
      people.add(
        Cast(
          name: displayName,
          role: 'بازیگر',
          imageUrl:
              resolvedImg != null && resolvedImg.isNotEmpty ? resolvedImg : null,
          url: fullUrl,
        ),
      );
    }

    return (media: mediaResults, people: people);
  }

  @override
  Future<List<Media>> browseMedia({
    String? type,
    String? sort,
    bool? dubbed,
    String? genre,
    String? minYear,
    String? maxYear,
    int limit = 60,
  }) async {
    final normalizedType = (type == 'movie') ? 'post' : type;
    final genreId = resolveGenreId(genre);
    final hits = await api.quickSearch(
      limit: limit,
      type: normalizedType == 'series' ? 'series' : null,
      sort: sort,
      genres: genreId != null ? [genreId] : null,
      dubbed: dubbed,
      minYear: minYear,
      maxYear: maxYear,
    );

    final filtered = hits.where((h) {
      if (!h.isPost) return false;
      if (normalizedType == 'post' && h.type != 'post') return false;
      if (normalizedType == 'series' && h.type != 'series') return false;
      return true;
    }).map((h) => h.toMedia()).toList();

    for (final media in filtered) {
      if (media.postId != null) {
        _mediaById[media.postId!] = media;
      }
    }
    return filtered;
  }

  @override
  Future<List<Media>> getSimilarMedia(
    MediaDetail detail, {
    int limit = 10,
  }) async {
    final primaryGenre =
        detail.genres.isNotEmpty ? detail.genres.first : null;
    final yearInt = int.tryParse(detail.year ?? '');
    final minYear = yearInt != null ? '${yearInt - 5}' : null;
    final maxYear = yearInt != null ? '${yearInt + 5}' : null;

    var candidates = await browseMedia(
      type: detail.type == 'series' ? 'series' : 'post',
      genre: primaryGenre,
      sort: 'rating:desc',
      minYear: primaryGenre == null ? minYear : null,
      maxYear: primaryGenre == null ? maxYear : null,
      limit: limit + 10,
    );

    if (candidates.length < 3 && primaryGenre != null) {
      final fallback = await browseMedia(
        type: detail.type == 'series' ? 'series' : 'post',
        sort: 'rating:desc',
        minYear: minYear,
        maxYear: maxYear,
        limit: limit + 10,
      );
      candidates = [...candidates, ...fallback];
    }

    final seen = <String>{};
    return candidates.where((m) {
      if (m.url == detail.url) return false;
      if (detail.postId != null && m.postId == detail.postId) return false;
      return seen.add(m.url);
    }).take(limit).toList();
  }

  @override
  Future<List<Media>> getRecommendedForUser(
    List<WatchedItem> watched,
    List<WatchlistItem> favorites, {
    int limit = 15,
  }) async {
    final watchedUrls = watched.map((e) => e.mediaUrl).toSet();
    final cachedDetails = cache.getAllCachedDetails();

    final genreCounts = <String, int>{};
    int movieScore = 0;
    int seriesScore = 0;

    for (final item in watched) {
      if (item.mediaType == 'series') {
        seriesScore++;
      } else {
        movieScore++;
      }
      final detail = cachedDetails[item.mediaUrl];
      if (detail != null) {
        for (final g in detail.genres) {
          genreCounts[g] = (genreCounts[g] ?? 0) + 1;
        }
      }
    }

    for (final fav in favorites) {
      if (fav.mediaType == 'series') {
        seriesScore += 2;
      } else {
        movieScore += 2;
      }
      final detail = cachedDetails[fav.mediaUrl];
      if (detail != null) {
        for (final g in detail.genres) {
          genreCounts[g] = (genreCounts[g] ?? 0) + 2;
        }
      }
    }

    String? topGenre;
    if (genreCounts.isNotEmpty) {
      final sorted = genreCounts.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      topGenre = sorted.first.key;
    }

    final preferredType = seriesScore > movieScore ? 'series' : 'post';

    var candidates = await browseMedia(
      type: preferredType,
      genre: topGenre,
      sort: 'rating:desc',
      limit: limit + 15,
    );

    if (candidates.length < 4 && topGenre != null) {
      final fallback = await browseMedia(
        type: preferredType,
        sort: 'rating:desc',
        limit: limit + 15,
      );
      candidates = [...candidates, ...fallback];
    }

    final seen = <String>{};
    return candidates.where((m) {
      if (watchedUrls.contains(m.url)) return false;
      return seen.add(m.url);
    }).take(limit).toList();
  }

  @override
  Future<PersonDetail> getPersonDetail(String url) async {
    final fullUrl = url.startsWith('http://') || url.startsWith('https://')
        ? url
        : '${AppConstants.baseurl}${url.startsWith('/') ? url : '/$url'}';

    if (cache.isPersonCacheValid(fullUrl)) {
      final cached = cache.getCachedPerson(fullUrl);
      if (cached != null) return cached;
    }

    final html = await api.getPersonHtml(fullUrl);
    final detail = parsePersonPage(html, fullUrl);
    await cache.cachePerson(detail, fullUrl);
    return detail;
  }

  @override
  Future<MediaDetail> getMediaDetail(
    String url, {
    int? postId,
    String? type,
    Media? seedMedia,
  }) async {
    final uri = Uri.tryParse(url);
    final path = uri?.path ?? url;

    final resolvedType = _resolveType(type, seedMedia?.type, path);
    int? resolvedId = postId ?? seedMedia?.postId ?? _extractMovieId(path);

    if (resolvedId != null) {
      final key = '$resolvedType:$resolvedId';
      if (cache.isDetailCacheValid(key)) {
        final cached = cache.getCachedDetail(key);
        if (cached != null) return cached;
      }
    } else if (cache.isDetailCacheValid(url)) {
      final cached = cache.getCachedDetail(url);
      if (cached != null) return cached;
    }

    // Resolve missing series id from slug if needed before parallel fetch
    String? html;
    Object? htmlError;
    if (resolvedId == null && resolvedType == 'series') {
      final slug = _extractSeriesSlug(path);
      if (slug != null && slug.isNotEmpty) {
        try {
          resolvedId = await api.findSeriesIdBySlug(slug);
        } catch (_) {
          // Will try extracting from HTML box.play below.
        }
      }
      if (resolvedId == null) {
        try {
          html = await api.client.getText(url);
          resolvedId = parseSeriesBox(html)?.postIdFromPlay;
        } catch (e) {
          htmlError = e;
        }
      }
    }

    final cacheKey = resolvedId != null ? '$resolvedType:$resolvedId' : url;
    if (resolvedId != null && cache.isDetailCacheValid(cacheKey)) {
      final cached = cache.getCachedDetail(cacheKey);
      if (cached != null) return cached;
    }

    final knownMedia =
        seedMedia ?? (resolvedId != null ? _mediaById[resolvedId] : null);

    // Run HTML download-box fetch, WP REST metadata, credits, and optional fallback in parallel
    Object? restError;
    final htmlFuture = html != null
        ? Future<String?>.value(html)
        : (htmlError != null
            ? Future<String?>.value(null)
            : api.client.getText(url).then<String?>((v) => v).catchError((Object e) {
                htmlError = e;
                return null;
              }));

    final restFuture = resolvedId != null
        ? (resolvedType == 'series'
                ? api.getSeries(resolvedId)
                : api.getPost(resolvedId))
            .catchError((Object e) {
              restError = e;
              return const <String, dynamic>{};
            })
        : Future<Map<String, dynamic>>.value(const {});

    final creditsFuture = resolvedId != null
        ? api
            .getCreditsHtml(resolvedId)
            .then((h) => parseCredits(h))
            .catchError((_) => const <Cast>[])
        : Future<List<Cast>>.value(const []);

    final fallbackFuture = knownMedia == null
        ? _lookupFallbackMedia(path, resolvedId)
        : Future<Media?>.value(knownMedia);

    final results = await Future.wait<dynamic>([
      htmlFuture,
      restFuture,
      creditsFuture,
      fallbackFuture,
    ]);

    html = results[0] as String?;
    final rest = results[1] as Map<String, dynamic>;
    final cast = results[2] as List<Cast>;
    final meta = results[3] as Media?;

    // Only fail the screen if both HTML and WP REST failed (e.g. truly offline)
    if (html == null && rest.isEmpty) {
      if (restError != null) throw restError!;
      if (htmlError != null) throw htmlError!;
    }

    final seriesBox =
        (html != null && resolvedType == 'series') ? parseSeriesBox(html) : null;
    final movieBox =
        (html != null && resolvedType != 'series') ? parseMovieBox(html) : null;

    final synopsis = _extractSynopsis(rest);
    final featuredUrl = _extractFeaturedImage(rest);
    final featuredMediaId = rest['featured_media'] is int
        ? rest['featured_media'] as int
        : int.tryParse('${rest['featured_media'] ?? ''}');
    final genres = _extractGenres(rest);
    final restTitle = _extractRestTitle(rest);

    final posterUrl = featuredUrl ?? meta?.posterUrl;
    final trailerUrl = html != null ? parseTrailerUrl(html) : null;
    String? backdropUrl = html != null ? parseBackdropUrl(html) : null;
    if (backdropUrl == null && resolvedId != null) {
      try {
        final rawBackdrop = await api.getBackdropFromMedia(
          resolvedId,
          excludeMediaId: featuredMediaId,
        );
        if (rawBackdrop != null && rawBackdrop.isNotEmpty) {
          final resolved = resolveImage(rawBackdrop);
          if (resolved.isNotEmpty) backdropUrl = resolved;
        }
      } catch (_) {
        // Leave backdrop null if unavailable.
      }
    }
    final displayTitle = (meta?.title.isNotEmpty == true)
        ? meta!.title
        : (restTitle ?? '');

    final MediaDetail detail;
    if (resolvedType == 'series') {
      detail = SeriesDetail(
        postId: resolvedId,
        title: displayTitle,
        titleFa: meta?.titleFa,
        posterUrl: posterUrl,
        backdropUrl: backdropUrl,
        year: meta?.year,
        rating: meta?.rating,
        votes: meta?.votes,
        imdbId: meta?.imdbId,
        genres: genres,
        time: seriesBox?.medianMinutes,
        subtitle: meta?.subtitle,
        doubled: meta?.doubled,
        url: url,
        synopsis: synopsis,
        trailerUrl: trailerUrl,
        cast: cast,
        downloadLinks: seriesBox?.toDownloadLinks() ?? const [],
        seasons: seriesBox?.seasonCount,
        episodes: seriesBox?.episodeCount,
        status: seriesBox?.status,
      );
    } else {
      detail = MovieDetail(
        postId: resolvedId,
        title: displayTitle,
        titleFa: meta?.titleFa,
        posterUrl: posterUrl,
        backdropUrl: backdropUrl,
        year: meta?.year,
        rating: meta?.rating,
        votes: meta?.votes,
        imdbId: meta?.imdbId,
        genres: genres,
        time: movieBox?.runtimeMinutes,
        subtitle: meta?.subtitle,
        doubled: meta?.doubled,
        url: url,
        synopsis: synopsis,
        trailerUrl: trailerUrl,
        cast: cast,
        downloadLinks: movieBox?.links ?? const [],
      );
    }

    if (htmlError == null) {
      await cache.cacheDetails(detail, cacheKey);
    }
    return detail;
  }

  @override
  Future<void> clearCache() async {
    await cache.forceClear();
  }

  String _resolveType(String? routeType, String? seedType, String path) {
    if (routeType == 'series' || seedType == 'series') return 'series';
    if (routeType == 'movie' || seedType == 'movie') return 'movie';
    if (path.contains('/series/')) return 'series';
    return 'movie';
  }

  int? _extractMovieId(String path) {
    final match = RegExp(r'^/(\d+)/').firstMatch(path);
    return match != null ? int.tryParse(match.group(1)!) : null;
  }

  String? _extractSeriesSlug(String path) {
    final match = RegExp(r'/series/([^/]+)/?').firstMatch(path);
    return match?.group(1);
  }

  Future<Media?> _lookupFallbackMedia(String path, int? postId) async {
    final segments = path.split('/').where((s) => s.isNotEmpty).toList();
    if (segments.isEmpty) return null;
    final rawSlug = segments.last;
    final query = rawSlug.replaceAll('-', ' ').trim();
    if (query.isEmpty) return null;

    try {
      final hits = await api.quickSearch(q: query, limit: 5);
      final posts = hits.where((h) => h.isPost).toList();
      if (posts.isEmpty) return null;
      final match = postId != null
          ? posts.where((h) => h.postId == postId).firstOrNull
          : posts.first;
      if (match == null) return null;
      final media = match.toMedia();
      if (media.postId != null) {
        _mediaById[media.postId!] = media;
      }
      return media;
    } catch (_) {
      return null;
    }
  }

  String? _extractSynopsis(Map<String, dynamic> rest) {
    final excerpt = rest['excerpt'];
    if (excerpt is Map && excerpt['rendered'] is String) {
      final stripped = (excerpt['rendered'] as String)
          .replaceAll(RegExp(r'<[^>]*>'), ' ')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      final decoded = decodeEntities(stripped);
      return decoded.isNotEmpty ? decoded : null;
    }
    return null;
  }

  String? _extractFeaturedImage(Map<String, dynamic> rest) {
    final embedded = rest['_embedded'];
    if (embedded is Map) {
      final media = embedded['wp:featuredmedia'];
      if (media is List && media.isNotEmpty && media.first is Map) {
        final src = (media.first as Map)['source_url']?.toString();
        if (src != null && src.trim().isNotEmpty) {
          return resolveImage(src);
        }
      }
    }
    return null;
  }

  List<String> _extractGenres(Map<String, dynamic> rest) {
    final classList = rest['class_list'];
    if (classList is! List) return const [];

    final genres = <String>[];
    for (final entry in classList) {
      final s = entry.toString();
      if (s.startsWith('genres-')) {
        final slug = s.substring('genres-'.length);
        final prettified = slug
            .split('-')
            .where((p) => p.isNotEmpty)
            .map((p) => p[0].toUpperCase() + p.substring(1))
            .join(' ');
        if (prettified.isNotEmpty) genres.add(prettified);
      }
    }
    return genres;
  }

  String? _extractRestTitle(Map<String, dynamic> rest) {
    final title = rest['title'];
    if (title is Map && title['rendered'] is String) {
      final decoded = decodeEntities(title['rendered'] as String).trim();
      return decoded.isNotEmpty ? decoded : null;
    }
    return null;
  }
}
