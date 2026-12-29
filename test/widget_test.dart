import 'package:filmara/core/services/activity_transfer_codec.dart';
import 'package:filmara/core/services/app_settings_service.dart';
import 'package:filmara/core/services/cache_service.dart';
import 'package:filmara/core/services/download_manager_service.dart';
import 'package:filmara/core/services/user_activity_service.dart';
import 'package:filmara/data/models/download/download_task.dart';
import 'package:filmara/data/models/home/home_data.dart';
import 'package:filmara/data/models/media/cast.dart';
import 'package:filmara/data/models/media/download_link.dart';
import 'package:filmara/data/models/media/media.dart';
import 'package:filmara/data/models/media/media_detail.dart';
import 'package:filmara/data/models/media/movie_detail.dart';
import 'package:filmara/data/models/media/person_detail.dart';
import 'package:filmara/data/models/media/series_detail.dart';
import 'package:filmara/data/models/user/user_activity.dart';
import 'package:filmara/data/repositories/media_repository.dart';
import 'package:filmara/presentation/screens/details/movie_detail_screen.dart';
import 'package:filmara/presentation/screens/profile/profile_screen.dart';
import 'package:filmara/presentation/screens/search/search_screen.dart';
import 'package:filmara/presentation/screens/settings/settings_screen.dart';
import 'package:filmara/presentation/widgets/details/detail_backdrop.dart';
import 'package:filmara/presentation/widgets/details/download_bottom_sheet.dart';
import 'package:filmara/presentation/widgets/details/download_link_tile.dart';
import 'package:filmara/presentation/widgets/details/series_episodes_section.dart';
import 'package:filmara/presentation/widgets/details/trailer_fullscreen_page.dart';
import 'package:filmara/presentation/widgets/details/trailer_playback_controller.dart';
import 'package:filmara/presentation/widgets/home/movie_card.dart';
import 'package:filmara/presentation/widgets/navigation/main_shell.dart';
import 'package:filmara/presenters/detail_presenter.dart';
import 'package:filmara/presenters/search_presenter.dart';
import 'package:filmara/providers/app_settings_provider.dart';
import 'package:filmara/providers/detail_provider.dart';
import 'package:filmara/providers/download_provider.dart';
import 'package:filmara/providers/search_provider.dart';
import 'package:filmara/providers/user_activity_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class _InMemoryUserActivityService extends UserActivityService {
  final Map<String, WatchedItem> _watched = {};
  final Map<String, WatchlistItem> _watchlist = {};
  final Map<String, WatchlistItem> _favorites = {};

  _InMemoryUserActivityService() : super(cache: CacheService());

  @override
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
    _watched[key] = WatchedItem(
      mediaUrl: mediaUrl,
      postId: postId,
      mediaTitle: mediaTitle,
      mediaPoster: mediaPoster,
      mediaType: mediaType,
      watchedAt: DateTime.now(),
      episodeId: episodeId,
      seasonLabel: seasonLabel,
      episodeLabel: episodeLabel,
      totalEpisodes: totalEpisodes,
      isWatched: isWatched,
    );
  }

  @override
  Future<void> setEpisodesWatchedBatch(
    List<WatchedItem> items, {
    required bool isWatched,
  }) async {
    for (final item in items) {
      _watched[item.storageKey] = item.copyWith(isWatched: isWatched);
    }
  }

  @override
  Future<void> toggleWatched(String storageKey) async {
    final existing = _watched[storageKey];
    if (existing != null) {
      _watched[storageKey] = existing.copyWith(isWatched: !existing.isWatched);
    }
  }

  @override
  Future<bool> isWatched(String storageKey) async =>
      _watched[storageKey]?.isWatched ?? false;

  @override
  Future<List<WatchedItem>> getAllWatchedItems() async =>
      _watched.values.toList()
        ..sort((a, b) => b.watchedAt.compareTo(a.watchedAt));

  @override
  Future<List<SeriesProgress>> getSeriesProgressList() async {
    final grouped = <String, List<WatchedItem>>{};
    for (final item in _watched.values) {
      if (item.isWatched && item.mediaType == 'series') {
        grouped.putIfAbsent(item.mediaUrl, () => []).add(item);
      }
    }
    return grouped.entries.map((entry) {
      final items = entry.value;
      final latest = items.first;
      return SeriesProgress(
        mediaUrl: entry.key,
        postId: latest.postId,
        mediaTitle: latest.mediaTitle,
        mediaPoster: latest.mediaPoster,
        watchedEpisodeIds: items
            .map((e) => e.episodeId)
            .whereType<String>()
            .toSet(),
        totalEpisodes: items
            .map((e) => e.totalEpisodes ?? 0)
            .fold(0, (a, b) => a > b ? a : b),
        lastWatchedAt: latest.watchedAt,
        lastEpisodeLabel: latest.episodeLabel,
      );
    }).toList();
  }

  @override
  Future<void> clearWatchedHistory() async => _watched.clear();

  @override
  Future<void> removeWatchedMedia(String mediaUrl) async {
    _watched.removeWhere(
      (key, value) => key == mediaUrl || value.mediaUrl == mediaUrl,
    );
  }

  @override
  Future<void> addToWatchlist(WatchlistItem item) async =>
      _watchlist[item.storageKey] = item;

  @override
  Future<void> removeFromWatchlist(String mediaId) async =>
      _watchlist.remove(mediaId);

  @override
  Future<bool> isInWatchlist(String mediaId) async =>
      _watchlist.containsKey(mediaId);

  @override
  Future<List<WatchlistItem>> getWatchlist() async => _watchlist.values.toList();

  @override
  Future<void> addToFavorites(WatchlistItem item) async =>
      _favorites[item.storageKey] = item;

  @override
  Future<void> removeFromFavorites(String mediaId) async =>
      _favorites.remove(mediaId);

  @override
  Future<bool> isFavorite(String mediaId) async =>
      _favorites.containsKey(mediaId);

  @override
  Future<List<WatchlistItem>> getFavorites() async => _favorites.values.toList();

  @override
  Future<void> clearAllActivity() async {
    _watched.clear();
    _watchlist.clear();
    _favorites.clear();
  }

  @override
  Future<ActivityBundle> exportBundle() async => ActivityBundle(
        watched: _watched.values.toList(),
        watchlist: _watchlist.values.toList(),
        favorites: _favorites.values.toList(),
      );

  @override
  Future<ActivityImportResult> importBundleMerge(ActivityBundle bundle) async {
    int addedW = 0;
    int skipped = 0;
    for (final item in bundle.watched) {
      if (_watched.containsKey(item.storageKey)) {
        skipped++;
      } else {
        _watched[item.storageKey] = item;
        addedW++;
      }
    }
    return ActivityImportResult(addedWatched: addedW, skippedExisting: skipped);
  }
}

