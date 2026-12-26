import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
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

    final barColor = isCompleted ? AppColors.watched : AppColors.accent;

    final clampedSeasonPos =
        seasons.isEmpty ? 0 : _selectedSeasonIndex.clamp(0, seasons.length - 1);
    final activeSeason = seasons.isNotEmpty ? seasons[clampedSeasonPos] : null;

    final allEpisodeIds = seasons
        .expand((s) => s.episodes)
        .map((e) => e.episodeId)
        .toList();
    final allSeriesWatched = allEpisodeIds.isNotEmpty &&
        allEpisodeIds.every(watchedSet.contains);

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
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isCompleted
                    ? AppColors.watched.withValues(alpha: 0.5)
                    : AppColors.border,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: barColor.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isCompleted
                            ? Icons.check_circle_rounded
                            : Icons.play_arrow_rounded,
                        color: barColor,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'پیشرفت تماشای سریال',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.inkPrimary,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: barColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        totalEpisodes > 0 ? '$percent%' : '$watchedCount',
                        style: TextStyle(
                          color: barColor,
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: TweenAnimationBuilder<double>(
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOutCubic,
                    tween: Tween<double>(end: progress),
                    builder: (context, value, _) => LinearProgressIndicator(
                      value: value,
                      minHeight: 8,
                      backgroundColor: AppColors.surfaceElevated,
                      valueColor: AlwaysStoppedAnimation<Color>(barColor),
                    ),
                  ),
                ),
                const SizedBox(height: 9),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        totalEpisodes > 0
                            ? '$watchedCount از $totalEpisodes قسمت تماشا شده'
                            : (watchedCount > 0
                                ? '$watchedCount قسمت تماشا شده'
                                : 'هنوز قسمتی تماشا نکرده‌اید'),
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                    ),
                    if (seasons.isNotEmpty)
                      TextButton.icon(
                        key: const ValueKey('toggle_series_watched_button'),
                        onPressed: () {
                          activity.setSeriesWatched(
                            series: widget.series,
                            seasons: seasons,
                            totalEpisodes: totalEpisodes,
                            watched: !allSeriesWatched,
                          );
                        },
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          foregroundColor: allSeriesWatched
                              ? AppColors.inkSecondary
                              : AppColors.accent,
                        ),
                        icon: Icon(
                          allSeriesWatched
                              ? Icons.remove_done_rounded
                              : Icons.done_all_rounded,
                          size: 16,
                        ),
                        label: Text(
                          allSeriesWatched
                              ? 'حذف تیک کل سریال'
                              : 'علامت‌گذاری کل سریال',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),

          if (seasons.isNotEmpty) ...[
            const SizedBox(height: 20),
            const Text(
              'فصل‌ها و قسمت‌ها',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.inkPrimary,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 42,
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
                    label:
                        Text('${s.seasonLabel} ($sWatched/${s.episodes.length})'),
                    onSelected: (_) =>
                        setState(() => _selectedSeasonIndex = index),
                    selectedColor: AppColors.accentSoft,
                    backgroundColor: AppColors.surface,
                    labelStyle: TextStyle(
                      color:
                          selected ? AppColors.accent : AppColors.inkSecondary,
                      fontWeight:
                          selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                    side: BorderSide(
                      color: selected
                          ? AppColors.accent.withValues(alpha: 0.6)
                          : AppColors.border,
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
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.inkPrimary,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    key: const ValueKey('toggle_season_watched_button'),
                    onPressed: () {
                      activity.setSeasonWatched(
                        series: widget.series,
                        season: activeSeason,
                        totalEpisodes: totalEpisodes,
                        watched: !allSeasonWatched,
                      );
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: allSeasonWatched
                          ? AppColors.inkSecondary
                          : AppColors.accent,
                    ),
                    icon: Icon(
                      allSeasonWatched
                          ? Icons.remove_done_rounded
                          : Icons.done_all_rounded,
                      size: 18,
                    ),
                    label: Text(
                      allSeasonWatched ? 'حذف تیک این فصل' : 'علامت‌گذاری این فصل',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: activeSeason.episodes.length,
                  separatorBuilder: (_, _) => const Divider(
                    height: 1,
                    color: AppColors.border,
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
                            ? AppColors.watched
                            : AppColors.inkSecondary.withValues(alpha: 0.6),
                      ),
                      title: Text(
                        ep.displayLabel,
                        style: TextStyle(
                          fontWeight:
                              epWatched ? FontWeight.w700 : FontWeight.w500,
                          color: AppColors.inkPrimary,
                        ),
                      ),
                      subtitle: Text(
                        ep.minutes != null && ep.minutes! > 0
                            ? '${ep.episodeId} • ${ep.minutes} دقیقه'
                            : ep.episodeId,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                      trailing: epWatched
                          ? Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.watched.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Text(
                                'دیده‌شده',
                                style: TextStyle(
                                  color: AppColors.watched,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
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
