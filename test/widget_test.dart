import 'package:filmara/core/services/activity_transfer_codec.dart';
import 'package:filmara/core/services/cache_service.dart';
import 'package:filmara/core/services/user_activity_service.dart';
import 'package:filmara/data/models/media/download_link.dart';
import 'package:filmara/data/models/media/series_detail.dart';
import 'package:filmara/data/models/user/user_activity.dart';
import 'package:filmara/presentation/screens/profile/profile_screen.dart';
import 'package:filmara/presentation/screens/settings/settings_screen.dart';
import 'package:filmara/presentation/widgets/details/download_link_tile.dart';
import 'package:filmara/presentation/widgets/details/series_episodes_section.dart';
import 'package:filmara/presentation/widgets/navigation/main_shell.dart';
import 'package:filmara/providers/user_activity_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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
}
