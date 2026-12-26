import 'dart:convert';
import 'dart:io';

import 'package:filmara/core/constants/app_constants.dart';
import 'package:filmara/core/network/f2m_client.dart';
import 'package:filmara/core/services/cache_service.dart';
import 'package:filmara/core/services/f2m_api_service.dart';
import 'package:filmara/data/models/api/quick_search_hit.dart';
import 'package:filmara/data/repositories/media_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';

class _CapturingF2mClient extends F2mClient {
  Map<String, dynamic>? lastBody;
  String? lastPath;

  @override
  Future<dynamic> postJson(String path, Map<String, dynamic> body) async {
    lastPath = path;
    lastBody = Map<String, dynamic>.from(body);
    return const [];
  }
}

void main() {
  test('parses quick_search_breaking_bad.json fixture accurately', () {
    final raw = File('test/fixtures/quick_search_breaking_bad.json').readAsStringSync();
    final list = jsonDecode(raw) as List<dynamic>;

    final hits = list
        .map((e) => QuickSearchHit.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();

    expect(hits, isNotEmpty);

    final posts = hits.where((h) => h.isPost).toList();
    expect(posts, isNotEmpty);

    final bb = posts.firstWhere((h) => h.postId == 637);
    final media = bb.toMedia();
    expect(media.postId, 637);
    expect(media.title, 'Breaking Bad');
    expect(media.type, 'series');
    expect(media.url, '${AppConstants.baseurl}/series/breaking-bad/');
    expect(media.posterUrl, isNotNull);
    expect(media.posterUrl, startsWith(AppConstants.cdnUrl));
    expect(media.doubled, isTrue);
    expect(media.subtitle, isTrue);
    expect(media.year, '2008');
    expect(media.rating, isNotNull);

    // Ensure HTML entities are decoded (e.g. Twilight &#8211;)
    final twilight = posts.where((h) => h.title.contains('Twilight')).toList();
    if (twilight.isNotEmpty) {
      expect(twilight.first.toMedia().title, isNot(contains('&#8211;')));
    }

    // Movie hit maps type == 'post' -> 'movie'
    final elCamino = posts.firstWhere((h) => h.postId == 4492);
    expect(elCamino.toMedia().type, 'movie');
  });

  test('browseMedia sends numeric genre ID without title search query q',
      () async {
    final client = _CapturingF2mClient();
    final repo = MediaRepositoryImpl(
      api: F2mApiService(client),
      cache: CacheService(),
    );

    await repo.browseMedia(genre: 'Sci Fi', sort: 'rating:desc', limit: 20);

    expect(client.lastPath, AppConstants.quickSearchPath);
    expect(client.lastBody, isNotNull);
    expect(client.lastBody!['genres'], ['49162']);
    expect(client.lastBody!.containsKey('q'), isFalse);
    expect(client.lastBody!['sort'], 'rating:desc');
  });

  test('searchAll sends numeric genre and country IDs without q when empty',
      () async {
    final client = _CapturingF2mClient();
    final repo = MediaRepositoryImpl(
      api: F2mApiService(client),
      cache: CacheService(),
    );

    await repo.searchAll('', genre: 'Science Fiction', country: 'United States');

    expect(client.lastPath, AppConstants.quickSearchPath);
    expect(client.lastBody, isNotNull);
    expect(client.lastBody!['genres'], ['220319']);
    expect(client.lastBody!['country'], ['74924']);
    expect(client.lastBody!.containsKey('q'), isFalse);
  });
}
