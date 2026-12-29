import 'package:filmara/core/services/next_episode_resolver.dart';
import 'package:filmara/data/models/media/download_link.dart';
import 'package:filmara/data/models/media/series_detail.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  SeriesDetail buildSeries() {
    return SeriesDetail(
      postId: 1,
      title: 'Test Show',
      url: 'https://www.f2mx.top/test-show/',
      downloadLinks: const [
        DownloadLink(
          label: 'S1E1',
          quality: '1080p',
          url: 'https://dl.example.com/s1e1.mkv',
          type: 'subtitle',
          season: 'فصل 1',
          seasonIndex: 0,
          episode: '1',
        ),
        DownloadLink(
          label: 'S1E2',
          quality: '720p',
          url: 'https://dl.example.com/s1e2.mkv',
          type: 'subtitle',
          season: 'فصل 1',
          seasonIndex: 0,
          episode: '2',
        ),
        DownloadLink(
          label: 'S1E3',
          quality: '1080p',
          url: 'https://dl.example.com/s1e3.mkv',
          type: 'subtitle',
          season: 'فصل 1',
          seasonIndex: 0,
          episode: '3',
        ),
        DownloadLink(
          label: 'S2E1',
          quality: '1080p',
          url: 'https://dl.example.com/s2e1.mkv',
          type: 'subtitle',
          season: 'فصل 2',
          seasonIndex: 1,
          episode: '1',
        ),
      ],
    );
  }

  test('nothing watched starts at S01E01 with start label', () {
    final res = NextEpisodeResolver.resolve(buildSeries(), const {});
    expect(res.nothingWatched, isTrue);
    expect(res.allWatched, isFalse);
    expect(res.target?.episodeId, 'S01E01');
    expect(res.buttonLabel, contains('شروع تماشا'));
  });

  test('picks first unwatched episode even when later episode is watched', () {
    final res = NextEpisodeResolver.resolve(
      buildSeries(),
      const {'S01E01', 'S01E03'},
    );
    expect(res.nothingWatched, isFalse);
    expect(res.target?.episodeId, 'S01E02');
    expect(res.buttonLabel, contains('ادامه تماشا'));
  });

  test('advances across seasons cleanly', () {
    final res = NextEpisodeResolver.resolve(
      buildSeries(),
      const {'S01E01', 'S01E02', 'S01E03'},
    );
    expect(res.target?.episodeId, 'S02E01');
    expect(res.target?.seasonIndex, 1);
  });

  test('all watched reports complete', () {
    final res = NextEpisodeResolver.resolve(
      buildSeries(),
      const {'S01E01', 'S01E02', 'S01E03', 'S02E01'},
    );
    expect(res.allWatched, isTrue);
    expect(res.target, isNull);
    expect(res.buttonLabel, 'همه قسمت‌ها دیده شده');
  });
}
