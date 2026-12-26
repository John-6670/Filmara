import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/episode_utils.dart';
import '../../../data/models/media/series_detail.dart';
import '../../../providers/user_activity_provider.dart';

class SeriesEpisodesSection extends StatefulWidget {
  final SeriesDetail series;

  const SeriesEpisodesSection({
    super.key,
    required this.series,
  });

  @override
  State<SeriesEpisodesSection> createState() => _SeriesEpisodesSectionState();
}

class _SeriesEpisodesSectionState extends State<SeriesEpisodesSection> {
  int _selectedSeasonIndex = 0;

  @override
  void didUpdateWidget(covariant SeriesEpisodesSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.series.url != widget.series.url) {
      _selectedSeasonIndex = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final seasons = extractSeriesSeasons(widget.series);
    final totalEpisodes = resolveTotalEpisodes(widget.series, seasons);
    final activity = context.watch<UserActivityProvider>();
    final watchedSet = activity.watchedEpisodesFor(widget.series.url);
    final watchedCount = watchedSet.length;

    final progress = totalEpisodes > 0
        ? (watchedCount / totalEpisodes).clamp(0.0, 1.0)
        : (watchedCount > 0 ? 1.0 : 0.0);
    final isCompleted = totalEpisodes > 0 && watchedCount >= totalEpisodes;
    final percent = (progress * 100).round();

    final colorScheme = Theme.of(context).colorScheme;
    final barColor = isCompleted ? Colors.green : colorScheme.primary;

    final clampedSeasonPos =
        seasons.isEmpty ? 0 : _selectedSeasonIndex.clamp(0, seasons.length - 1);
    final activeSeason = seasons.isNotEmpty ? seasons[clampedSeasonPos] : null;

    final seasonWatchedCount = activeSeason == null
        ? 0
        : activeSeason.episodes
            .where((ep) => watchedSet.contains(ep.episodeId))
            .length;
    final allSeasonWatched = activeSeason != null &&
        activeSeason.episodes.isNotEmpty &&
        seasonWatchedCount == activeSeason.episodes.length;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Series progress card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF161616),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isCompleted
                    ? Colors.green.withValues(alpha: 0.5)
                    : colorScheme.outline,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      isCompleted
                          ? Icons.check_circle_rounded
                          : Icons.play_circle_outline_rounded,
                      color: barColor,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'پیشرفت تماشای سریال',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: barColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        totalEpisodes > 0 ? '$percent%' : '$watchedCount',
                        style: TextStyle(
                          color: barColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 8,
                    backgroundColor: Colors.grey.shade800,
                    valueColor: AlwaysStoppedAnimation<Color>(barColor),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  totalEpisodes > 0
                      ? '$watchedCount از $totalEpisodes قسمت تماشا شده'
                      : (watchedCount > 0
                          ? '$watchedCount قسمت تماشا شده'
                          : 'هنوز قسمتی تماشا نکرده‌اید'),
                  style: TextStyle(
                    fontSize: 13,
                    color: colorScheme.onSurface.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),

          if (seasons.isNotEmpty) ...[
            const SizedBox(height: 18),
            const Text(
              'فصل‌ها و قسمت‌ها',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: seasons.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final s = seasons[index];
                  final sWatched = s.episodes
                      .where((ep) => watchedSet.contains(ep.episodeId))
                      .length;
                  final selected = index == clampedSeasonPos;
                  return ChoiceChip(
                    selected: selected,
                    label: Text('${s.seasonLabel} ($sWatched/${s.episodes.length})'),
                    onSelected: (_) =>
                        setState(() => _selectedSeasonIndex = index),
                    selectedColor: colorScheme.primary.withValues(alpha: 0.18),
                    labelStyle: TextStyle(
                      color: selected ? colorScheme.primary : Colors.white70,
                      fontWeight:
                          selected ? FontWeight.bold : FontWeight.normal,
                    ),
                    side: BorderSide(
                      color: selected
                          ? colorScheme.primary
                          : colorScheme.outline,
                    ),
                    shape: const StadiumBorder(),
                  );
                },
              ),
            ),
            if (activeSeason != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      activeSeason.seasonLabel,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      activity.setSeasonWatched(
                        series: widget.series,
                        season: activeSeason,
                        totalEpisodes: totalEpisodes,
                        watched: !allSeasonWatched,
                      );
                    },
                    icon: Icon(
                      allSeasonWatched
                          ? Icons.remove_done_rounded
                          : Icons.done_all_rounded,
                      size: 18,
                    ),
                    label: Text(
                      allSeasonWatched
                          ? 'حذف تیک همه'
                          : 'علامت‌گذاری همه',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF141414),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: colorScheme.outline),
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: activeSeason.episodes.length,
                  separatorBuilder: (_, _) => Divider(
                    height: 1,
                    color: colorScheme.outline.withValues(alpha: 0.5),
                  ),
                  itemBuilder: (context, index) {
                    final ep = activeSeason.episodes[index];
                    final epWatched = watchedSet.contains(ep.episodeId);
                    return ListTile(
                      dense: true,
                      onTap: () {
                        activity.toggleEpisodeWatched(
                          mediaUrl: widget.series.url,
                          postId: widget.series.postId,
                          mediaTitle: widget.series.title,
                          mediaPoster: widget.series.posterUrl,
                          episodeId: ep.episodeId,
                          seasonLabel: activeSeason.seasonLabel,
                          episodeLabel:
                              '${activeSeason.seasonLabel} • ${ep.displayLabel}',
                          totalEpisodes: totalEpisodes,
                        );
                      },
                      leading: Icon(
                        epWatched
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        color: epWatched
                            ? Colors.green
                            : colorScheme.onSurface.withValues(alpha: 0.45),
                      ),
                      title: Text(
                        ep.displayLabel,
                        style: TextStyle(
                          fontWeight:
                              epWatched ? FontWeight.w600 : FontWeight.normal,
                          color: epWatched
                              ? colorScheme.onSurface
                              : colorScheme.onSurface.withValues(alpha: 0.85),
                        ),
                      ),
                      subtitle: Text(
                        ep.minutes != null && ep.minutes! > 0
                            ? '${ep.episodeId} • ${ep.minutes} دقیقه'
                            : ep.episodeId,
                        style: TextStyle(
                          fontSize: 12,
                          color: colorScheme.onSurface.withValues(alpha: 0.55),
                        ),
                      ),
                      trailing: epWatched
                          ? const Text(
                              'دیده‌شده',
                              style: TextStyle(
                                color: Colors.green,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            )
                          : null,
                    );
                  },
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
