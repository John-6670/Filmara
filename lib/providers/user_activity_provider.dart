import 'package:flutter/material.dart';
import 'package:filmara/core/services/activity_transfer_codec.dart';
import 'package:filmara/core/services/series_update_service.dart';
import 'package:filmara/core/services/user_activity_service.dart';
import 'package:filmara/core/utils/episode_utils.dart';
import 'package:filmara/data/models/media/media.dart';
import 'package:filmara/data/models/media/series_detail.dart';
import 'package:filmara/data/models/user/user_activity.dart';
import 'package:filmara/data/repositories/media_repository.dart';

class UserActivityProvider extends ChangeNotifier {
  final UserActivityService _service;
  final SeriesUpdateService? _seriesUpdateService;
  final MediaRepository? _mediaRepository;

  UserActivityProvider(
    this._service, {
    SeriesUpdateService? seriesUpdateService,
    MediaRepository? mediaRepository,
  })  : _seriesUpdateService = seriesUpdateService,
        _mediaRepository = mediaRepository {
    loadAll();
  }

  List<WatchedItem> _watchedHistory = [];
  List<WatchedItem> _watchedMovies = [];
  List<SeriesProgress> _seriesProgressList = [];
  Set<String> _watchedKeys = {};
  Map<String, Set<String>> _seriesWatchedEpisodes = {};

  List<WatchlistItem> _watchlist = [];
  Set<String> _watchlistUrls = {};

  List<WatchlistItem> _favorites = [];
  Set<String> _favoriteUrls = {};

  bool _isLoading = false;
  bool _loaded = false;
  String? _error;
  Map<String, int> _newEpisodesBySeriesUrl = {};
  final Set<String> _togglingWatchUrls = {};

  List<WatchedItem> get watchedHistory => _watchedHistory;
  List<WatchedItem> get watchedMovies => _watchedMovies;
  List<SeriesProgress> get seriesProgressList => _seriesProgressList;
  List<SeriesProgress> get continueWatchingList =>
      _seriesProgressList.where((s) => !s.isCompleted).toList(growable: false);
  List<WatchlistItem> get watchlist => _watchlist;
  List<WatchlistItem> get favorites => _favorites;
  Map<String, int> get newEpisodesBySeriesUrl => _newEpisodesBySeriesUrl;
  bool get isLoading => _isLoading;
  bool get isLoaded => _loaded;
  String? get error => _error;

  Future<void> checkForNewEpisodes({bool force = false}) async {
    final service = _seriesUpdateService;
    if (service == null) return;
    _newEpisodesBySeriesUrl = await service.checkForUpdates(
      _seriesProgressList,
      force: force,
    );
    notifyListeners();
  }

  Future<void> clearNewEpisodeBadge(String mediaUrl) async {
    if (!_newEpisodesBySeriesUrl.containsKey(mediaUrl)) return;
    final updated = Map<String, int>.from(_newEpisodesBySeriesUrl)
      ..remove(mediaUrl);
    _newEpisodesBySeriesUrl = updated;
    notifyListeners();
    await _seriesUpdateService?.clearBadge(mediaUrl);
  }

  int get totalWatchedEpisodesCount =>
      _seriesProgressList.fold(0, (sum, s) => sum + s.watchedCount);

  // Synchronous lookup getters for instant UI updates
  bool isMovieWatched(String mediaUrl) => _watchedKeys.contains(mediaUrl);

  bool isTogglingWatch(String mediaUrl) => _togglingWatchUrls.contains(mediaUrl);

  bool isSeriesCompleted(String mediaUrl) =>
      _seriesProgressList.any((s) => s.mediaUrl == mediaUrl && s.isCompleted);

  bool isMediaWatched(Media media) => media.type == 'series'
      ? isSeriesCompleted(media.url)
      : isMovieWatched(media.url);

  bool isEpisodeWatched(String mediaUrl, String episodeId) =>
      _seriesWatchedEpisodes[mediaUrl]?.contains(episodeId) ?? false;

  Set<String> watchedEpisodesFor(String mediaUrl) =>
      _seriesWatchedEpisodes[mediaUrl] ?? const {};

  int watchedEpisodeCountFor(String mediaUrl) =>
      _seriesWatchedEpisodes[mediaUrl]?.length ?? 0;

  bool isInWatchlistSync(String mediaUrl) => _watchlistUrls.contains(mediaUrl);

