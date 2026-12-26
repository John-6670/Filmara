import 'dart:io';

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
}
