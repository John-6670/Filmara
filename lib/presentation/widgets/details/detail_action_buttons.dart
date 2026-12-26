import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../data/models/media/media_detail.dart';
import '../../../../data/models/user/user_activity.dart';
import '../../../../providers/download_provider.dart';
import '../../../../providers/user_activity_provider.dart';
import '../app_snackbar.dart';

class DetailActionButtons extends StatelessWidget {
  final MediaDetail media;
  final bool isLoading;
  final VoidCallback onPlayPressed;
  final VoidCallback onDownloadPressed;

  const DetailActionButtons({
    super.key,
    required this.media,
    this.isLoading = false,
    required this.onPlayPressed,
    required this.onDownloadPressed,
  });

  WatchlistItem _toWatchlistItem({required bool isFavorite}) => WatchlistItem(
        mediaUrl: media.url,
        postId: media.postId,
        mediaTitle: media.title,
        mediaPoster: media.posterUrl,
        mediaType: media.type == 'series' ? 'series' : 'movie',
        addedAt: DateTime.now(),
        isFavorite: isFavorite,
      );

  @override
  Widget build(BuildContext context) {
    final activity = context.watch<UserActivityProvider>();
    final downloadProvider = Provider.of<DownloadProvider?>(context);

    final hasValidMedia =
        !isLoading && media.url.isNotEmpty && media.url != '/nothing';
    final isSeries = media.type == 'series';
    final isWatched =
        hasValidMedia && !isSeries && activity.isMovieWatched(media.url);
    final inWatchlist = hasValidMedia && activity.isInWatchlistSync(media.url);
    final isFavorite = hasValidMedia && activity.isFavoriteSync(media.url);
    final activeForMedia = hasValidMedia
        ? (downloadProvider?.activeTasksForMedia(media.url).length ?? 0)
        : 0;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Column(
        children: [
          // Side-by-side primary Play & Download row
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: isLoading ? null : onPlayPressed,
                    icon: const Icon(Icons.play_arrow_rounded, size: 22),
                    label: const Text('پخش'),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: isLoading ? null : onDownloadPressed,
                    icon: Icon(
                      activeForMedia > 0
                          ? Icons.downloading_rounded
                          : Icons.download_rounded,
                      size: 20,
                      color: activeForMedia > 0 ? AppColors.accent : null,
                    ),
                    label: Text(
                      activeForMedia > 0
                          ? 'در حال دانلود ($activeForMedia)'
                          : 'دانلود',
                    ),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.surfaceElevated,
                      foregroundColor: activeForMedia > 0
                          ? AppColors.accent
                          : AppColors.inkPrimary,
                      side: BorderSide(
                        color: activeForMedia > 0
                            ? AppColors.accent.withValues(alpha: 0.65)
                            : AppColors.border,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Secondary action pills: Watchlist, Favorite, (Movie Watched)
          Row(
            children: [
              Expanded(
                child: _SecondaryActionPill(
                  icon: inWatchlist
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  label: inWatchlist ? 'در لیست' : 'لیست تماشا',
                  active: inWatchlist,
                  activeColor: AppColors.accent,
                  enabled: hasValidMedia,
                  onTap: () async {
                    final added = await activity.toggleWatchlist(
                      _toWatchlistItem(isFavorite: false),
                    );
                    if (context.mounted) {
                      AppSnackBar.showInfo(
                        context,
                        added
                            ? 'به لیست تماشا اضافه شد'
                            : 'از لیست تماشا حذف شد',
                        duration: const Duration(seconds: 2),
                      );
                    }
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SecondaryActionPill(
                  icon: isFavorite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  label: isFavorite ? 'علاقه‌مندی' : 'پسندیدن',
                  active: isFavorite,
                  activeColor: AppColors.favorite,
                  enabled: hasValidMedia,
                  onTap: () async {
                    final added = await activity.toggleFavorite(
                      _toWatchlistItem(isFavorite: true),
                    );
                    if (context.mounted) {
                      AppSnackBar.showInfo(
                        context,
                        added
                            ? 'به علاقه‌مندی‌ها اضافه شد'
                            : 'از علاقه‌مندی‌ها حذف شد',
                        duration: const Duration(seconds: 2),
                      );
                    }
                  },
                ),
              ),
              if (!isSeries) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: _SecondaryActionPill(
                    icon: isWatched
                        ? Icons.check_circle_rounded
                        : Icons.check_circle_outline_rounded,
                    label: isWatched ? 'دیده شده' : 'دیده‌ام',
                    active: isWatched,
                    activeColor: AppColors.watched,
                    enabled: hasValidMedia,
                    onTap: () async {
                      final nowWatched = await activity.toggleMovieWatched(
                        mediaUrl: media.url,
                        postId: media.postId,
                        mediaTitle: media.title,
                        mediaPoster: media.posterUrl,
                      );
                      if (context.mounted) {
                        AppSnackBar.showInfo(
                          context,
                          nowWatched
                              ? 'به عنوان تماشا شده علامت‌گذاری شد'
                              : 'علامت تماشا شده برداشته شد',
                          duration: const Duration(seconds: 2),
                        );
                      }
                    },
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _SecondaryActionPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final Color activeColor;
  final bool enabled;
  final VoidCallback onTap;

  const _SecondaryActionPill({
    required this.icon,
    required this.label,
    required this.active,
    required this.activeColor,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        height: 42,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: active
              ? activeColor.withValues(alpha: 0.14)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: active
                ? activeColor.withValues(alpha: 0.6)
                : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: enabled
                  ? (active ? activeColor : AppColors.inkPrimary)
                  : AppColors.inkSecondary.withValues(alpha: 0.4),
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: enabled
                      ? (active ? activeColor : AppColors.inkPrimary)
                      : AppColors.inkSecondary.withValues(alpha: 0.4),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
