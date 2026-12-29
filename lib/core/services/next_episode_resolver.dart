import '../../data/models/media/download_link.dart';
import '../../data/models/media/series_detail.dart';
import '../utils/episode_utils.dart';

class NextEpisodeTarget {
  final int seasonIndex;
  final String seasonLabel;
  final String episodeCode;
  final String episodeId;
  final List<DownloadLink> links;
  final int totalEpisodes;

  const NextEpisodeTarget({
    required this.seasonIndex,
    required this.seasonLabel,
    required this.episodeCode,
    required this.episodeId,
    required this.links,
    required this.totalEpisodes,
  });
}

class NextEpisodeResolution {
  final NextEpisodeTarget? target;
  final bool allWatched;
  final bool nothingWatched;
  final int totalEpisodes;

  const NextEpisodeResolution({
    this.target,
    this.allWatched = false,
    this.nothingWatched = false,
    this.totalEpisodes = 0,
  });

  String get buttonLabel {
    if (allWatched) return 'همه قسمت‌ها دیده شده';
    if (target == null) return 'پخش';
    if (nothingWatched) return 'شروع تماشا – ${target!.episodeId}';
    return 'ادامه تماشا – ${target!.episodeId}';
  }
}

class NextEpisodeResolver {
  const NextEpisodeResolver._();

  static NextEpisodeResolution resolve(
    SeriesDetail series,
    Set<String> watchedEpisodeIds,
  ) {
    final seasons = extractSeriesSeasons(series);
    final total = resolveTotalEpisodes(series, seasons);
    final flat = <EpisodeEntry>[
      for (final s in seasons) ...s.episodes,
    ];

    if (flat.isEmpty) {
      return NextEpisodeResolution(totalEpisodes: total);
    }

    final nothingWatched = flat.every(
      (ep) => !watchedEpisodeIds.contains(ep.episodeId),
    );

    EpisodeEntry? firstUnwatched;
    for (final ep in flat) {
      if (!watchedEpisodeIds.contains(ep.episodeId)) {
        firstUnwatched = ep;
        break;
      }
    }

    if (firstUnwatched == null) {
      return NextEpisodeResolution(
        allWatched: true,
        nothingWatched: false,
        totalEpisodes: total,
      );
    }

    final targetEpId = firstUnwatched.episodeId;
    final links = series.downloadLinks.where((link) {
      final rawEp = link.episode?.trim();
      if (rawEp == null || rawEp.isEmpty) return false;
      final sIdx = link.seasonIndex ?? 0;
      return buildEpisodeId(sIdx, rawEp) == targetEpId;
    }).toList(growable: false);

    return NextEpisodeResolution(
      target: NextEpisodeTarget(
        seasonIndex: firstUnwatched.seasonIndex,
        seasonLabel: firstUnwatched.seasonLabel,
        episodeCode: firstUnwatched.episodeCode,
        episodeId: firstUnwatched.episodeId,
        links: links,
        totalEpisodes: total,
      ),
      allWatched: false,
      nothingWatched: nothingWatched,
      totalEpisodes: total,
    );
  }
}
