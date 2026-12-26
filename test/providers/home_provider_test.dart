import 'package:filmara/core/services/cache_service.dart';
import 'package:filmara/core/services/user_activity_service.dart';
import 'package:filmara/data/models/home/home_data.dart';
import 'package:filmara/data/models/media/cast.dart';
import 'package:filmara/data/models/media/media.dart';
import 'package:filmara/data/models/media/media_detail.dart';
import 'package:filmara/data/models/media/person_detail.dart';
import 'package:filmara/data/models/user/user_activity.dart';
import 'package:filmara/data/repositories/media_repository.dart';
import 'package:filmara/presenters/home_presenter.dart';
import 'package:filmara/providers/home_provider.dart';
import 'package:filmara/providers/user_activity_provider.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeMediaRepository implements MediaRepository {
  int recommendCalls = 0;

  @override
  Future<HomeData> getHome() async =>
      HomeData(featured: const [], sections: const []);

  @override
  Future<HomeData> getHomeNew() async =>
      HomeData(featured: const [], sections: const []);

  @override
  Future<List<Media>> getRecommendedForUser(
    List<WatchedItem> watched,
    List<WatchlistItem> favorites, {
    int limit = 15,
  }) async {
    recommendCalls++;
    return [
      Media(
        title: 'Rec #$recommendCalls',
        url: 'https://www.f2mx.top/$recommendCalls/rec-$recommendCalls/',
        type: 'movie',
      ),
    ];
  }

  @override
  Future<List<Media>> browseMedia({
    String? type,
    String? sort,
    bool? dubbed,
    String? genre,
    String? minYear,
    String? maxYear,
    int limit = 24,
  }) async =>
      const [];

  @override
  Future<void> clearCache() async {}

  @override
  Future<MediaDetail> getMediaDetail(
    String url, {
    int? postId,
    String? type,
    Media? seedMedia,
  }) =>
      throw UnimplementedError();

  @override
  Future<PersonDetail> getPersonDetail(String url) =>
      throw UnimplementedError();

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

class _StubUserActivityService extends UserActivityService {
  final List<SeriesProgress> _progress;

  _StubUserActivityService(this._progress) : super(cache: CacheService());

  @override
  Future<List<WatchedItem>> getAllWatchedItems() async => const [];

  @override
  Future<List<SeriesProgress>> getSeriesProgressList() async => _progress;

  @override
  Future<List<WatchlistItem>> getWatchlist() async => const [];

  @override
  Future<List<WatchlistItem>> getFavorites() async => const [];
}

void main() {
  test('HomeProvider.refresh reloads recommendations', () async {
    final repo = _FakeMediaRepository();
    final provider = HomeProvider(HomePresenter(repo), CacheService());

    final watched = List.generate(
      3,
      (i) => WatchedItem(
        mediaUrl: 'https://www.f2mx.top/$i/m$i/',
        mediaTitle: 'Movie $i',
        mediaType: 'movie',
        watchedAt: DateTime(2026, 1, 1 + i),
      ),
    );

    await provider.loadHome();
    await provider.loadRecommendations(watched, const []);
    expect(repo.recommendCalls, 1);
    expect(provider.recommendations.single.title, 'Rec #1');

    // Refresh should force recommendations to reload even without new args.
    await provider.refresh();
    expect(repo.recommendCalls, 2);
    expect(provider.recommendations.single.title, 'Rec #2');

    // Refresh with explicit args also reloads.
    await provider.refresh(watched: watched, favorites: const []);
    expect(repo.recommendCalls, 3);
    expect(provider.recommendations.single.title, 'Rec #3');
    provider.dispose();
  });

  test('UserActivityProvider.continueWatchingList excludes completed series',
      () async {
    final now = DateTime(2026, 4, 1);
    final service = _StubUserActivityService([
      SeriesProgress(
        mediaUrl: 'https://www.f2mx.top/series/done/',
        mediaTitle: 'Done Show',
        watchedEpisodeIds: {'S01E01', 'S01E02'},
        totalEpisodes: 2,
        lastWatchedAt: now,
      ),
      SeriesProgress(
        mediaUrl: 'https://www.f2mx.top/series/active/',
        mediaTitle: 'Active Show',
        watchedEpisodeIds: {'S01E01'},
        totalEpisodes: 5,
        lastWatchedAt: now,
      ),
    ]);

    final provider = UserActivityProvider(service);
    await provider.loadAll();

    expect(provider.seriesProgressList.length, 2);
    expect(provider.continueWatchingList.length, 1);
    expect(provider.continueWatchingList.single.mediaTitle, 'Active Show');
    provider.dispose();
  });
}