void main() {
  testWidgets('DownloadLinkTile shows episode, quality, and formatted size',
      (tester) async {
    const link = DownloadLink(
      type: 'dubbed',
      quality: '1080p BluRay x264',
      spec: 'BluRay x264',
      url: 'https://example.com/ep1.mkv?v=123456789012',
      episode: '1',
      sizeMb: 1536,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DownloadLinkTile(
            link: link,
            icon: Icons.download_rounded,
            onTap: () {},
          ),
        ),
      ),
    );

    expect(find.text('قسمت 1'), findsOneWidget);
    expect(find.text('1080p BluRay x264 • 1.5 GB'), findsOneWidget);
    expect(find.byIcon(Icons.mic_rounded), findsOneWidget);
  });

  testWidgets('SeriesEpisodesSection updates progress bar on episode tap',
      (tester) async {
    final activityProvider = UserActivityProvider(_InMemoryUserActivityService());
    await activityProvider.loadAll();

    final series = SeriesDetail(
      postId: 637,
      title: 'Test Series',
      url: 'https://www.f2mx.top/series/test-series/',
      seasons: 1,
      episodes: 2,
      downloadLinks: const [
        DownloadLink(
          type: 'subtitle',
          quality: '720p',
          url: 'https://example.com/s1e1.mkv',
          season: 'فصل 1',
          seasonIndex: 0,
          episode: '1',
        ),
        DownloadLink(
          type: 'subtitle',
          quality: '720p',
          url: 'https://example.com/s1e2.mkv',
          season: 'فصل 1',
          seasonIndex: 0,
          episode: '2',
        ),
      ],
    );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: activityProvider,
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: SeriesEpisodesSection(series: series),
            ),
          ),
        ),
      ),
    );

    expect(find.text('0%'), findsOneWidget);
    expect(find.text('0 از 2 قسمت تماشا شده'), findsOneWidget);

    await tester.tap(find.text('قسمت 1'));
    await tester.pumpAndSettle();

    expect(find.text('50%'), findsOneWidget);
    expect(find.text('1 از 2 قسمت تماشا شده'), findsOneWidget);
  });

  testWidgets('ProfileScreen displays watched movies and series progress',
      (tester) async {
    final activityProvider = UserActivityProvider(_InMemoryUserActivityService());
    await activityProvider.markMovieWatched(
      mediaUrl: 'https://www.f2mx.top/4492/el-camino/',
      postId: 4492,
      mediaTitle: 'El Camino',
    );
    await activityProvider.markEpisodeWatched(
      mediaUrl: 'https://www.f2mx.top/series/breaking-bad/',
      postId: 637,
      mediaTitle: 'Breaking Bad',
      episodeId: 'S01E01',
      seasonLabel: 'فصل 1',
      episodeLabel: 'فصل 1 • قسمت 1',
      totalEpisodes: 4,
    );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: activityProvider,
        child: const MaterialApp(
          home: ProfileScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Breaking Bad'), findsOneWidget);
    expect(find.text('1 / 4 قسمت'), findsOneWidget);
    expect(find.text('25%'), findsOneWidget);
    expect(find.text('El Camino'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.byKey(const ValueKey('profile_settings_button')), findsOneWidget);
  });

  testWidgets(
      'SettingsScreen displays QR options and erases all tracked activity',
      (tester) async {
    final activityProvider = UserActivityProvider(_InMemoryUserActivityService());
    await activityProvider.markMovieWatched(
      mediaUrl: 'https://www.f2mx.top/4492/el-camino/',
      postId: 4492,
      mediaTitle: 'El Camino',
    );
    expect(activityProvider.watchedMovies, hasLength(1));

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: activityProvider,
        child: const MaterialApp(
          home: SettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('settings_export_qr')), findsOneWidget);
    expect(find.byKey(const ValueKey('settings_import_qr')), findsOneWidget);
    expect(find.byKey(const ValueKey('settings_erase_all')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('settings_erase_all')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('پاک کردن همه'));
    await tester.pumpAndSettle();

    expect(activityProvider.watchedMovies, isEmpty);
    expect(activityProvider.watchlist, isEmpty);
    expect(activityProvider.favorites, isEmpty);
  });

  testWidgets(
      'FloatingBottomDock places pill nav with Home/Profile and circular Search at bottom-right',
      (tester) async {
    int selectedTab = 0;
    bool searchTapped = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: FloatingBottomDock(
                currentIndex: selectedTab,
                onSelectTab: (i) => selectedTab = i,
                onSearchTap: () => searchTapped = true,
              ),
            ),
          ),
        ),
      ),
    );

    final pillFinder = find.byKey(const ValueKey('floating_pill_nav'));
    final searchFinder = find.byKey(const ValueKey('floating_search_button'));

    expect(pillFinder, findsOneWidget);
    expect(searchFinder, findsOneWidget);
    expect(find.text('خانه'), findsOneWidget);
    expect(find.text('پروفایل'), findsOneWidget);

    // Search button must be physically to the right of the pill nav bar
    final pillRect = tester.getRect(pillFinder);
    final searchRect = tester.getRect(searchFinder);
    expect(searchRect.left, greaterThan(pillRect.right));

    await tester.tap(find.text('پروفایل'));
    expect(selectedTab, 1);

    await tester.tap(searchFinder);
    expect(searchTapped, isTrue);
  });

  testWidgets('SettingsScreen persists trailer toggle and external player',
      (tester) async {
    final activityProvider = UserActivityProvider(_InMemoryUserActivityService());
    final settingsProvider = AppSettingsProvider(AppSettingsService());

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: activityProvider),
          ChangeNotifierProvider.value(value: settingsProvider),
        ],
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(settingsProvider.autoStreamTrailer, isTrue);
    await tester.tap(find.byKey(const ValueKey('settings_auto_stream_trailer')));
    await tester.pumpAndSettle();
    expect(settingsProvider.autoStreamTrailer, isFalse);

    await tester.tap(find.byKey(const ValueKey('settings_external_player')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('player_option_ask')));
    await tester.pumpAndSettle();
    expect(settingsProvider.externalPlayer, const PlayerChoice.ask());
  });

  testWidgets(
      'DetailBackdrop shows manual trailer play button when auto-stream is off',
      (tester) async {
    final settingsProvider = AppSettingsProvider(AppSettingsService());
    await settingsProvider.setAutoStreamTrailer(false);

    final movie = MovieDetail(
      title: 'Trailer Test',
      url: 'https://www.f2mx.top/1/trailer-test/',
      trailerUrl: 'https://cdn.example.com/trailer.mp4',
    );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: settingsProvider,
        child: MaterialApp(
          home: Scaffold(
            body: CustomScrollView(
              slivers: [
                DetailBackdrop(movie: movie, isLoading: false),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('trailer_manual_play_button')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('detail_share_button')), findsOneWidget);
  });

  testWidgets('DownloadBottomSheet restores preferred audio and quality',
      (tester) async {
    final activityProvider = UserActivityProvider(_InMemoryUserActivityService());
    final settingsProvider = AppSettingsProvider(AppSettingsService());
    await settingsProvider.setPreferredAudioType('دوبله');
    await settingsProvider.setPreferredQuality('1080p');

    final movie = MovieDetail(
      title: 'Pref Test',
      url: 'https://www.f2mx.top/2/pref-test/',
      downloadLinks: const [
        DownloadLink(
          type: 'subtitle',
          quality: '720p WEB-DL',
          url: 'https://cdn.example.com/sub720.mp4',
        ),
        DownloadLink(
          type: 'dubbed',
          quality: '720p BluRay',
          url: 'https://cdn.example.com/dub720.mp4',
        ),
        DownloadLink(
          type: 'dubbed',
          quality: '1080p BluRay',
          url: 'https://cdn.example.com/dub1080.mp4',
        ),
      ],
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: activityProvider),
          ChangeNotifierProvider.value(value: settingsProvider),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: DownloadBottomSheet(detail: movie, isDownload: true),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1080p BluRay'), findsAtLeastNWidgets(2));
  });

  testWidgets('SettingsScreen displays V3 version label', (tester) async {
    final activityProvider = UserActivityProvider(_InMemoryUserActivityService());
    final settingsProvider = AppSettingsProvider(AppSettingsService());

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: activityProvider),
          ChangeNotifierProvider.value(value: settingsProvider),
        ],
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final listView = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('settings_version_label')),
      200,
      scrollable: listView,
    );
    expect(find.textContaining('V3'), findsOneWidget);
  });

  testWidgets('DetailBackdrop places back button at top-right in RTL',
      (tester) async {
    final settingsProvider = AppSettingsProvider(AppSettingsService());
    await settingsProvider.setAutoStreamTrailer(false);

    final movie = MovieDetail(
      title: 'RTL Back Test',
      url: 'https://www.f2mx.top/3/rtl-test/',
      trailerUrl: 'https://cdn.example.com/trailer.mp4',
    );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: settingsProvider,
        child: MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: CustomScrollView(
                slivers: [
                  DetailBackdrop(movie: movie, isLoading: false),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final backRect = tester.getRect(find.byKey(const ValueKey('detail_back_button')));
    final shareRect = tester.getRect(find.byKey(const ValueKey('detail_share_button')));
    expect(backRect.left, greaterThan(shareRect.right));
    expect(
      find.byKey(const ValueKey('trailer_fullscreen_button')),
      findsOneWidget,
    );
  });

  test('TrailerPlaybackController clamps seeks and formats duration', () {
    final controller = TrailerPlaybackController();
    Duration? requested;
    controller.onSeekRequested = (d) => requested = d;

    controller.updateProgress(
      const Duration(seconds: 10),
      const Duration(seconds: 90),
    );
    expect(formatTrailerDuration(controller.position), '00:10');
    expect(formatTrailerDuration(controller.duration), '01:30');

    controller.seekTo(const Duration(seconds: 200));
    expect(controller.position, const Duration(seconds: 90));
    expect(requested, const Duration(seconds: 90));

    controller.seekTo(const Duration(seconds: -5));
    expect(controller.position, Duration.zero);
    expect(requested, Duration.zero);
    controller.dispose();
  });

  testWidgets('TrailerFullscreenPage renders seek slider and exit button',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: TrailerFullscreenPage(
          url: 'https://cdn.example.com/trailer.mp4',
          title: 'Demo Trailer',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('trailer_fullscreen_slider')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('trailer_exit_fullscreen_button')),
      findsOneWidget,
    );
  });

  testWidgets(
      'SeriesEpisodesSection season and series toggles sync all episodes without inverting',
      (tester) async {
    final activityProvider = UserActivityProvider(_InMemoryUserActivityService());
    await activityProvider.loadAll();

    final series = SeriesDetail(
      postId: 99,
      title: 'Sync Test',
      url: 'https://www.f2mx.top/series/sync-test/',
      seasons: 2,
      episodes: 3,
      downloadLinks: const [
        DownloadLink(
          type: 'subtitle',
          quality: '720p',
          url: 'https://example.com/s1e1.mkv',
          season: 'فصل 1',
          seasonIndex: 0,
          episode: '1',
        ),
        DownloadLink(
          type: 'subtitle',
          quality: '720p',
          url: 'https://example.com/s1e2.mkv',
          season: 'فصل 1',
          seasonIndex: 0,
          episode: '2',
        ),
        DownloadLink(
          type: 'subtitle',
          quality: '720p',
          url: 'https://example.com/s2e1.mkv',
          season: 'فصل 2',
          seasonIndex: 1,
          episode: '1',
        ),
      ],
    );

    // Pre-mark S01E01 as watched
    await activityProvider.markEpisodeWatched(
      mediaUrl: series.url,
      postId: series.postId,
      mediaTitle: series.title,
      episodeId: 'S01E01',
      seasonLabel: 'فصل 1',
      episodeLabel: 'فصل 1 • قسمت 1',
      totalEpisodes: 3,
    );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: activityProvider,
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: SeriesEpisodesSection(series: series),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Toggle season 1 -> S01E01 stays watched and S01E02 becomes watched (2/3)
    await tester.tap(find.byKey(const ValueKey('toggle_season_watched_button')));
    await tester.pumpAndSettle();
    expect(activityProvider.isEpisodeWatched(series.url, 'S01E01'), isTrue);
    expect(activityProvider.isEpisodeWatched(series.url, 'S01E02'), isTrue);
    expect(activityProvider.isEpisodeWatched(series.url, 'S02E01'), isFalse);

    // Toggle whole series -> all 3 episodes watched (100%)
    await tester.tap(find.byKey(const ValueKey('toggle_series_watched_button')));
    await tester.pumpAndSettle();
    expect(activityProvider.isEpisodeWatched(series.url, 'S01E01'), isTrue);
    expect(activityProvider.isEpisodeWatched(series.url, 'S01E02'), isTrue);
    expect(activityProvider.isEpisodeWatched(series.url, 'S02E01'), isTrue);
    expect(find.text('100%'), findsOneWidget);

    // Toggle whole series again -> all 3 episodes unwatched (0%)
    await tester.tap(find.byKey(const ValueKey('toggle_series_watched_button')));
    await tester.pumpAndSettle();
    expect(activityProvider.isEpisodeWatched(series.url, 'S01E01'), isFalse);
    expect(activityProvider.isEpisodeWatched(series.url, 'S01E02'), isFalse);
    expect(activityProvider.isEpisodeWatched(series.url, 'S02E01'), isFalse);
    expect(find.text('0%'), findsOneWidget);
  });

  testWidgets('DownloadBottomSheet marks movie watched on action tap',
      (tester) async {
    final activityProvider = UserActivityProvider(_InMemoryUserActivityService());
    final settingsProvider = AppSettingsProvider(AppSettingsService());

    final movie = MovieDetail(
      title: 'Watch On Action',
      url: 'https://www.f2mx.top/77/watch-on-action/',
      downloadLinks: const [
        DownloadLink(
          type: 'subtitle',
          quality: '1080p BluRay',
          url: 'https://example.com/movie.mp4',
        ),
      ],
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: activityProvider),
          ChangeNotifierProvider.value(value: settingsProvider),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: DownloadBottomSheet(detail: movie, isDownload: true),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(activityProvider.isMovieWatched(movie.url), isFalse);
    await tester.tap(find.byKey(const ValueKey('download_link_action_button')));
    await tester.pumpAndSettle();
    expect(activityProvider.isMovieWatched(movie.url), isTrue);
  });

  testWidgets(
      'MovieCard quick watch toggle marks movie watched/unwatched without firing card onTap',
      (tester) async {
    final activityProvider = UserActivityProvider(_InMemoryUserActivityService());
    await activityProvider.loadAll();

    var cardTapped = false;
    final movie = Media(
      postId: 101,
      title: 'Quick Toggle Movie',
      url: 'https://www.f2mx.top/101/quick-toggle-movie/',
      type: 'movie',
    );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: activityProvider,
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 160,
                height: 260,
                child: MovieCard(
                  movie: movie,
                  onTap: () => cardTapped = true,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final toggleFinder = find.byKey(ValueKey('watchlist_toggle_${movie.url}'));
    expect(toggleFinder, findsOneWidget);
    expect(activityProvider.isInWatchlistSync(movie.url), isFalse);

    await tester.tap(toggleFinder);
    await tester.pumpAndSettle();
    expect(activityProvider.isInWatchlistSync(movie.url), isTrue);
    expect(cardTapped, isFalse);

    await tester.tap(toggleFinder);
    await tester.pumpAndSettle();
    expect(activityProvider.isInWatchlistSync(movie.url), isFalse);
    expect(cardTapped, isFalse);
  });

  testWidgets(
      'MovieCard quick watch toggle marks all series episodes watched and unwatched',
      (tester) async {
    const seriesUrl = 'https://www.f2mx.top/series/quick-series/';
    final fakeRepo = _FakeMediaRepository(
      seriesDetail: SeriesDetail(
        postId: 202,
        title: 'Quick Series',
        url: seriesUrl,
        seasons: 1,
        episodes: 2,
        downloadLinks: const [
          DownloadLink(
            type: 'subtitle',
            quality: '720p',
            url: 'https://example.com/s1e1.mkv',
            season: 'فصل 1',
            seasonIndex: 0,
            episode: '1',
          ),
          DownloadLink(
            type: 'subtitle',
            quality: '720p',
            url: 'https://example.com/s1e2.mkv',
            season: 'فصل 1',
            seasonIndex: 0,
            episode: '2',
          ),
        ],
      ),
    );

    final activityProvider = UserActivityProvider(
      _InMemoryUserActivityService(),
      mediaRepository: fakeRepo,
    );
    await activityProvider.loadAll();

    var cardTapped = false;
    final series = Media(
      postId: 202,
      title: 'Quick Series',
      url: seriesUrl,
      type: 'series',
    );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: activityProvider,
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 160,
                height: 260,
                child: MovieCard(
                  movie: series,
                  onTap: () => cardTapped = true,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final toggleFinder =
        find.byKey(const ValueKey('watchlist_toggle_$seriesUrl'));
    expect(toggleFinder, findsOneWidget);
    expect(activityProvider.isInWatchlistSync(seriesUrl), isFalse);

    await tester.tap(toggleFinder);
    await tester.pumpAndSettle();
    expect(activityProvider.isInWatchlistSync(seriesUrl), isTrue);
    expect(cardTapped, isFalse);

    await tester.tap(toggleFinder);
    await tester.pumpAndSettle();
    expect(activityProvider.isInWatchlistSync(seriesUrl), isFalse);
    expect(cardTapped, isFalse);
  });

  testWidgets('MovieCard hides watchlist toggle when showWatchlistToggle is false', (tester) async {
    final activityProvider = UserActivityProvider(_InMemoryUserActivityService());
    await activityProvider.loadAll();

    final movie = Media(
      postId: 303,
      title: 'Default Card',
      url: 'https://www.f2mx.top/303/default-card/',
      type: 'movie',
    );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: activityProvider,
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 160,
                height: 260,
                child: MovieCard(
                  movie: movie,
                  showWatchlistToggle: false,
                  onTap: () {},
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(ValueKey('watchlist_toggle_${movie.url}')),
      findsNothing,
    );
  });

  testWidgets(
      'ProfileScreen deletes watched movie, watched series, watchlist, and favorites items after confirmation',
      (tester) async {
    const movieUrl = 'https://www.f2mx.top/4492/el-camino/';
    const seriesUrl = 'https://www.f2mx.top/series/breaking-bad/';
    const watchlistUrl = 'https://www.f2mx.top/100/dune/';
    const favoriteUrl = 'https://www.f2mx.top/200/interstellar/';

    final activityProvider = UserActivityProvider(_InMemoryUserActivityService());
    await activityProvider.markMovieWatched(
      mediaUrl: movieUrl,
      postId: 4492,
      mediaTitle: 'El Camino',
    );
    await activityProvider.markEpisodeWatched(
      mediaUrl: seriesUrl,
      postId: 637,
      mediaTitle: 'Breaking Bad',
      episodeId: 'S01E01',
      seasonLabel: 'فصل 1',
      episodeLabel: 'فصل 1 • قسمت 1',
      totalEpisodes: 4,
    );
    await activityProvider.addToWatchlist(
      WatchlistItem(
        mediaUrl: watchlistUrl,
        postId: 100,
        mediaTitle: 'Dune',
        mediaType: 'movie',
        addedAt: DateTime.now(),
      ),
    );
    await activityProvider.addToFavorites(
      WatchlistItem(
        mediaUrl: favoriteUrl,
        postId: 200,
        mediaTitle: 'Interstellar',
        mediaType: 'movie',
        addedAt: DateTime.now(),
        isFavorite: true,
      ),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: activityProvider,
        child: const MaterialApp(home: ProfileScreen()),
      ),
    );
    await tester.pumpAndSettle();

    // Delete watched series
    await tester.tap(find.byKey(const ValueKey('delete_watched_series_$seriesUrl')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حذف'));
    await tester.pumpAndSettle();
    expect(activityProvider.seriesProgressList, isEmpty);

    // Delete watched movie
    await tester.tap(find.byKey(const ValueKey('delete_watched_movie_$movieUrl')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حذف'));
    await tester.pumpAndSettle();
    expect(activityProvider.watchedMovies, isEmpty);

    // Delete watchlist item
    await tester.tap(find.text('لیست تماشا'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('delete_watchlist_$watchlistUrl')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حذف'));
    await tester.pumpAndSettle();
    expect(activityProvider.watchlist, isEmpty);

    // Delete favorite item
    await tester.tap(find.text('مورد علاقه‌ها'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('delete_favorites_$favoriteUrl')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حذف'));
    await tester.pumpAndSettle();
    expect(activityProvider.favorites, isEmpty);
  });

  testWidgets(
      'DownloadBottomSheet shows in-sheet banner and live progress on tap',
      (tester) async {
    final activityProvider =
        UserActivityProvider(_InMemoryUserActivityService());
    final settingsProvider = AppSettingsProvider(AppSettingsService());
    final downloadService = _FakeDownloadManagerService();
    final downloadProvider = DownloadProvider(downloadService);

    final movie = MovieDetail(
      title: 'Feedback Movie',
      url: 'https://www.f2mx.top/99/feedback-movie/',
      downloadLinks: const [
        DownloadLink(
          type: 'subtitle',
          quality: '1080p BluRay',
          url: 'https://example.com/feedback.mp4',
        ),
      ],
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: activityProvider),
          ChangeNotifierProvider.value(value: settingsProvider),
          ChangeNotifierProvider.value(value: downloadProvider),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: DownloadBottomSheet(detail: movie, isDownload: true),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('sheet_download_banner')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('download_link_action_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byKey(const ValueKey('sheet_download_banner')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('sheet_open_downloads_button')),
      findsOneWidget,
    );
    expect(find.text('مشاهده دانلودها'), findsOneWidget);
    expect(find.textContaining('در حال دانلود 42%'), findsOneWidget);

    // Advance past the 4s feedback timer so no timer stays pending.
    await tester.pump(const Duration(seconds: 5));
    downloadProvider.dispose();
  });

  testWidgets('DownloadLinkTile renders downloading progress and completed icon',
      (tester) async {
    const link = DownloadLink(
      type: 'subtitle',
      quality: '1080p',
      url: 'https://example.com/state.mp4',
    );
    final activeTask = DownloadTask(
      id: 't1',
      mediaUrl: 'https://www.f2mx.top/1/state/',
      title: 'State Movie',
      quality: '1080p',
      url: link.url,
      savePath: '/tmp/state.mp4',
      status: DownloadStatus.downloading,
      progress: 0.65,
      createdAt: DateTime(2026, 4, 1),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DownloadLinkTile(
            link: link,
            icon: Icons.download_rounded,
            downloadTask: activeTask,
            onTap: () {},
          ),
        ),
      ),
    );
    expect(find.textContaining('در حال دانلود 65%'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DownloadLinkTile(
            link: link,
            icon: Icons.download_rounded,
            downloadTask: activeTask.copyWith(
              status: DownloadStatus.completed,
              progress: 1.0,
            ),
            onTap: () {},
          ),
        ),
      ),
    );
    expect(find.textContaining('دانلود شده'), findsOneWidget);
    expect(find.byIcon(Icons.download_done_rounded), findsOneWidget);
  });

  testWidgets('ProfileScreen shows active downloads badge', (tester) async {
    final activityProvider =
        UserActivityProvider(_InMemoryUserActivityService());
    final downloadService = _FakeDownloadManagerService();
    final downloadProvider = DownloadProvider(downloadService);
    downloadService.seed(DownloadTask(
      id: 'badge-1',
      mediaUrl: 'https://www.f2mx.top/1/badge/',
      title: 'Badge Movie',
      quality: '1080p',
      url: 'https://example.com/badge.mp4',
      savePath: '/tmp/badge.mp4',
      status: DownloadStatus.downloading,
      progress: 0.3,
      createdAt: DateTime(2026, 4, 1),
    ));

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: activityProvider),
          ChangeNotifierProvider.value(value: downloadProvider),
        ],
        child: const MaterialApp(home: ProfileScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final badgeFinder = find.descendant(
      of: find.byKey(const ValueKey('profile_downloads_button')),
      matching: find.byType(Badge),
    );
    expect(badgeFinder, findsOneWidget);
    final badge = tester.widget<Badge>(badgeFinder);
    expect(badge.isLabelVisible, isTrue);
    downloadProvider.dispose();
  });

  testWidgets(
      'MainShell shows app icon on Windows wide screen and fallback icon on non-Windows',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      debugDefaultTargetPlatformOverride = null;
    });

    GoRouter buildRouter() => GoRouter(
          initialLocation: '/',
          routes: [
            StatefulShellRoute.indexedStack(
              builder: (context, state, shell) =>
                  MainShell(navigationShell: shell),
              branches: [
                StatefulShellBranch(
                  routes: [
                    GoRoute(
                      path: '/',
                      builder: (_, _) => const SizedBox.expand(),
                    ),
                  ],
                ),
                StatefulShellBranch(
                  routes: [
                    GoRoute(
                      path: '/profile',
                      builder: (_, _) => const SizedBox.expand(),
                    ),
                  ],
                ),
              ],
            ),
          ],
        );

    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    await tester.pumpWidget(MaterialApp.router(routerConfig: buildRouter()));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('windows_nav_rail_brand_icon')),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.movie_filter_rounded), findsNothing);

    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await tester.pumpWidget(MaterialApp.router(routerConfig: buildRouter()));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('windows_nav_rail_brand_icon')),
      findsNothing,
    );
    expect(find.byIcon(Icons.movie_filter_rounded), findsOneWidget);

    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets(
      'Profile, Settings, Search, and Detail screens render cleanly on desktop viewport',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final activityProvider =
        UserActivityProvider(_InMemoryUserActivityService());
    await activityProvider.markMovieWatched(
      mediaUrl: 'https://www.f2mx.top/4492/el-camino/',
      postId: 4492,
      mediaTitle: 'El Camino',
    );
    await activityProvider.markEpisodeWatched(
      mediaUrl: 'https://www.f2mx.top/series/breaking-bad/',
      postId: 637,
      mediaTitle: 'Breaking Bad',
      episodeId: 'S01E01',
      seasonLabel: 'فصل 1',
      episodeLabel: 'فصل 1 • قسمت 1',
      totalEpisodes: 4,
    );
    final settingsProvider = AppSettingsProvider(AppSettingsService());
    final fakeSeries = SeriesDetail(
      postId: 637,
      title: 'Breaking Bad',
      titleFa: 'بریکینگ بد',
      url: 'https://www.f2mx.top/series/breaking-bad/',
      year: '2008',
      rating: '9.5',
      genres: const ['درام', 'جنایی'],
      synopsis: 'یک معلم شیمی وارد دنیای جدیدی می‌شود.',
      seasons: 1,
      episodes: 2,
      downloadLinks: const [
        DownloadLink(
          type: 'subtitle',
          quality: '1080p',
          url: 'https://example.com/bb-s1e1.mkv',
          season: 'فصل 1',
          seasonIndex: 0,
          episode: '1',
        ),
        DownloadLink(
          type: 'subtitle',
          quality: '1080p',
          url: 'https://example.com/bb-s1e2.mkv',
          season: 'فصل 1',
          seasonIndex: 0,
          episode: '2',
        ),
      ],
    );
    final fakeRepo = _FakeMediaRepository(seriesDetail: fakeSeries);
    final searchProvider = SearchProvider(SearchPresenter(fakeRepo));
    final detailProvider = DetailProvider(DetailPresenter(fakeRepo));

    // ProfileScreen desktop
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: activityProvider),
          ChangeNotifierProvider.value(value: settingsProvider),
        ],
        child: const MaterialApp(home: ProfileScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('مشاهده آمار'), findsOneWidget);
    expect(find.byKey(const ValueKey('profile_downloads_button')), findsOneWidget);
    expect(find.byKey(const ValueKey('profile_settings_button')), findsOneWidget);

    // SettingsScreen desktop (2-column)
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: activityProvider),
          ChangeNotifierProvider.value(value: settingsProvider),
        ],
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('settings_auto_stream_trailer')), findsOneWidget);
    expect(find.byKey(const ValueKey('settings_export_qr')), findsOneWidget);
    expect(find.byKey(const ValueKey('settings_erase_all')), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('settings_version_label')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const ValueKey('settings_version_label')), findsOneWidget);

    // SearchScreen desktop (sidebar + results pane)
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: searchProvider),
          ChangeNotifierProvider.value(value: settingsProvider),
        ],
        child: const MaterialApp(home: SearchScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('فیلترها'), findsOneWidget);
    expect(find.byKey(const ValueKey('search_filter_all')), findsOneWidget);
    expect(find.byKey(const ValueKey('search_filter_genre')), findsOneWidget);
    expect(find.byKey(const ValueKey('search_filter_sort')), findsOneWidget);

    // MovieDetailScreen desktop (hero row + 2-column series content)
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: activityProvider),
          ChangeNotifierProvider.value(value: settingsProvider),
          ChangeNotifierProvider.value(value: detailProvider),
        ],
        child: const MaterialApp(
          home: MovieDetailScreen(
            movieUrl: 'https://www.f2mx.top/series/breaking-bad/',
            title: 'Breaking Bad',
            postId: 637,
            type: 'series',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Breaking Bad'), findsOneWidget);
    expect(find.textContaining('تماشا'), findsWidgets);
    expect(find.text('انتخاب قسمت'), findsOneWidget);
    expect(find.text('پیشرفت تماشای سریال'), findsOneWidget);

    searchProvider.dispose();
    detailProvider.dispose();
  });
}

