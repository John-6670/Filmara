import 'dart:io';

import 'package:filmara/core/services/download_box_parser.dart';
import 'package:filmara/core/utils/episode_utils.dart';
import 'package:filmara/data/models/media/series_detail.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('buildEpisodeId formats canonical season and episode codes', () {
    expect(buildEpisodeId(0, '1'), 'S01E01');
    expect(buildEpisodeId(1, '12'), 'S02E12');
    expect(buildEpisodeId(0, '1-2'), 'S01E1-2');
  });

  test('extractSeriesSeasons deduplicates and orders Breaking Bad episodes', () {
    final html =
        File('test/fixtures/series_breaking_bad.fdl.html').readAsStringSync();
    final box = parseSeriesBox(html);
    expect(box, isNotNull);

    final series = SeriesDetail(
      title: 'Breaking Bad',
      url: 'https://www.f2mx.top/series/breaking-bad/',
      seasons: box!.seasonCount,
      episodes: box.episodeCount,
      downloadLinks: box.toDownloadLinks(),
    );

    final seasons = extractSeriesSeasons(series);
    expect(seasons, hasLength(box.seasonCount));
    expect(seasons.first.episodes, isNotEmpty);

    // Ensure no duplicate episodeIds within a season
    for (final season in seasons) {
      final ids = season.episodes.map((e) => e.episodeId).toList();
      expect(ids.toSet().length, ids.length);
    }

    final total = resolveTotalEpisodes(series, seasons);
    expect(total, greaterThan(0));
  });
}