  bool isFavoriteSync(String mediaUrl) => _favoriteUrls.contains(mediaUrl);

  // Load all user activity data
  Future<void> loadAll() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await Future.wait([
        _refreshWatchedState(),
        _loadWatchlist(),
        _loadFavorites(),
      ]);
      if (_seriesUpdateService != null) {
        _newEpisodesBySeriesUrl = _seriesUpdateService.getCachedNewEpisodes();
      }
      _loaded = true;
    } catch (e) {
      _error = 'خطا در بارگذاری اطلاعات کاربری';
      debugPrint('Error loading user activity: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _refreshWatchedState() async {
    final all = await _service.getAllWatchedItems();
    final active = all.where((item) => item.isWatched).toList();

    _watchedHistory = active;
    _watchedKeys = active.map((e) => e.storageKey).toSet();
    _watchedMovies = active.where((e) => e.mediaType != 'series').toList();

    final epMap = <String, Set<String>>{};
    for (final item in active) {
      if (item.mediaType == 'series' &&
          item.episodeId != null &&
          item.episodeId!.isNotEmpty) {
        epMap.putIfAbsent(item.mediaUrl, () => {}).add(item.episodeId!);
      }
    }
    _seriesWatchedEpisodes = epMap;
    _seriesProgressList = await _service.getSeriesProgressList();
  }

  Future<void> _loadWatchlist() async {
    _watchlist = await _service.getWatchlist();
    _watchlistUrls = _watchlist.map((e) => e.mediaUrl).toSet();
  }

  Future<void> _loadFavorites() async {
    _favorites = await _service.getFavorites();
    _favoriteUrls = _favorites.map((e) => e.mediaUrl).toSet();
  }

  // Watched methods
  Future<void> refreshWatchedHistory() async {
    await _refreshWatchedState();
    notifyListeners();
  }

  Future<bool> isWatched(String storageKey) async {
    return _service.isWatched(storageKey);
  }

  Future<void> toggleWatched(String storageKey) async {
    await _service.toggleWatched(storageKey);
    await _refreshWatchedState();
    notifyListeners();
  }

  Future<void> markMovieWatched({
    required String mediaUrl,
    required String mediaTitle,
    String? mediaPoster,
    int? postId,
  }) async {
    await _service.markWatched(
      mediaUrl: mediaUrl,
      postId: postId,
      mediaTitle: mediaTitle,
      mediaPoster: mediaPoster,
      mediaType: 'movie',
    );
    await _refreshWatchedState();
    notifyListeners();
  }

  Future<bool> toggleMovieWatched({
    required String mediaUrl,
    required String mediaTitle,
    String? mediaPoster,
    int? postId,
  }) async {
    final nextState = !isMovieWatched(mediaUrl);
    await _service.setWatched(
      mediaUrl: mediaUrl,
      postId: postId,
      mediaTitle: mediaTitle,
      mediaPoster: mediaPoster,
      mediaType: 'movie',
      isWatched: nextState,
    );
    await _refreshWatchedState();
    notifyListeners();
    return nextState;
  }

  Future<void> markEpisodeWatched({
    required String mediaUrl,
    required String mediaTitle,
    String? mediaPoster,
    int? postId,
    required String episodeId,
    String? seasonLabel,
    String? episodeLabel,
    required int totalEpisodes,
  }) async {
    await _service.markWatched(
      mediaUrl: mediaUrl,
      postId: postId,
      mediaTitle: mediaTitle,
      mediaPoster: mediaPoster,
      mediaType: 'series',
      episodeId: episodeId,
      seasonLabel: seasonLabel,
      episodeLabel: episodeLabel,
      totalEpisodes: totalEpisodes,
    );
    await _refreshWatchedState();
    notifyListeners();
  }

  Future<bool> toggleEpisodeWatched({
    required String mediaUrl,
    required String mediaTitle,
    String? mediaPoster,
    int? postId,
    required String episodeId,
    String? seasonLabel,
    String? episodeLabel,
    required int totalEpisodes,
  }) async {
    final nextState = !isEpisodeWatched(mediaUrl, episodeId);
    await _service.setWatched(
      mediaUrl: mediaUrl,
      postId: postId,
      mediaTitle: mediaTitle,
      mediaPoster: mediaPoster,
      mediaType: 'series',
      episodeId: episodeId,
      seasonLabel: seasonLabel,
      episodeLabel: episodeLabel,
      totalEpisodes: totalEpisodes,
      isWatched: nextState,
    );
    await _refreshWatchedState();
    notifyListeners();
    return nextState;
  }

  Future<void> setSeasonWatched({
    required SeriesDetail series,
    required SeasonEpisodes season,
    required int totalEpisodes,
    required bool watched,
  }) async {
    final now = DateTime.now();
    final items = season.episodes
        .map(
          (ep) => WatchedItem(
            mediaUrl: series.url,
            postId: series.postId,
            mediaTitle: series.title,
            mediaPoster: series.posterUrl,
            mediaType: 'series',
            watchedAt: now,
            episodeId: ep.episodeId,
            seasonLabel: season.seasonLabel,
            episodeLabel: '${season.seasonLabel} • ${ep.displayLabel}',
            totalEpisodes: totalEpisodes,
            isWatched: watched,
          ),
        )
        .toList();

    await _service.setEpisodesWatchedBatch(items, isWatched: watched);
    await _refreshWatchedState();
    notifyListeners();
  }

  /// Syncs every episode across all [seasons] of [series] to the same
  /// [watched] state (never inverting already-watched episodes individually).
  Future<void> setSeriesWatched({
    required SeriesDetail series,
    required List<SeasonEpisodes> seasons,
    required int totalEpisodes,
    required bool watched,
  }) async {
    final now = DateTime.now();
    final items = <WatchedItem>[
      for (final season in seasons)
        for (final ep in season.episodes)
          WatchedItem(
            mediaUrl: series.url,
            postId: series.postId,
            mediaTitle: series.title,
            mediaPoster: series.posterUrl,
            mediaType: 'series',
            watchedAt: now,
            episodeId: ep.episodeId,
            seasonLabel: season.seasonLabel,
            episodeLabel: '${season.seasonLabel} • ${ep.displayLabel}',
            totalEpisodes: totalEpisodes,
            isWatched: watched,
          ),
    ];
    if (items.isEmpty) return;

    await _service.setEpisodesWatchedBatch(items, isWatched: watched);
    await _refreshWatchedState();
    notifyListeners();
  }

  Future<void> removeWatchedMedia(String mediaUrl) async {
    await _service.removeWatchedMedia(mediaUrl);
    await _refreshWatchedState();
    if (_newEpisodesBySeriesUrl.containsKey(mediaUrl)) {
      final updated = Map<String, int>.from(_newEpisodesBySeriesUrl)
        ..remove(mediaUrl);
      _newEpisodesBySeriesUrl = updated;
      await _seriesUpdateService?.clearBadge(mediaUrl);
    }
    notifyListeners();
  }

  Future<bool?> toggleMediaWatchedQuick(
    Media media, {
    MediaRepository? repositoryOverride,
  }) async {
    if (_togglingWatchUrls.contains(media.url)) return null;

    if (media.type != 'series') {
      if (isMovieWatched(media.url)) {
        await removeWatchedMedia(media.url);
        return false;
      } else {
        await markMovieWatched(
          mediaUrl: media.url,
          postId: media.postId,
          mediaTitle: media.title,
          mediaPoster: media.posterUrl,
        );
        return true;
      }
    }

    if (isSeriesCompleted(media.url)) {
      await removeWatchedMedia(media.url);
      return false;
    }

    _togglingWatchUrls.add(media.url);
    notifyListeners();
    try {
      final repo = repositoryOverride ?? _mediaRepository;
      if (repo == null) {
        throw StateError('MediaRepository is not configured');
      }

      final detail = await repo.getMediaDetail(
        media.url,
        postId: media.postId,
        type: 'series',
        seedMedia: media,
      );
      if (detail is! SeriesDetail) return null;

      final seasons = extractSeriesSeasons(detail);
      final totalEpisodes = resolveTotalEpisodes(detail, seasons);
      final now = DateTime.now();

      final List<WatchedItem> items;
      if (seasons.isNotEmpty) {
        items = [
          for (final season in seasons)
            for (final ep in season.episodes)
              WatchedItem(
                mediaUrl: media.url,
                postId: detail.postId ?? media.postId,
                mediaTitle: detail.title.isNotEmpty ? detail.title : media.title,
                mediaPoster: detail.posterUrl ?? media.posterUrl,
                mediaType: 'series',
                watchedAt: now,
                episodeId: ep.episodeId,
                seasonLabel: season.seasonLabel,
                episodeLabel: '${season.seasonLabel} • ${ep.displayLabel}',
                totalEpisodes: totalEpisodes,
                isWatched: true,
              ),
        ];
      } else if (totalEpisodes > 0) {
        items = [
          for (var i = 1; i <= totalEpisodes; i++)
            WatchedItem(
              mediaUrl: media.url,
              postId: detail.postId ?? media.postId,
              mediaTitle: detail.title.isNotEmpty ? detail.title : media.title,
              mediaPoster: detail.posterUrl ?? media.posterUrl,
              mediaType: 'series',
              watchedAt: now,
              episodeId: buildEpisodeId(0, '$i'),
              seasonLabel: 'فصل 1',
              episodeLabel: 'فصل 1 • قسمت $i',
              totalEpisodes: totalEpisodes,
              isWatched: true,
            ),
        ];
      } else {
        return null;
      }

      await _service.setEpisodesWatchedBatch(items, isWatched: true);
      await _refreshWatchedState();
      if (_newEpisodesBySeriesUrl.containsKey(media.url)) {
        final updated = Map<String, int>.from(_newEpisodesBySeriesUrl)
          ..remove(media.url);
        _newEpisodesBySeriesUrl = updated;
        await _seriesUpdateService?.clearBadge(media.url);
      }
      return true;
    } finally {
      _togglingWatchUrls.remove(media.url);
      notifyListeners();
    }
  }

  // Watchlist methods
  Future<void> addToWatchlist(WatchlistItem item) async {
    await _service.addToWatchlist(item);
    await _loadWatchlist();
    notifyListeners();
  }

  Future<void> removeFromWatchlist(String mediaId) async {
    await _service.removeFromWatchlist(mediaId);
    await _loadWatchlist();
    notifyListeners();
  }

  Future<bool> toggleWatchlist(WatchlistItem item) async {
    final currentlyIn = isInWatchlistSync(item.mediaUrl);
    if (currentlyIn) {
      await _service.removeFromWatchlist(item.mediaUrl);
    } else {
      await _service.addToWatchlist(item);
    }
    await _loadWatchlist();
    notifyListeners();
    return !currentlyIn;
  }

  Future<bool> isInWatchlist(String mediaId) async {
    return _service.isInWatchlist(mediaId);
  }

  // Favorites methods
  Future<void> addToFavorites(WatchlistItem item) async {
    await _service.addToFavorites(item);
    await _loadFavorites();
    notifyListeners();
  }

  Future<void> removeFromFavorites(String mediaId) async {
    await _service.removeFromFavorites(mediaId);
    await _loadFavorites();
    notifyListeners();
  }

  Future<bool> toggleFavorite(WatchlistItem item) async {
    final currentlyFav = isFavoriteSync(item.mediaUrl);
    if (currentlyFav) {
      await _service.removeFromFavorites(item.mediaUrl);
    } else {
      await _service.addToFavorites(item);
    }
    await _loadFavorites();
    notifyListeners();
    return !currentlyFav;
  }

  Future<bool> isFavorite(String mediaId) async {
    return _service.isFavorite(mediaId);
  }

  Future<void> clearWatchedHistory() async {
    await _service.clearWatchedHistory();
    _watchedHistory = [];
    _watchedMovies = [];
    _seriesProgressList = [];
    _watchedKeys = {};
    _seriesWatchedEpisodes = {};
    notifyListeners();
  }

  Future<void> clearAllActivity() async {
    await _service.clearAllActivity();
    _watchedHistory = [];
    _watchedMovies = [];
    _seriesProgressList = [];
    _watchedKeys = {};
    _seriesWatchedEpisodes = {};
    _watchlist = [];
    _watchlistUrls = {};
    _favorites = [];
    _favoriteUrls = {};
    notifyListeners();
  }

  Future<ActivityBundle> exportActivityBundle() {
    return _service.exportBundle();
  }

  Future<ActivityImportResult> importActivityBundle(
    ActivityBundle bundle,
  ) async {
    final result = await _service.importBundleMerge(bundle);
    await Future.wait([
      _refreshWatchedState(),
      _loadWatchlist(),
      _loadFavorites(),
    ]);
    notifyListeners();
    return result;
  }
}
