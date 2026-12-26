import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/episode_utils.dart';
import '../../../data/models/media/media.dart';
import '../../../data/models/user/user_activity.dart';
import '../../../providers/home_provider.dart';
import '../../../providers/user_activity_provider.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/home/movie_card.dart';
import '../../widgets/skeletons.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final PageController _heroController = PageController();
  int _heroIndex = 0;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<HomeProvider>().loadHome();
    });
  }

  @override
  void dispose() {
    _heroController.dispose();
    super.dispose();
  }

  void _openMedia(BuildContext context, Media media) {
    context.push(
      '/detail?url=${Uri.encodeComponent(media.url)}'
      '&title=${Uri.encodeComponent(media.title)}'
      '&id=${media.postId ?? ''}'
      '&type=${Uri.encodeComponent(media.type)}',
      extra: media,
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final railHeight = (screenHeight * 0.30).clamp(248.0, 290.0);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: Consumer<HomeProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return _buildLoadingSkeleton(railHeight);
          }

          if (provider.error != null) {
            if (provider.isFromCache) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                AppSnackBar.showWarning(context, provider.error!);
              });
            } else {
              return _buildErrorState(context, provider);
            }
          }

          if (provider.homeData == null) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.accent),
            );
          }

          final home = provider.homeData!;
          final activity = context.watch<UserActivityProvider>();
          final continueWatching = activity.continueWatchingList;
          final newEpisodesMap = activity.newEpisodesBySeriesUrl;
          final recommendations = provider.recommendations;

          if (activity.watchedHistory.length + activity.favorites.length >= 3 &&
              recommendations.isEmpty) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                provider.loadRecommendations(
                  activity.watchedHistory,
                  activity.favorites,
                );
                activity.checkForNewEpisodes();
              }
            });
          } else if (activity.seriesProgressList.isNotEmpty) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                activity.checkForNewEpisodes();
              }
            });
          }

          return RefreshIndicator(
            color: AppColors.accent,
            backgroundColor: AppColors.surfaceElevated,
            onRefresh: () => provider.refresh(
              watched: activity.watchedHistory,
              favorites: activity.favorites,
            ),
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: CustomScrollView(
                slivers: [
                  // Cinematic full-bleed hero carousel
                  if (home.featured.isNotEmpty)
                    SliverToBoxAdapter(
                      child: _HeroCarousel(
                        items: home.featured,
                        controller: _heroController,
                        currentIndex: _heroIndex,
                        onPageChanged: (i) => setState(() => _heroIndex = i),
                        onTapItem: (m) => _openMedia(context, m),
                      ),
                    )
                  else
                    SliverToBoxAdapter(
                      child: SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                          child: _BrandWordmark(),
                        ),
                      ),
                    ),

                  // Continue Watching rail (offline series progress)
                  if (continueWatching.isNotEmpty) ...[
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(20, 24, 20, 12),
                        child: Row(
                          children: [
                            Icon(
                              Icons.play_circle_fill_rounded,
                              color: AppColors.accent,
                              size: 20,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'ادامه تماشا',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                                color: AppColors.inkPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: 122,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          itemCount: continueWatching.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 12),
                          itemBuilder: (context, index) {
                            final progress = continueWatching[index];
                            return _ContinueWatchingCard(
                              progress: progress,
                              newEpisodesCount:
                                  newEpisodesMap[progress.mediaUrl] ?? 0,
                            );
                          },
                        ),
                      ),
                    ),
                  ],

                  // Personalized Recommendations rail (offline-first, >= 3 tracked)
                  if (recommendations.isNotEmpty) ...[
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 26, 20, 12),
                        child: Row(
                          children: [
                            Container(
                              width: 4,
                              height: 18,
                              decoration: BoxDecoration(
                                color: AppColors.accent,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Text(
                                'پیشنهاد برای شما',
                                style: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.inkPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: railHeight,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          itemCount: recommendations.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 12),
                          itemBuilder: (context, index) {
                            final media = recommendations[index];
                            return MovieCard(
                              movie: media,
                              showQuickWatchToggle: true,
                              onTap: () => _openMedia(context, media),
                            );
                          },
                        ),
                      ),
                    ),
                  ],

                  // Horizontal media rails
                  ...home.sections.expand(
                    (section) => [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 26, 20, 12),
                          child: Row(
                            children: [
                              Container(
                                width: 4,
                                height: 18,
                                decoration: BoxDecoration(
                                  color: AppColors.accent,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  section.title,
                                  style: const TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.inkPrimary,
                                  ),
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () => context.push(
                                  section.seeAllUrl ??
                                      '/browse?title=${Uri.encodeComponent(section.title)}',
                                ),
                                iconAlignment: IconAlignment.end,
                                icon: const Icon(
                                  Icons.chevron_left_rounded,
                                  size: 18,
                                  color: AppColors.accent,
                                  textDirection: TextDirection.ltr,
                                ),
                                label: const Text(
                                  'مشاهده همه',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.accent,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: SizedBox(
                          height: railHeight,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            itemCount: section.items.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 12),
                            itemBuilder: (context, index) {
                              final media = section.items[index];
                              return MovieCard(
                                movie: media,
                                showQuickWatchToggle: true,
                                onTap: () => _openMedia(context, media),
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),

                  // Bottom clearance for floating pill nav dock
                  const SliverToBoxAdapter(
                    child: SizedBox(height: 112),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, HomeProvider provider) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.border),
                ),
                child: const Icon(
                  Icons.wifi_off_rounded,
                  size: 44,
                  color: AppColors.danger,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                provider.error!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkPrimary,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'اتصال اینترنت خود را بررسی کنید. در صورت روشن بودن فیلترشکن، آن را خاموش کرده و دوباره تلاش کنید.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5, color: AppColors.inkSecondary),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: provider.loadHome,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('تلاش مجدد'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingSkeleton(double railHeight) {
    return SingleChildScrollView(
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PosterSkeleton(
              width: double.infinity,
              height: 380,
              borderRadius: 0,
            ),
            ...List.generate(
              3,
              (_) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(20, 24, 20, 12),
                    child: TextSkeleton(width: 160, height: 22),
                  ),
                  SizedBox(
                    height: railHeight,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: 5,
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (_, _) => const MovieCardSkeleton(),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 112),
          ],
        ),
      ),
    );
  }
}

