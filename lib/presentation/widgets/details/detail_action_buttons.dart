import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../data/models/media/media_detail.dart';
import '../../../../data/models/user/user_activity.dart';
import '../../../../providers/user_activity_provider.dart';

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
    final primaryColor = Theme.of(context).colorScheme.primary;
    final onSurfaceColor = Theme.of(context).colorScheme.onSurface;
    final outlineColor = Theme.of(context).colorScheme.outline;
    final activity = context.watch<UserActivityProvider>();

    final hasValidMedia = !isLoading && media.url.isNotEmpty && media.url != '/nothing';
    final isSeries = media.type == 'series';
    final isWatched = hasValidMedia && !isSeries && activity.isMovieWatched(media.url);
    final inWatchlist = hasValidMedia && activity.isInWatchlistSync(media.url);
    final isFavorite = hasValidMedia && activity.isFavoriteSync(media.url);

    return Column(
      children: [
        // Main action buttons (Download, Play)
        SizedBox(
          width: double.infinity,
          height: 45,
          child: ElevatedButton.icon(
            onPressed: isLoading ? null : onDownloadPressed,
            icon: const Icon(Icons.download, size: 20),
            label: const Text(
              'دانلود',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              foregroundColor: Theme.of(context).colorScheme.onPrimary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            ),
          ),
        ),

        const SizedBox(height: 12),

        SizedBox(
          width: double.infinity,
          height: 45,
          child: OutlinedButton.icon(
            onPressed: isLoading ? null : onPlayPressed,
            icon: const Icon(Icons.play_arrow, size: 20),
            label: const Text(
              'پخش',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: onSurfaceColor,
              side: BorderSide(color: outlineColor),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            ),
          ),
        ),

        const SizedBox(height: 12),

        // Watchlist & Favorites row
        Directionality(
          textDirection: TextDirection.rtl,
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 42,
                  child: OutlinedButton.icon(
                    onPressed: hasValidMedia
                        ? () async {
                            final added = await activity.toggleWatchlist(
                              _toWatchlistItem(isFavorite: false),
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    added
                                        ? 'به لیست تماشا اضافه شد'
                                        : 'از لیست تماشا حذف شد',
                                    textDirection: TextDirection.rtl,
                                  ),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          }
                        : null,
                    icon: Icon(
                      inWatchlist ? Icons.bookmark : Icons.bookmark_border,
                      size: 18,
                    ),
                    label: Text(
                      inWatchlist ? 'در لیست تماشا' : 'لیست تماشا',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor:
                          inWatchlist ? primaryColor : onSurfaceColor,
                      side: BorderSide(
                        color: inWatchlist ? primaryColor : outlineColor,
                      ),
                      backgroundColor: inWatchlist
                          ? primaryColor.withValues(alpha: 0.12)
                          : Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 42,
                  child: OutlinedButton.icon(
                    onPressed: hasValidMedia
                        ? () async {
                            final added = await activity.toggleFavorite(
                              _toWatchlistItem(isFavorite: true),
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    added
                                        ? 'به علاقه‌مندی‌ها اضافه شد'
                                        : 'از علاقه‌مندی‌ها حذف شد',
                                    textDirection: TextDirection.rtl,
                                  ),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          }
                        : null,
                    icon: Icon(
                      isFavorite ? Icons.favorite : Icons.favorite_border,
                      size: 18,
                    ),
                    label: Text(
                      isFavorite ? 'مورد علاقه' : 'علاقه‌مندی',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: isFavorite
                          ? Theme.of(context).colorScheme.secondary
                          : onSurfaceColor,
                      side: BorderSide(
                        color: isFavorite
                            ? Theme.of(context).colorScheme.secondary
                            : outlineColor,
                      ),
                      backgroundColor: isFavorite
                          ? Theme.of(context)
                              .colorScheme
                              .secondary
                              .withValues(alpha: 0.12)
                          : Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        // Movie watched toggle button (series use SeriesEpisodesSection)
        if (!isSeries) ...[
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 42,
            child: OutlinedButton.icon(
              onPressed: hasValidMedia
                  ? () async {
                      final nowWatched = await activity.toggleMovieWatched(
                        mediaUrl: media.url,
                        postId: media.postId,
                        mediaTitle: media.title,
                        mediaPoster: media.posterUrl,
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              nowWatched
                                  ? 'به عنوان تماشا شده علامت‌گذاری شد'
                                  : 'علامت تماشا شده برداشته شد',
                              textDirection: TextDirection.rtl,
                            ),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    }
                  : null,
              icon: Icon(
                isWatched ? Icons.check_circle : Icons.check_circle_outline,
                size: 20,
              ),
              label: Text(
                isWatched ? 'تماشا شده' : 'علامت‌گذاری به عنوان تماشا شده',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: isWatched ? Colors.green : onSurfaceColor,
                side: BorderSide(
                  color: isWatched ? Colors.green : outlineColor,
                  width: 1.5,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                backgroundColor: isWatched
                    ? Colors.green.withValues(alpha: 0.12)
                    : Colors.transparent,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
