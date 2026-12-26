import 'dart:io';

import 'package:filmara/core/services/activity_transfer_codec.dart';
import 'package:filmara/core/services/cache_service.dart';
import 'package:filmara/core/services/user_activity_service.dart';
import 'package:filmara/data/models/user/user_activity.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  late Directory tempDir;
  late UserActivityService service;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('filmara_activity_test_');
    Hive.init(tempDir.path);
    await Hive.openBox(CacheService.watchedBox);
    await Hive.openBox(CacheService.watchlistBox);
    await Hive.openBox(CacheService.favoritesBox);
    service = UserActivityService(cache: CacheService());
  });

  tearDown(() async {
    await Hive.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('marks and toggles movies cleanly without Hive map cast errors', () async {
    await service.markWatched(
      mediaUrl: 'https://www.f2mx.top/4492/el-camino/',
      postId: 4492,
      mediaTitle: 'El Camino',
      mediaPoster: 'https://intocdn.top/poster.jpg',
      mediaType: 'movie',
    );

    expect(await service.isWatched('https://www.f2mx.top/4492/el-camino/'), isTrue);
    final movies = await service.getWatchedMovies();
    expect(movies, hasLength(1));
    expect(movies.first.postId, 4492);

    await service.toggleWatched('https://www.f2mx.top/4492/el-camino/');
    expect(await service.isWatched('https://www.f2mx.top/4492/el-camino/'), isFalse);
    expect(await service.getWatchedMovies(), isEmpty);
  });

  test('computes offline SeriesProgress across episodes and batch updates', () async {
    const url = 'https://www.f2mx.top/series/breaking-bad/';
    await service.markWatched(
      mediaUrl: url,
      postId: 637,
      mediaTitle: 'Breaking Bad',
      mediaPoster: 'https://intocdn.top/bb.jpg',
      mediaType: 'series',
      episodeId: 'S01E01',
      seasonLabel: 'فصل 1',
      episodeLabel: 'فصل 1 • قسمت 1',
      totalEpisodes: 4,
    );

    var progressList = await service.getSeriesProgressList();
    expect(progressList, hasLength(1));
    expect(progressList.first.watchedCount, 1);
    expect(progressList.first.totalEpisodes, 4);
    expect(progressList.first.progress, closeTo(0.25, 0.001));
    expect(progressList.first.isCompleted, isFalse);

    final now = DateTime.now();
    await service.setEpisodesWatchedBatch(
      [
        for (var i = 1; i <= 4; i++)
          WatchedItem(
            mediaUrl: url,
            postId: 637,
            mediaTitle: 'Breaking Bad',
            mediaPoster: 'https://intocdn.top/bb.jpg',
            mediaType: 'series',
            watchedAt: now,
            episodeId: 'S01E0$i',
            seasonLabel: 'فصل 1',
            episodeLabel: 'فصل 1 • قسمت $i',
            totalEpisodes: 4,
          ),
      ],
      isWatched: true,
    );

    progressList = await service.getSeriesProgressList();
    expect(progressList.first.watchedCount, 4);
    expect(progressList.first.progress, 1.0);
    expect(progressList.first.isCompleted, isTrue);
  });

  test('watchlist and favorites persist and deserialize safely', () async {
    final item = WatchlistItem(
      mediaUrl: 'https://www.f2mx.top/4492/el-camino/',
      postId: 4492,
      mediaTitle: 'El Camino',
      mediaPoster: 'https://intocdn.top/poster.jpg',
      mediaType: 'movie',
      addedAt: DateTime.now(),
      isFavorite: false,
    );

    await service.addToWatchlist(item);
    expect(await service.isInWatchlist(item.mediaUrl), isTrue);
    expect((await service.getWatchlist()).first.postId, 4492);
    await service.removeFromWatchlist(item.mediaUrl);
    expect(await service.getWatchlist(), isEmpty);

    await service.addToFavorites(
      WatchlistItem(
        mediaUrl: item.mediaUrl,
        postId: item.postId,
        mediaTitle: item.mediaTitle,
        mediaPoster: item.mediaPoster,
        mediaType: item.mediaType,
        addedAt: item.addedAt,
        isFavorite: true,
      ),
    );
    expect(await service.isFavorite(item.mediaUrl), isTrue);
    expect((await service.getFavorites()).first.isFavorite, isTrue);
  });

  test('importBundleMerge adds missing items without overwriting existing ones',
      () async {
    final originalTime = DateTime(2024, 1, 10, 12, 0);
    final newerTime = DateTime(2026, 5, 20, 18, 30);

    await service.markWatched(
      mediaUrl: 'https://www.f2mx.top/4492/el-camino/',
      postId: 4492,
      mediaTitle: 'El Camino (Original)',
      mediaType: 'movie',
    );
    await service.addToWatchlist(
      WatchlistItem(
        mediaUrl: 'https://www.f2mx.top/100/dune/',
        postId: 100,
        mediaTitle: 'Dune (Original)',
        mediaType: 'movie',
        addedAt: originalTime,
      ),
    );
    await service.addToFavorites(
      WatchlistItem(
        mediaUrl: 'https://www.f2mx.top/200/interstellar/',
        postId: 200,
        mediaTitle: 'Interstellar (Original)',
        mediaType: 'movie',
        addedAt: originalTime,
        isFavorite: true,
      ),
    );

    final incoming = ActivityBundle(
      watched: [
        // Existing movie — must NOT overwrite
        WatchedItem(
          mediaUrl: 'https://www.f2mx.top/4492/el-camino/',
          postId: 4492,
          mediaTitle: 'El Camino (Incoming Overwrite)',
          mediaType: 'movie',
          watchedAt: newerTime,
        ),
        // New series episode — MUST add
        WatchedItem(
          mediaUrl: 'https://www.f2mx.top/series/breaking-bad/',
          postId: 637,
          mediaTitle: 'Breaking Bad',
          mediaType: 'series',
          watchedAt: newerTime,
          episodeId: 'S01E01',
          seasonLabel: 'فصل 1',
          episodeLabel: 'فصل 1 • قسمت 1',
          totalEpisodes: 62,
        ),
      ],
      watchlist: [
        // Existing — must NOT overwrite
        WatchlistItem(
          mediaUrl: 'https://www.f2mx.top/100/dune/',
          postId: 100,
          mediaTitle: 'Dune (Incoming Overwrite)',
          mediaType: 'movie',
          addedAt: newerTime,
        ),
        // New — MUST add
        WatchlistItem(
          mediaUrl: 'https://www.f2mx.top/300/oppenheimer/',
          postId: 300,
          mediaTitle: 'Oppenheimer',
          mediaType: 'movie',
          addedAt: newerTime,
        ),
      ],
      favorites: [
        // Existing — must NOT overwrite
        WatchlistItem(
          mediaUrl: 'https://www.f2mx.top/200/interstellar/',
          postId: 200,
          mediaTitle: 'Interstellar (Incoming Overwrite)',
          mediaType: 'movie',
          addedAt: newerTime,
          isFavorite: true,
        ),
      ],
    );

    final result = await service.importBundleMerge(incoming);
    expect(result.addedWatched, 1);
    expect(result.addedWatchlist, 1);
    expect(result.addedFavorites, 0);
    expect(result.skippedExisting, 3);

    final movies = await service.getWatchedMovies();
    expect(movies.first.mediaTitle, 'El Camino (Original)');

    final series = await service.getSeriesProgressList();
    expect(series, hasLength(1));
    expect(series.first.watchedCount, 1);

    final watchlist = await service.getWatchlist();
    expect(watchlist, hasLength(2));
    expect(
      watchlist.firstWhere((w) => w.postId == 100).mediaTitle,
      'Dune (Original)',
    );

    final favs = await service.getFavorites();
    expect(favs.first.mediaTitle, 'Interstellar (Original)');
  });

  test('clearAllActivity erases watched, watchlist, and favorites', () async {
    await service.markWatched(
      mediaUrl: 'https://www.f2mx.top/4492/el-camino/',
      mediaTitle: 'El Camino',
      mediaType: 'movie',
    );
    await service.addToWatchlist(
      WatchlistItem(
        mediaUrl: 'https://www.f2mx.top/100/dune/',
        mediaTitle: 'Dune',
        mediaType: 'movie',
        addedAt: DateTime.now(),
      ),
    );
    await service.addToFavorites(
      WatchlistItem(
        mediaUrl: 'https://www.f2mx.top/200/interstellar/',
        mediaTitle: 'Interstellar',
        mediaType: 'movie',
        addedAt: DateTime.now(),
        isFavorite: true,
      ),
    );

    await service.clearAllActivity();

    expect(await service.getAllWatchedItems(), isEmpty);
    expect(await service.getWatchlist(), isEmpty);
    expect(await service.getFavorites(), isEmpty);
  });

  test('removeWatchedMedia deletes movie or all episodes of a series only',
      () async {
    const movieUrl = 'https://www.f2mx.top/4492/el-camino/';
    const otherMovieUrl = 'https://www.f2mx.top/100/dune/';
    const seriesUrl = 'https://www.f2mx.top/series/breaking-bad/';

    await service.markWatched(
      mediaUrl: movieUrl,
      postId: 4492,
      mediaTitle: 'El Camino',
      mediaType: 'movie',
    );
    await service.markWatched(
      mediaUrl: otherMovieUrl,
      postId: 100,
      mediaTitle: 'Dune',
      mediaType: 'movie',
    );
    await service.markWatched(
      mediaUrl: seriesUrl,
      postId: 637,
      mediaTitle: 'Breaking Bad',
      mediaType: 'series',
      episodeId: 'S01E01',
      totalEpisodes: 2,
    );
    await service.markWatched(
      mediaUrl: seriesUrl,
      postId: 637,
      mediaTitle: 'Breaking Bad',
      mediaType: 'series',
      episodeId: 'S01E02',
      totalEpisodes: 2,
    );

    await service.removeWatchedMedia(seriesUrl);
    expect(await service.getSeriesProgressList(), isEmpty);
    expect(await service.getWatchedMovies(), hasLength(2));

    await service.removeWatchedMedia(movieUrl);
    final remainingMovies = await service.getWatchedMovies();
    expect(remainingMovies, hasLength(1));
    expect(remainingMovies.first.mediaUrl, otherMovieUrl);
  });
}
