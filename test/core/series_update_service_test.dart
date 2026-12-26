import 'package:filmara/core/services/series_update_service.dart';
import 'package:filmara/data/models/home/home_data.dart';
import 'package:filmara/data/models/media/cast.dart';
import 'package:filmara/data/models/media/media.dart';
import 'package:filmara/data/models/media/media_detail.dart';
import 'package:filmara/data/models/media/person_detail.dart';
import 'package:filmara/data/models/media/series_detail.dart';
import 'package:filmara/data/models/user/user_activity.dart';
import 'package:filmara/data/repositories/media_repository.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeSeriesRepo implements MediaRepository {
  int detailCalls = 0;
  int remoteEpisodes = 12;

  @override
  Future<MediaDetail> getMediaDetail(
    String url, {
    int? postId,
    String? type,
    Media? seedMedia,
  }) async {
    detailCalls++;
    return SeriesDetail(
      postId: postId,
      title: 'Test Series',
      url: url,
      seasons: 1,
      episodes: remoteEpisodes,
    );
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
  }) async =>
      const [];

  @override
  Future<void> clearCache() async {}

  @override
  Future<HomeData> getHome() async =>
      HomeData(featured: const [], sections: const []);

  @override
  Future<HomeData> getHomeNew() async =>
      HomeData(featured: const [], sections: const []);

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

void main() {
  test('detects new episodes, throttles within 6h, and clears badge', () async {
    final repo = _FakeSeriesRepo();
    final service = SeriesUpdateService(repository: repo);
    final progress = SeriesProgress(
      mediaUrl: 'https://www.f2mx.top/series/demo/',
      postId: 10,
      mediaTitle: 'Demo',
      watchedEpisodeIds: {'S01E01'},
      totalEpisodes: 10,
      lastWatchedAt: DateTime(2026, 1, 1),
    );

    final t0 = DateTime(2026, 1, 1, 10);
    final first = await service.checkForUpdates([progress], now: t0);
    expect(first[progress.mediaUrl], 2);
    expect(repo.detailCalls, 1);

    // Within 6h throttle -> no extra network call
    final second = await service.checkForUpdates(
      [progress],
      now: t0.add(const Duration(hours: 2)),
    );
    expect(second[progress.mediaUrl], 2);
    expect(repo.detailCalls, 1);

    // Force bypasses throttle
    repo.remoteEpisodes = 15;
    final third = await service.checkForUpdates(
      [progress],
      force: true,
      now: t0.add(const Duration(hours: 2)),
    );
    expect(third[progress.mediaUrl], 5);
    expect(repo.detailCalls, 2);

    await service.clearBadge(progress.mediaUrl);
    expect(service.getCachedNewEpisodes(), isEmpty);
  });
}
