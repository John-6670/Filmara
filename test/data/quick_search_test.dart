import 'dart:convert';
import 'dart:io';

import 'package:filmara/core/constants/app_constants.dart';
import 'package:filmara/data/models/api/quick_search_hit.dart';
import 'package:flutter_test/flutter_test.dart';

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
}