class _FakeMediaRepository implements MediaRepository {
  final SeriesDetail seriesDetail;

  _FakeMediaRepository({required this.seriesDetail});

  @override
  Future<MediaDetail> getMediaDetail(
    String url, {
    int? postId,
    String? type,
    Media? seedMedia,
  }) async =>
      seriesDetail;

  @override
  Future<List<Media>> browseMedia({
    String? type,
    String? sort,
    bool? dubbed,
    String? genre,
    String? minYear,
    String? maxYear,
    int limit = 60,
  }) async =>
      const [];

  @override
  Future<void> clearCache() async {}

  @override
  Future<HomeData> getHome() => throw UnimplementedError();

  @override
  Future<HomeData> getHomeNew() => throw UnimplementedError();

  @override
  Future<PersonDetail> getPersonDetail(String url) =>
      throw UnimplementedError();

  @override
  Future<List<Media>> getRecommendedForUser(
    List<WatchedItem> watched,
    List<WatchlistItem> favorites, {
    int limit = 15,
  }) async =>
      const [];

  @override
  Future<List<Media>> getSimilarMedia(
    MediaDetail detail, {
    int limit = 10,
  }) async =>
      const [];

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
  }) async =>
      (media: const <Media>[], people: const <Cast>[]);

  @override
  Future<List<Media>> searchMedia(String query) async => const [];
}

class _FakeDownloadManagerService extends DownloadManagerService {
  final Map<String, DownloadTask> _tasks = {};

  @override
  List<DownloadTask> loadTasks() {
    final list = _tasks.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<DownloadTask> enqueue({
    required String mediaUrl,
    required String title,
    String? episodeLabel,
    required String quality,
    required String url,
    DownloadKind kind = DownloadKind.media,
    String? targetDirectory,
  }) async {
    final existing = loadTasks()
        .where(
          (t) =>
              t.url == url &&
              (t.status == DownloadStatus.queued ||
                  t.status == DownloadStatus.downloading),
        )
        .firstOrNull;
    if (existing != null) return existing;

    final task = DownloadTask(
      id: 'dl-${_tasks.length + 1}',
      mediaUrl: mediaUrl,
      title: title,
      episodeLabel: episodeLabel,
      quality: quality,
      url: url,
      savePath: '/tmp/file.mp4',
      status: DownloadStatus.downloading,
      progress: 0.42,
      createdAt: DateTime.now(),
    );
    _tasks[task.id] = task;
    onTaskUpdated?.call(task);
    return task;
  }

  void seed(DownloadTask task) {
    _tasks[task.id] = task;
    onTaskUpdated?.call(task);
  }
}
