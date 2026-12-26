import 'package:filmara/data/models/home/home_data.dart';
import 'package:filmara/data/models/media/cast.dart';
import 'package:filmara/data/models/media/media.dart';
import 'package:filmara/data/models/media/media_detail.dart';
import 'package:filmara/data/models/media/person_detail.dart';
import 'package:filmara/data/models/user/user_activity.dart';
import 'package:filmara/data/repositories/media_repository.dart';
import 'package:filmara/presenters/search_presenter.dart';
import 'package:filmara/providers/search_provider.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeSearchRepo implements MediaRepository {
  final List<Map<String, dynamic>> calls = [];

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
    calls.add({
      'query': query,
      'type': type,
      'sort': sort,
      'genre': genre,
      'country': country,
      'dubbed': dubbed,
      'minYear': minYear,
      'maxYear': maxYear,
    });
    return (
      media: [
        Media(
          postId: 1,
          title: 'Result for $query',
          url: 'https://www.f2mx.top/1/result/',
          type: 'movie',
        ),
      ],
      people: const <Cast>[],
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
  Future<List<Media>> searchMedia(String query) async => const [];
}

void main() {
  test('onQueryChanged debounces rapid typing into a single call', () async {
    final repo = _FakeSearchRepo();
    final provider = SearchProvider(
      SearchPresenter(repo),
      debounceDuration: const Duration(milliseconds: 40),
    );

    provider.onQueryChanged('b');
    provider.onQueryChanged('br');
    provider.onQueryChanged('bre');
    await Future<void>.delayed(const Duration(milliseconds: 100));

    expect(repo.calls, hasLength(1));
    expect(repo.calls.first['query'], 'bre');
    expect(provider.results, hasLength(1));
    provider.dispose();
  });

  test('updateFilters propagates filters even with empty query', () async {
    final repo = _FakeSearchRepo();
    final provider = SearchProvider(SearchPresenter(repo));

    await provider.updateFilters(
      const SearchFilters(
        type: 'series',
        sort: 'rating:desc',
        genre: 'sci-fi',
        country: 'united-states',
        dubbedOnly: true,
        minYear: '2020',
        maxYear: '2026',
      ),
    );

    expect(repo.calls, hasLength(1));
    expect(repo.calls.first, {
      'query': '',
      'type': 'series',
      'sort': 'rating:desc',
      'genre': 'sci-fi',
      'country': 'united-states',
      'dubbed': true,
      'minYear': '2020',
      'maxYear': '2026',
    });

    await provider.clearFilters();
    expect(provider.results, isEmpty);
    expect(provider.filters.hasActiveFilters, isFalse);
    provider.dispose();
  });
}
