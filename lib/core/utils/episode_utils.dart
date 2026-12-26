import '../../data/models/media/series_detail.dart';
import '../../data/models/user/user_activity.dart';

class EpisodeEntry {
  final String episodeId;
  final int seasonIndex;
  final String seasonLabel;
  final String episodeCode;
  final String displayLabel;
  final int? minutes;

  const EpisodeEntry({
    required this.episodeId,
    required this.seasonIndex,
    required this.seasonLabel,
    required this.episodeCode,
    required this.displayLabel,
    this.minutes,
  });
}

class SeasonEpisodes {
  final int seasonIndex;
  final String seasonLabel;
  final List<EpisodeEntry> episodes;

  const SeasonEpisodes({
    required this.seasonIndex,
    required this.seasonLabel,
    required this.episodes,
  });
}

/// Canonical episode storage key such as `S01E01` or `S02E10-12`.
String buildEpisodeId(int seasonIndex, String episode) {
  final s = (seasonIndex + 1).toString().padLeft(2, '0');
  final cleaned = episode.trim();
  final numericMatch = RegExp(r'^(\d+)$').firstMatch(cleaned);
  final e = numericMatch != null
      ? numericMatch.group(1)!.padLeft(2, '0')
      : cleaned;
  return 'S${s}E$e';
}

int _episodeSortKey(String episodeCode) {
  final match = RegExp(r'\d+').firstMatch(episodeCode);
  return match != null ? (int.tryParse(match.group(0)!) ?? 999999) : 999999;
}

/// Groups and deduplicates a series' download links into seasons and episodes.
List<SeasonEpisodes> extractSeriesSeasons(SeriesDetail series) {
  final seasonLabels = <int, String>{};
  final seasonMaps = <int, Map<String, EpisodeEntry>>{};

  for (final link in series.downloadLinks) {
    final rawEp = link.episode?.trim();
    if (rawEp == null || rawEp.isEmpty) continue;

    final sIdx = link.seasonIndex ?? 0;
    final sLabel = (link.season != null && link.season!.trim().isNotEmpty)
        ? link.season!.trim()
        : 'فصل ${sIdx + 1}';

    seasonLabels.putIfAbsent(sIdx, () => sLabel);
    final epMap = seasonMaps.putIfAbsent(sIdx, () => {});
    final epId = buildEpisodeId(sIdx, rawEp);

    if (!epMap.containsKey(epId)) {
      final isNumericOrRange = RegExp(r'^\d+(-\d+)?$').hasMatch(rawEp);
      final display = isNumericOrRange ? 'قسمت $rawEp' : rawEp;
      epMap[epId] = EpisodeEntry(
        episodeId: epId,
        seasonIndex: sIdx,
        seasonLabel: sLabel,
        episodeCode: rawEp,
        displayLabel: display,
        minutes: link.minutes,
      );
    }
  }

  final sortedSeasonIndices = seasonMaps.keys.toList()..sort();
  return sortedSeasonIndices.map((sIdx) {
    final entries = seasonMaps[sIdx]!.values.toList()
      ..sort((a, b) {
        final cmp = _episodeSortKey(a.episodeCode)
            .compareTo(_episodeSortKey(b.episodeCode));
        if (cmp != 0) return cmp;
        return a.episodeCode.compareTo(b.episodeCode);
      });
    return SeasonEpisodes(
      seasonIndex: sIdx,
      seasonLabel: seasonLabels[sIdx] ?? 'فصل ${sIdx + 1}',
      episodes: entries,
    );
  }).toList();
}

int resolveTotalEpisodes(SeriesDetail series, List<SeasonEpisodes> seasons) {
  final countFromSeasons =
      seasons.fold<int>(0, (sum, s) => sum + s.episodes.length);
  if (countFromSeasons > 0) return countFromSeasons;
  return series.episodes ?? 0;
}

/// Computes the next unwatched episode for [progress].
/// When [seasons] is provided, picks the first unwatched episode across the
/// ordered season list (preferring episodes after the latest watched).
/// Otherwise falls back to incrementing the highest watched `SxxEyy` code.
({String episodeId, String label, String? seasonLabel})?
    computeNextUnwatchedEpisode(
  SeriesProgress progress, [
  List<SeasonEpisodes>? seasons,
]) {
  if (progress.isCompleted) return null;

  if (seasons != null && seasons.isNotEmpty) {
    final flat = <EpisodeEntry>[
      for (final s in seasons) ...s.episodes,
    ];
    if (flat.isNotEmpty) {
      int lastWatchedIdx = -1;
      for (var i = 0; i < flat.length; i++) {
        if (progress.watchedEpisodeIds.contains(flat[i].episodeId)) {
          lastWatchedIdx = i;
        }
      }
      for (var i = lastWatchedIdx + 1; i < flat.length; i++) {
        final ep = flat[i];
        if (!progress.watchedEpisodeIds.contains(ep.episodeId)) {
          return (
            episodeId: ep.episodeId,
            label: ep.episodeId,
            seasonLabel: ep.seasonLabel,
          );
        }
      }
      for (final ep in flat) {
        if (!progress.watchedEpisodeIds.contains(ep.episodeId)) {
          return (
            episodeId: ep.episodeId,
            label: ep.episodeId,
            seasonLabel: ep.seasonLabel,
          );
        }
      }
      return null;
    }
  }

  // Fallback heuristic based on highest watched SxxEyy
  int? bestSeason;
  int? bestEpisode;
  final pattern = RegExp(r'^S(\d+)E(\d+)', caseSensitive: false);
  for (final id in progress.watchedEpisodeIds) {
    final match = pattern.firstMatch(id.trim());
    if (match == null) continue;
    final s = int.tryParse(match.group(1)!);
    final e = int.tryParse(match.group(2)!);
    if (s == null || e == null) continue;
    if (bestSeason == null ||
        s > bestSeason ||
        (s == bestSeason && e > bestEpisode!)) {
      bestSeason = s;
      bestEpisode = e;
    }
  }

  if (bestSeason == null || bestEpisode == null) {
    return (episodeId: 'S01E01', label: 'S01E01', seasonLabel: 'فصل 1');
  }

  final nextEp = bestEpisode + 1;
  final code =
      'S${bestSeason.toString().padLeft(2, '0')}E${nextEp.toString().padLeft(2, '0')}';
  return (
    episodeId: code,
    label: code,
    seasonLabel: 'فصل $bestSeason',
  );
}