class _BrandWordmark extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'فیلم آرا',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: AppColors.inkPrimary,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(width: 6),
        Container(
          width: 7,
          height: 7,
          decoration: const BoxDecoration(
            color: AppColors.accent,
            shape: BoxShape.circle,
          ),
        ),
      ],
    );
  }
}

class _HeroCarousel extends StatelessWidget {
  final List<Media> items;
  final PageController controller;
  final int currentIndex;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<Media> onTapItem;

  const _HeroCarousel({
    required this.items,
    required this.controller,
    required this.currentIndex,
    required this.onPageChanged,
    required this.onTapItem,
  });

  @override
  Widget build(BuildContext context) {
    final visibleCount = items.length.clamp(0, 6);

    return SizedBox(
      height: 410,
      child: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            controller: controller,
            itemCount: visibleCount,
            onPageChanged: onPageChanged,
            itemBuilder: (context, index) {
              final media = items[index];
              final image = (media.backdropUrl != null &&
                      media.backdropUrl!.isNotEmpty)
                  ? media.backdropUrl!
                  : (media.posterUrl ?? '');

              return GestureDetector(
                onTap: () => onTapItem(media),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (image.isNotEmpty)
                      CachedNetworkImage(
                        imageUrl: image,
                        fit: BoxFit.cover,
                        alignment: Alignment.topCenter,
                        placeholder: (_, _) =>
                            Container(color: AppColors.surface),
                        errorWidget: (_, _, _) =>
                            Container(color: AppColors.surface),
                      )
                    else
                      Container(color: AppColors.surface),

                    // Seamless cinema gradient into canvas
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0x99080B0E),
                            Colors.transparent,
                            Color(0xCC080B0E),
                            AppColors.canvas,
                          ],
                          stops: [0.0, 0.28, 0.72, 1.0],
                        ),
                      ),
                    ),

                    // Hero content overlay
                    Positioned(
                      left: 20,
                      right: 20,
                      bottom: 34,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              if (media.rating != null &&
                                  media.rating!.isNotEmpty)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.accent,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.star_rounded,
                                        size: 14,
                                        color: AppColors.canvas,
                                      ),
                                      const SizedBox(width: 3),
                                      Text(
                                        media.rating!,
                                        style: const TextStyle(
                                          color: AppColors.canvas,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              if (media.year != null && media.year!.isNotEmpty)
                                _HeroChip(label: media.year!),
                              if (media.type == 'series')
                                const _HeroChip(label: 'سریال')
                              else
                                const _HeroChip(label: 'فیلم'),
                              if (media.doubled == true)
                                const _HeroChip(label: 'دوبله فارسی'),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            media.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              color: AppColors.inkPrimary,
                              height: 1.15,
                            ),
                          ),
                          if (media.titleFa != null &&
                              media.titleFa!.trim().isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              media.titleFa!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                color: AppColors.inkSecondary,
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceElevated
                                  .withValues(alpha: 0.9),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: AppColors.accent.withValues(alpha: 0.6),
                              ),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.play_arrow_rounded,
                                  color: AppColors.accent,
                                  size: 20,
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'مشاهده جزئیات',
                                  style: TextStyle(
                                    color: AppColors.inkPrimary,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),

          // Floating minimal brand wordmark
          Positioned(
            top: 0,
            right: 20,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.only(top: 14),
                child: _BrandWordmark(),
              ),
            ),
          ),

          // Animated pill page indicators
          Positioned(
            left: 20,
            right: 20,
            bottom: 12,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(visibleCount, (index) {
                final active = index == currentIndex;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  height: 5,
                  width: active ? 22 : 6,
                  decoration: BoxDecoration(
                    color: active
                        ? AppColors.accent
                        : AppColors.inkSecondary.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(999),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroChip extends StatelessWidget {
  final String label;

  const _HeroChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.canvas.withValues(alpha: 0.68),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.inkPrimary,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _ContinueWatchingCard extends StatelessWidget {
  final SeriesProgress progress;
  final int newEpisodesCount;

  const _ContinueWatchingCard({
    required this.progress,
    this.newEpisodesCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final barColor =
        progress.isCompleted ? AppColors.watched : AppColors.accent;
    final percent = (progress.progress * 100).round();
    final nextEp = computeNextUnwatchedEpisode(progress);

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push(
          '/detail?url=${Uri.encodeComponent(progress.mediaUrl)}'
          '&title=${Uri.encodeComponent(progress.mediaTitle)}'
          '&id=${progress.postId ?? ''}'
          '&type=series',
        ),
        child: Container(
          width: 286,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 64,
                  height: 100,
                  child: (progress.mediaPoster != null &&
                          progress.mediaPoster!.isNotEmpty)
                      ? CachedNetworkImage(
                          imageUrl: progress.mediaPoster!,
                          fit: BoxFit.cover,
                          placeholder: (_, _) =>
                              Container(color: AppColors.surfaceElevated),
                          errorWidget: (_, _, _) => Container(
                            color: AppColors.surfaceElevated,
                            child: const Icon(
                              Icons.tv_rounded,
                              color: AppColors.inkSecondary,
                            ),
                          ),
                        )
                      : Container(
                          color: AppColors.surfaceElevated,
                          child: const Icon(
                            Icons.tv_rounded,
                            color: AppColors.inkSecondary,
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            progress.mediaTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.inkPrimary,
                            ),
                          ),
                        ),
                        if (newEpisodesCount > 0) ...[
                          const SizedBox(width: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.accentSoft,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: AppColors.accent.withValues(alpha: 0.6),
                              ),
                            ),
                            child: Text(
                              '+$newEpisodesCount جدید',
                              style: const TextStyle(
                                color: AppColors.accent,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            nextEp != null
                                ? 'بعدی: ${nextEp.label}'
                                : (progress.lastEpisodeLabel ?? ''),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.inkSecondary,
                            ),
                          ),
                        ),
                        if (nextEp != null)
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 28,
                              minHeight: 28,
                            ),
                            tooltip: 'پخش قسمت بعدی',
                            icon: const Icon(
                              Icons.play_circle_fill_rounded,
                              color: AppColors.accent,
                              size: 24,
                            ),
                            onPressed: () => context.push(
                              '/detail?url=${Uri.encodeComponent(progress.mediaUrl)}'
                              '&title=${Uri.encodeComponent(progress.mediaTitle)}'
                              '&id=${progress.postId ?? ''}'
                              '&type=series'
                              '&autoOpenDownload=true'
                              '&targetSeason=${Uri.encodeComponent(nextEp.seasonLabel ?? '')}',
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: TweenAnimationBuilder<double>(
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeOutCubic,
                        tween: Tween<double>(end: progress.progress),
                        builder: (context, value, _) => LinearProgressIndicator(
                          value: value,
                          minHeight: 6,
                          backgroundColor: AppColors.surfaceElevated,
                          valueColor: AlwaysStoppedAnimation<Color>(barColor),
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      progress.totalEpisodes > 0
                          ? '${progress.watchedCount}/${progress.totalEpisodes} قسمت • $percent%'
                          : '${progress.watchedCount} قسمت دیده‌شده',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: barColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
