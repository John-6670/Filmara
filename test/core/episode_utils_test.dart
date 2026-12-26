import 'dart:io';

import 'package:filmara/core/services/download_box_parser.dart';
import 'package:filmara/core/utils/episode_utils.dart';
import 'package:filmara/data/models/media/download_link.dart';
import 'package:filmara/data/models/media/series_detail.dart';
import 'package:filmara/data/models/user/user_activity.dart';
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

  test('computeNextUnwatchedEpisode picks next episode with seasons and fallback', () {
    final series = SeriesDetail(
      postId: 1,
      title: 'Demo',
      url: 'https://www.f2mx.top/series/demo/',
      downloadLinks: const [
        DownloadLink(
          type: 'subtitle',
          quality: '720p',
          url: 'https://example.com/1.mkv',
          season: 'فصل 1',
          seasonIndex: 0,
          episode: '1',
        ),
        DownloadLink(
          type: 'subtitle',
          quality: '720p',
          url: 'https://example.com/2.mkv',
          season: 'فصل 1',
          seasonIndex: 0,
          episode: '2',
        ),
        DownloadLink(
          type: 'subtitle',
          quality: '720p',
          url: 'https://example.com/3.mkv',
          season: 'فصل 2',
          seasonIndex: 1,
          episode: '1',
        ),
      ],
    );
    final seasons = extractSeriesSeasons(series);

    final p1 = SeriesProgress(
      mediaUrl: series.url,
      mediaTitle: 'Demo',
      watchedEpisodeIds: {'S01E01'},
      totalEpisodes: 3,
      lastWatchedAt: DateTime(2026),
    );
    expect(computeNextUnwatchedEpisode(p1, seasons)?.episodeId, 'S01E02');

    final p2 = SeriesProgress(
      mediaUrl: series.url,
      mediaTitle: 'Demo',
      watchedEpisodeIds: {'S01E01', 'S01E02'},
      totalEpisodes: 3,
      lastWatchedAt: DateTime(2026),
    );
    final nextCross = computeNextUnwatchedEpisode(p2, seasons);
    expect(nextCross?.episodeId, 'S02E01');
    expect(nextCross?.seasonLabel, 'فصل 2');

    final fallback = computeNextUnwatchedEpisode(p1);
    expect(fallback?.episodeId, 'S01E02');
    expect(fallback?.seasonLabel, 'فصل 1');

    final done = SeriesProgress(
      mediaUrl: series.url,
      mediaTitle: 'Demo',
      watchedEpisodeIds: {'S01E01', 'S01E02', 'S02E01'},
      totalEpisodes: 3,
      lastWatchedAt: DateTime(2026),
    );
    expect(computeNextUnwatchedEpisode(done, seasons), isNull);
  });
}
