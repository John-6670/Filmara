import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/media/media.dart';
import '../../../data/models/user/user_activity.dart';
import '../../../providers/user_activity_provider.dart';
import '../app_snackbar.dart';

class MovieCard extends StatefulWidget {
  final Media movie;
  final VoidCallback onTap;
  final double? width;
  final bool showWatchlistToggle;

  const MovieCard({
    super.key,
    required this.movie,
    required this.onTap,
    this.width,
    this.showWatchlistToggle = true,
  });

  @override
  State<MovieCard> createState() => _MovieCardState();
}

class _MovieCardState extends State<MovieCard> {
  bool _isHovered = false;
  bool _isFocused = false;
  bool _isToggleFocused = false;

  Future<void> _handleWatchlistToggle(
    BuildContext context,
    UserActivityProvider activity,
  ) async {
    final movie = widget.movie;
    try {
      final added = await activity.toggleWatchlist(
        WatchlistItem(
          mediaUrl: movie.url,
          postId: movie.postId,
          mediaTitle: movie.title,
          mediaPoster: movie.posterUrl,
          mediaType: movie.type == 'series' ? 'series' : 'movie',
          addedAt: DateTime.now(),
          isFavorite: false,
        ),
      );
      if (!context.mounted) return;
      AppSnackBar.showInfo(
        context,
        added ? 'به لیست تماشا اضافه شد' : 'از لیست تماشا حذف شد',
        duration: const Duration(seconds: 2),
      );
    } catch (_) {
      if (context.mounted) {
        AppSnackBar.showError(context, 'خطا در به‌روزرسانی لیست تماشا');
      }
    }
  }

  void _ensureVisible() {
    if (!mounted) return;
    Scrollable.maybeOf(context);
    try {
      Scrollable.ensureVisible(
        context,
        alignment: 0.5,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
      );
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final movie = widget.movie;
    final screenWidth = MediaQuery.of(context).size.width;
    final cardWidth = widget.width ?? (screenWidth * 0.34).clamp(132.0, 168.0);
    final activity = context.watch<UserActivityProvider>();
    final isWatched = activity.isMediaWatched(movie);
    final inWatchlist = activity.isInWatchlistSync(movie.url);
    final highlighted = _isHovered || _isFocused;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: Focus(
        onFocusChange: (focused) {
          if (_isFocused != focused) {
            setState(() => _isFocused = focused);
          }
          if (focused) {
            _ensureVisible();
          }
        },
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(16),
            focusColor: AppColors.accent.withValues(alpha: 0.14),
            hoverColor: Colors.transparent,
            splashColor: AppColors.accent.withValues(alpha: 0.12),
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
                          color: highlighted
                              ? AppColors.accent
                                  .withValues(alpha: _isFocused ? 0.9 : 0.45)
                              : AppColors.border,
                          width: _isFocused ? 2.2 : (_isHovered ? 1.4 : 1),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: highlighted
                                ? AppColors.accent.withValues(
                                    alpha: _isFocused ? 0.28 : 0.16,
                                  )
                                : Colors.black.withValues(alpha: 0.35),
                            blurRadius: highlighted ? 18 : 12,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          (movie.posterUrl != null &&
                                  movie.posterUrl!.isNotEmpty)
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

                          // Top-left: watchlist toggle, watched check badge, and series chip
                          Positioned(
                            top: 2,
                            left: 2,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (widget.showWatchlistToggle)
                                  Tooltip(
                                    message: inWatchlist
                                        ? 'حذف از لیست تماشا'
                                        : 'افزودن به لیست تماشا',
                                    child: Focus(
                                      onFocusChange: (focused) {
                                        if (_isToggleFocused != focused) {
                                          setState(
                                            () => _isToggleFocused = focused,
                                          );
                                        }
                                      },
                                      child: GestureDetector(
                                        key: ValueKey(
                                          'watchlist_toggle_${movie.url}',
                                        ),
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () => _handleWatchlistToggle(
                                          context,
                                          activity,
                                        ),
                                        child: SizedBox(
                                          width: 40,
                                          height: 40,
                                          child: Center(
                                            child: AnimatedContainer(
                                              duration: const Duration(
                                                milliseconds: 160,
                                              ),
                                              width: 28,
                                              height: 28,
                                              decoration: BoxDecoration(
                                                color: inWatchlist
                                                    ? AppColors.accent
                                                    : AppColors.canvas
                                                        .withValues(
                                                        alpha: 0.78,
                                                      ),
                                                shape: BoxShape.circle,
                                                border: _isToggleFocused
                                                    ? Border.all(
                                                        color: Colors.white,
                                                        width: 2,
                                                      )
                                                    : (inWatchlist
                                                        ? null
                                                        : Border.all(
                                                            color: Colors.white
                                                                .withValues(
                                                              alpha: 0.35,
                                                            ),
                                                          )),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: Colors.black
                                                        .withValues(
                                                      alpha: 0.35,
                                                    ),
                                                    blurRadius: 6,
                                                  ),
                                                ],
                                              ),
                                              alignment: Alignment.center,
                                              child: Icon(
                                                inWatchlist
                                                    ? Icons
                                                        .bookmark_added_rounded
                                                    : Icons
                                                        .bookmark_add_outlined,
                                                size: 15,
                                                color: inWatchlist
                                                    ? AppColors.canvas
                                                    : Colors.white.withValues(
                                                        alpha: 0.9,
                                                      ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                if (isWatched || movie.type == 'series')
                                  Padding(
                                    padding: EdgeInsets.only(
                                      left: 6,
                                      top: widget.showWatchlistToggle ? 0 : 6,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (isWatched)
                                          Container(
                                            key: ValueKey(
                                              'watched_badge_${movie.url}',
                                            ),
                                            padding: const EdgeInsets.all(3.5),
                                            decoration: BoxDecoration(
                                              color: AppColors.watched,
                                              shape: BoxShape.circle,
                                              boxShadow: [
                                                BoxShadow(
                                                  color: Colors.black
                                                      .withValues(alpha: 0.35),
                                                  blurRadius: 6,
                                                ),
                                              ],
                                            ),
                                            child: const Icon(
                                              Icons.check_rounded,
                                              size: 12,
                                              color: AppColors.canvas,
                                            ),
                                          ),
                                        if (movie.type == 'series')
                                          Container(
                                            margin: EdgeInsets.only(
                                              left: isWatched ? 4 : 0,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 7,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.canvas
                                                  .withValues(alpha: 0.78),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              border: Border.all(
                                                color: Colors.white
                                                    .withValues(alpha: 0.14),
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
                                  color:
                                      AppColors.canvas.withValues(alpha: 0.82),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: AppColors.accent
                                        .withValues(alpha: 0.45),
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
                                          borderRadius:
                                              BorderRadius.circular(6),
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
                                          borderRadius:
                                              BorderRadius.circular(6),
                                          border: Border.all(
                                            color: Colors.white
                                                .withValues(alpha: 0.2),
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
                                if (movie.year != null &&
                                    movie.year!.isNotEmpty)
                                  Text(
                                    movie.year!,
                                    style: TextStyle(
                                      color: AppColors.inkPrimary
                                          .withValues(alpha: 0.9),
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
        ),
      ),
    );
  }
}
