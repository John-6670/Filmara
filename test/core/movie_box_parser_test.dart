import 'dart:io';

import 'package:filmara/core/services/download_box_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses El Camino movie box fixture', () {
    final html = File('test/fixtures/movie_4492.fdl.html').readAsStringSync();
    final result = parseMovieBox(html);

    expect(result.runtimeMinutes, 122);
    expect(result.links, isNotEmpty);

    final types = result.links.map((l) => l.type).toSet();
    expect(types, containsAll(['dubbed', 'subtitle', 'audio']));

    final bluray1080 = result.links.where(
      (l) => l.quality == '1080p BluRay x264',
    );
    expect(bluray1080, isNotEmpty);
    for (final link in bluray1080) {
      expect(link.url, contains('.mkv?v='));
      expect(link.kmLink, isNotNull);
    }

    // Check distinct download links match fixture a.fdl-main entries
    final distinctUrls = result.links.map((l) => l.url).toSet();
    expect(distinctUrls.length, result.links.length);
  });

  test('parseBackdropUrl extracts .mb-coverimg src and resolves CDN', () {
    const html =
        '<img src="https://www.f2mx.top/wp-content/uploads/2026/12/hhBoWDKmq9u8V2qi0Rtm3XGiydn.jpg" alt="Ray Gunn" class="mb-coverimg">';
    expect(
      parseBackdropUrl(html),
      'https://intocdn.top/wp-content/uploads/2026/12/hhBoWDKmq9u8V2qi0Rtm3XGiydn.jpg',
    );
  });
}
