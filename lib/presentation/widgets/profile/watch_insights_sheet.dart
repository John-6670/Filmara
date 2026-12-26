import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/services/cache_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/activity_stats_utils.dart';
import '../../../data/models/user/user_activity.dart';

class WatchInsightsSheet extends StatelessWidget {
  final List<WatchedItem> watchedHistory;
  final List<SeriesProgress> seriesProgressList;
  final CacheService cacheService;

  const WatchInsightsSheet({
    super.key,
    required this.watchedHistory,
    required this.seriesProgressList,
    required this.cacheService,
  });

  @override
  Widget build(BuildContext context) {
    final cachedDetails = cacheService.getAllCachedDetails();
    final totalMinutes =
        totalEstimatedWatchMinutes(watchedHistory, cachedDetails);
    final genres = topGenres(watchedHistory, cachedDetails);
    final monthly = monthlyActivity(watchedHistory);
    final completionPct =
        (averageSeriesCompletionRate(seriesProgressList) * 100).round();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'آمار تماشا',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.inkPrimary,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: _InsightMetricCard(
                        icon: Icons.schedule_rounded,
                        color: AppColors.accent,
                        label: 'زمان تقریبی تماشا',
                        value: formatWatchDurationFa(totalMinutes),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _InsightMetricCard(
                        icon: Icons.trending_up_rounded,
                        color: AppColors.watched,
                        label: 'میانگین تکمیل سریال‌ها',
                        value: '$completionPct%',
                      ),
                    ),
                  ],
                ),
                if (genres.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  const Text(
                    'ژانرهای محبوب',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: genres
                        .map(
                          (g) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.accentSoft,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: AppColors.accent.withValues(alpha: 0.45),
                              ),
                            ),
                            child: Text(
                              '${g.key} (${g.value})',
                              style: const TextStyle(
                                color: AppColors.accent,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ],
                const SizedBox(height: 22),
                const Text(
                  'فعالیت ۶ ماه اخیر',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkPrimary,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  height: 150,
                  padding: const EdgeInsets.fromLTRB(12, 16, 12, 10),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      Expanded(
                        child: CustomPaint(
                          size: Size.infinite,
                          painter: _MonthlyBarChartPainter(monthly),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: monthly
                            .map(
                              (e) => Expanded(
                                child: Text(
                                  e.label,
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    color: AppColors.inkSecondary,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InsightMetricCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String value;

  const _InsightMetricCard({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.inkPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.inkSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthlyBarChartPainter extends CustomPainter {
  final List<({String label, int count})> data;

  _MonthlyBarChartPainter(this.data);

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;
    final maxCount = data.fold<int>(1, (acc, e) => math.max(acc, e.count));
    final slotWidth = size.width / data.length;
    final barWidth = math.min(26.0, slotWidth * 0.52);

    final bgPaint = Paint()..color = AppColors.border.withValues(alpha: 0.4);
    final barPaint = Paint()..color = AppColors.accent;

    for (var i = 0; i < data.length; i++) {
      final left = i * slotWidth + (slotWidth - barWidth) / 2;
      final bgRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, 0, barWidth, size.height),
        const Radius.circular(6),
      );
      canvas.drawRRect(bgRect, bgPaint);

      final count = data[i].count;
      if (count > 0) {
        final barHeight =
            math.max(6.0, (count / maxCount) * size.height);
        final top = size.height - barHeight;
        final fgRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(left, top, barWidth, barHeight),
          const Radius.circular(6),
        );
        canvas.drawRRect(fgRect, barPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MonthlyBarChartPainter oldDelegate) =>
      oldDelegate.data != data;
}
