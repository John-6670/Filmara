import 'package:filmara/core/utils/activity_stats_utils.dart';
import 'package:filmara/data/models/media/movie_detail.dart';
import 'package:filmara/data/models/user/user_activity.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('computes estimated watch minutes using cached runtime and defaults', () {
    final movieUrl = 'https://www.f2mx.top/1/movie/';
    final seriesUrl = 'https://www.f2mx.top/series/show/';

    final watched = [
      WatchedItem(
        mediaUrl: movieUrl,
        mediaTitle: 'Movie 1',
        mediaType: 'movie',
        watchedAt: DateTime(2026, 3, 1),
      ),
      WatchedItem(
        mediaUrl: 'https://www.f2mx.top/2/movie2/',
        mediaTitle: 'Movie 2',
        mediaType: 'movie',
        watchedAt: DateTime(2026, 3, 2),
      ),
      WatchedItem(
        mediaUrl: seriesUrl,
        mediaTitle: 'Show',
        mediaType: 'series',
        episodeId: 'S01E01',
        watchedAt: DateTime(2026, 3, 3),
      ),
    ];

    final cached = {
      movieUrl: MovieDetail(
        title: 'Movie 1',
        url: movieUrl,
        time: 140,
        genres: ['Drama', 'Sci-Fi'],
      ),
    };

    expect(
      totalEstimatedWatchMinutes(watched, cached),
      140 + defaultMovieMinutes + defaultEpisodeMinutes,
    );
    expect(topGenres(watched, cached).map((e) => e.key), ['Drama', 'Sci-Fi']);
    expect(formatWatchDurationFa(150), '2 ساعت و 30 دقیقه');
    expect(formatWatchDurationFa(120), '2 ساعت');
  });

  test('computes monthlyActivity buckets and completion rate', () {
    final now = DateTime(2026, 6, 15);
    final watched = [
      WatchedItem(
        mediaUrl: 'https://www.f2mx.top/1/a/',
        mediaTitle: 'A',
        mediaType: 'movie',
        watchedAt: DateTime(2026, 6, 10),
      ),
      WatchedItem(
        mediaUrl: 'https://www.f2mx.top/2/b/',
        mediaTitle: 'B',
        mediaType: 'movie',
        watchedAt: DateTime(2026, 5, 1),
      ),
    ];

    final buckets = monthlyActivity(watched, now: now, months: 3);
    expect(buckets, hasLength(3));
    expect(buckets.last.count, 1);
    expect(buckets[1].count, 1);
    expect(buckets.first.count, 0);

    final rate = averageSeriesCompletionRate([
      SeriesProgress(
        mediaUrl: 's1',
        mediaTitle: 'S1',
        watchedEpisodeIds: {'S01E01'},
        totalEpisodes: 2,
        lastWatchedAt: now,
      ),
      SeriesProgress(
        mediaUrl: 's2',
        mediaTitle: 'S2',
        watchedEpisodeIds: {'S01E01', 'S01E02'},
        totalEpisodes: 2,
        lastWatchedAt: now,
      ),
    ]);
    expect(rate, closeTo(0.75, 0.001));
  });
}
