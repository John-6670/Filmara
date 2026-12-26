import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/media/media.dart';
import '../../../providers/user_activity_provider.dart';
import '../app_snackbar.dart';

class MovieCard extends StatefulWidget {
  final Media movie;
  final VoidCallback onTap;
  final double? width;
  final bool showQuickWatchToggle;

  const MovieCard({
    super.key,
    required this.movie,
    required this.onTap,
    this.width,
    this.showQuickWatchToggle = false,
  });

  @override
  State<MovieCard> createState() => _MovieCardState();
}

class _MovieCardState extends State<MovieCard> {
  bool _isHovered = false;

  Future<void> _handleQuickWatchToggle(
    BuildContext context,
    UserActivityProvider activity,
  ) async {
    try {
      final result = await activity.toggleMediaWatchedQuick(widget.movie);
      if (!context.mounted) return;
      if (result == true) {
        AppSnackBar.showInfo(
          context,
          widget.movie.type == 'series'
              ? 'همه قسمت‌های سریال به تماشا شده‌ها اضافه شد'
              : 'به تماشا شده‌ها اضافه شد',
        );
      } else if (result == false) {
        AppSnackBar.showInfo(context, 'از تماشا شده‌ها حذف شد');
      } else {
        AppSnackBar.showWarning(context, 'قسمتی برای این سریال یافت نشد');
      }
    } catch (_) {
      if (context.mounted) {
        AppSnackBar.showError(context, 'خطا در به‌روزرسانی وضعیت تماشا');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final movie = widget.movie;
    final screenWidth = MediaQuery.of(context).size.width;
    final cardWidth = widget.width ?? (screenWidth * 0.34).clamp(132.0, 168.0);
    final activity = context.watch<UserActivityProvider>();
    final isWatched = activity.isMediaWatched(movie);
    final isToggling = activity.isTogglingWatch(movie.url);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: SizedBox(
          width: cardWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Poster
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _isHovered
                          ? AppColors.accent.withValues(alpha: 0.45)
                          : AppColors.border,
                      width: _isHovered ? 1.4 : 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _isHovered
                            ? AppColors.accent.withValues(alpha: 0.16)
                            : Colors.black.withValues(alpha: 0.35),
                        blurRadius: _isHovered ? 18 : 12,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    (movie.posterUrl != null && movie.posterUrl!.isNotEmpty)
                        ? CachedNetworkImage(
                            imageUrl: movie.posterUrl!,
                            fit: BoxFit.cover,
                            placeholder: (_, _) =>
                                Container(color: AppColors.surface),
                            errorWidget: (_, _, _) => Container(
                              color: AppColors.surface,
                              child: const Icon(
                                Icons.movie_outlined,
                                size: 40,
                                color: AppColors.inkSecondary,
                              ),
                            ),
                          )
                        : Container(
                            color: AppColors.surface,
                            child: const Icon(
                              Icons.movie_outlined,
                              size: 40,
                              color: AppColors.inkSecondary,
                            ),
                          ),

                    // Subtle bottom gradient scrim for badge legibility
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.2),
                              Colors.transparent,
                              Colors.black.withValues(alpha: 0.72),
                            ],
                            stops: const [0.0, 0.45, 1.0],
                          ),
                        ),
                      ),
                    ),

                    // Top-left: watched badge/quick toggle and series indicator
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (widget.showQuickWatchToggle)
                            Tooltip(
                              message: isWatched
                                  ? 'حذف از تماشا شده‌ها'
                                  : (movie.type == 'series'
                                      ? 'علامت‌گذاری کل سریال'
                                      : 'علامت‌گذاری به عنوان تماشا شده'),
                              child: GestureDetector(
                                key: ValueKey('quick_watch_toggle_${movie.url}'),
                                behavior: HitTestBehavior.opaque,
                                onTap: isToggling
                                    ? null
                                    : () => _handleQuickWatchToggle(
                                          context,
                                          activity,
                                        ),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: isWatched
                                        ? AppColors.watched
                                        : AppColors.canvas
                                            .withValues(alpha: 0.78),
                                    shape: BoxShape.circle,
                                    border: isWatched
                                        ? null
                                        : Border.all(
                                            color: Colors.white
                                                .withValues(alpha: 0.35),
                                          ),
                                    boxShadow: [
                                      BoxShadow(
                                        color:
                                            Colors.black.withValues(alpha: 0.35),
                                        blurRadius: 6,
                                      ),
                                    ],
                                  ),
                                  alignment: Alignment.center,
                                  child: isToggling
                                      ? const SizedBox(
                                          width: 14,
                                          height: 14,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: AppColors.accent,
                                          ),
                                        )
                                      : Icon(
                                          Icons.check_rounded,
                                          size: isWatched ? 16 : 15,
                                          color: isWatched
                                              ? AppColors.canvas
                                              : Colors.white
                                                  .withValues(alpha: 0.78),
                                        ),
                                ),
                              ),
                            )
                          else if (isWatched)
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: AppColors.watched,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.35),
                                    blurRadius: 6,
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.check_rounded,
                                size: 13,
                                color: AppColors.canvas,
                              ),
                            ),
                          if (movie.type == 'series')
                            Container(
                              margin: EdgeInsets.only(
                                top: (widget.showQuickWatchToggle || isWatched)
                                    ? 5
                                    : 0,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.canvas.withValues(alpha: 0.78),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.14),
                                ),
                              ),
                              child: const Text(
                                'سریال',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.inkPrimary,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),

                    // Top-right: IMDb warm gold rating pill
                    if (movie.rating != null && movie.rating!.isNotEmpty)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.canvas.withValues(alpha: 0.82),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppColors.accent.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                color: AppColors.accent,
                                size: 13,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                movie.rating!,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11.5,
                                  color: AppColors.inkPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                    // Bottom metadata row (year + dub/sub icons)
                    Positioned(
                      left: 8,
                      right: 8,
                      bottom: 8,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (movie.doubled == true)
                                Container(
                                  padding: const EdgeInsets.all(3),
                                  decoration: BoxDecoration(
                                    color: AppColors.accent
                                        .withValues(alpha: 0.92),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Icon(
                                    Icons.mic_rounded,
                                    size: 12,
                                    color: AppColors.canvas,
                                  ),
                                ),
                              if (movie.subtitle == true)
                                Container(
                                  margin: EdgeInsets.only(
                                    left: movie.doubled == true ? 4 : 0,
                                  ),
                                  padding: const EdgeInsets.all(3),
                                  decoration: BoxDecoration(
                                    color: AppColors.canvas
                                        .withValues(alpha: 0.8),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color:
                                          Colors.white.withValues(alpha: 0.2),
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.subtitles_rounded,
                                    size: 12,
                                    color: AppColors.inkPrimary,
                                  ),
                                ),
                            ],
                          ),
                          if (movie.year != null && movie.year!.isNotEmpty)
                            Text(
                              movie.year!,
                              style: TextStyle(
                                color:
                                    AppColors.inkPrimary.withValues(alpha: 0.9),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Title below poster
            Padding(
              padding: const EdgeInsets.only(top: 8, left: 2, right: 2),
              child: Text(
                movie.title,
                textAlign: TextAlign.right,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  height: 1.25,
                  color: AppColors.inkPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
    );
  }
}
