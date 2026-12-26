import '../../data/models/api/quick_search_hit.dart';
import '../constants/app_constants.dart';
import '../network/f2m_client.dart';

class F2mApiService {
  final F2mClient client;

  F2mApiService(this.client);

  Future<List<QuickSearchHit>> quickSearch({
    String? q,
    int limit = 20,
    String? type,
    String? sort,
    List<String>? genres,
    List<String>? countries,
    bool? dubbed,
    String? minYear,
    String? maxYear,
  }) async {
    final cleanedGenres = genres
        ?.map((g) => g.trim())
        .where((g) => g.isNotEmpty)
        .toList();
    final cleanedCountries = countries
        ?.map((c) => c.trim())
        .where((c) => c.isNotEmpty)
        .toList();
    final body = <String, dynamic>{
      'limit': limit,
      if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
      if (type != null && type.trim().isNotEmpty) 'type': type.trim(),
      if (sort != null && sort.trim().isNotEmpty) 'sort': sort.trim(),
      if (cleanedGenres != null && cleanedGenres.isNotEmpty)
        'genres': cleanedGenres,
      if (cleanedCountries != null && cleanedCountries.isNotEmpty)
        'country': cleanedCountries,
      if (dubbed == true) 'dubbled': 1,
      if (minYear != null && minYear.trim().isNotEmpty) 'min_year': minYear.trim(),
      if (maxYear != null && maxYear.trim().isNotEmpty) 'max_year': maxYear.trim(),
    };

    final data = await client.postJson(AppConstants.quickSearchPath, body);
    if (data is! List) return const [];

    return data
        .whereType<Map>()
        .map((e) => QuickSearchHit.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<Map<String, dynamic>> getPost(int id) async {
    final data = await client.getJson(
      '${AppConstants.wpJsonPath}/posts/$id',
      query: {'_embed': 'wp:featuredmedia'},
    );
    if (data is Map) return Map<String, dynamic>.from(data);
    return const {};
  }

  Future<Map<String, dynamic>> getSeries(int id) async {
    final data = await client.getJson(
      '${AppConstants.wpJsonPath}/series/$id',
      query: {'_embed': 'wp:featuredmedia'},
    );
    if (data is Map) return Map<String, dynamic>.from(data);
    return const {};
  }

  Future<int?> findSeriesIdBySlug(String slug) async {
    final data = await client.getJson(
      '${AppConstants.wpJsonPath}/series',
      query: {'slug': slug, '_fields': 'id,link'},
    );
    if (data is List && data.isNotEmpty && data.first is Map) {
      final id = (data.first as Map)['id'];
      if (id is int) return id;
      return int.tryParse('$id');
    }
    return null;
  }

  Future<String> getCreditsHtml(int postId) {
    return client.getText('/credits/$postId/');
  }

  Future<String> getPersonHtml(String urlOrPath) {
    return client.getText(urlOrPath);
  }

  Future<String> getHomeHtml() {
    return client.getText('/');
  }

  Future<String?> getBackdropFromMedia(int postId, {int? excludeMediaId}) async {
    final data = await client.getJson(
      '${AppConstants.wpJsonPath}/media',
      query: {'parent': postId, 'per_page': 10},
    );
    if (data is! List) return null;

    String? fallbackUrl;
    for (final item in data.whereType<Map>()) {
      final id = item['id'];
      if (excludeMediaId != null && id == excludeMediaId) continue;
      final src = item['source_url']?.toString();
      if (src == null || src.trim().isEmpty) continue;

      final details = item['media_details'];
      if (details is Map) {
        final w = details['width'];
        final h = details['height'];
        if (w is num && h is num && w > h) {
          return src;
        }
      }
      fallbackUrl ??= src;
    }
    return fallbackUrl;
  }
}
