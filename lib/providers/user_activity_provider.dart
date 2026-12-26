import 'package:flutter/material.dart';
import 'package:filmara/core/services/activity_transfer_codec.dart';
import 'package:filmara/core/services/user_activity_service.dart';
import 'package:filmara/core/utils/episode_utils.dart';
import 'package:filmara/data/models/media/series_detail.dart';
import 'package:filmara/data/models/user/user_activity.dart';

class UserActivityProvider extends ChangeNotifier {
  final UserActivityService _service;

  UserActivityProvider(this._service) {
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

  List<WatchedItem> get watchedHistory => _watchedHistory;
  List<WatchedItem> get watchedMovies => _watchedMovies;
  List<SeriesProgress> get seriesProgressList => _seriesProgressList;
  List<WatchlistItem> get watchlist => _watchlist;
  List<WatchlistItem> get favorites => _favorites;
  bool get isLoading => _isLoading;
  bool get isLoaded => _loaded;
  String? get error => _error;

  int get totalWatchedEpisodesCount =>
      _seriesProgressList.fold(0, (sum, s) => sum + s.watchedCount);

  // Synchronous lookup getters for instant UI updates
  bool isMovieWatched(String mediaUrl) => _watchedKeys.contains(mediaUrl);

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
