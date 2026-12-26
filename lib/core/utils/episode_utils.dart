import '../../data/models/media/series_detail.dart';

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
