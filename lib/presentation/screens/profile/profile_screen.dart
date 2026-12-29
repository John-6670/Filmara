import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/services/cache_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../data/models/user/user_activity.dart';
import '../../../../providers/download_provider.dart';
import '../../../../providers/user_activity_provider.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/navigation/main_shell.dart';
import '../../widgets/profile/watch_insights_sheet.dart';

enum _WatchedFilter { all, series, movies }

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  int _selectedTab = 0; // 0 = watched, 1 = watchlist, 2 = favorites
  _WatchedFilter _filter = _WatchedFilter.all;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<UserActivityProvider>().loadAll();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop =
        MediaQuery.of(context).size.width >= MainShell.desktopBreakpoint;
    final activeDownloads =
        Provider.of<DownloadProvider?>(context)?.activeCount ?? 0;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.canvas,
        body: Consumer<UserActivityProvider>(
          builder: (context, provider, child) {
            if (provider.isLoading && !provider.isLoaded) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.accent),
              );
            }

            final seriesCount = provider.seriesProgressList.length;
            final moviesCount = provider.watchedMovies.length;
            final episodesCount = provider.totalWatchedEpisodesCount;

            void openInsights() {
              final cache = Provider.of<CacheService?>(
                    context,
                    listen: false,
                  ) ??
                  CacheService();
              final sheet = WatchInsightsSheet(
                watchedHistory: provider.watchedHistory,
                seriesProgressList: provider.seriesProgressList,
                cacheService: cache,
              );
              if (isDesktop) {
                showDialog(
                  context: context,
                  builder: (_) => Dialog(
                    backgroundColor: Colors.transparent,
                    insetPadding: const EdgeInsets.all(24),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 540),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: sheet,
                      ),
                    ),
                  ),
                );
              } else {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => sheet,
                );
              }
            }

            final actionButtons = Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Material(
                  key: const ValueKey('profile_downloads_button'),
                  color: AppColors.surface,
                  shape: const CircleBorder(
                    side: BorderSide(color: AppColors.border),
                  ),
                  child: IconButton(
                    icon: Badge.count(
                      count: activeDownloads,
                      isLabelVisible: activeDownloads > 0,
                      backgroundColor: AppColors.accent,
                      textColor: AppColors.canvas,
                      child: const Icon(
                        Icons.download_rounded,
                        color: AppColors.inkPrimary,
                        size: 21,
                      ),
                    ),
                    tooltip: 'دانلودها',
                    onPressed: () => context.push('/downloads'),
                  ),
                ),
                const SizedBox(width: 8),
                Material(
                  key: const ValueKey('profile_settings_button'),
                  color: AppColors.surface,
                  shape: const CircleBorder(
                    side: BorderSide(color: AppColors.border),
                  ),
                  child: IconButton(
                    icon: const Icon(
                      Icons.settings_rounded,
                      color: AppColors.inkPrimary,
                      size: 21,
                    ),
                    tooltip: 'تنظیمات',
                    onPressed: () => context.push('/settings'),
                  ),
                ),
              ],
            );

            final segmentedTabs = Container(
              height: isDesktop ? 44 : 46,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  _SegmentTab(
                    label: 'تماشا شده‌ها',
                    selected: _selectedTab == 0,
                    onTap: () => setState(() => _selectedTab = 0),
                  ),
                  _SegmentTab(
                    label: 'لیست تماشا',
                    selected: _selectedTab == 1,
                    onTap: () => setState(() => _selectedTab = 1),
                  ),
                  _SegmentTab(
                    label: 'مورد علاقه‌ها',
                    selected: _selectedTab == 2,
                    onTap: () => setState(() => _selectedTab = 2),
                  ),
                ],
              ),
            );

            final content = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (isDesktop)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(32, 20, 32, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'پروفایل من',
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                color: AppColors.inkPrimary,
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
                            const Spacer(),
                            SizedBox(width: 390, child: segmentedTabs),
                            const Spacer(),
                            actionButtons,
                          ],
                        ),
                        const SizedBox(height: 18),
                        InkWell(
                          key: const ValueKey('profile_insights_trigger'),
                          borderRadius: BorderRadius.circular(16),
                          onTap: openInsights,
                          child: Row(
                            children: [
                              _StatCard(
                                label: 'فیلم دیده‌شده',
                                value: '$moviesCount',
                                icon: Icons.movie_outlined,
                                accent: AppColors.accent,
                                compactHorizontal: true,
                              ),
                              const SizedBox(width: 12),
                              _StatCard(
                                label: 'سریال',
                                value: '$seriesCount',
                                icon: Icons.tv_rounded,
                                accent: AppColors.inkPrimary,
                                compactHorizontal: true,
                              ),
                              const SizedBox(width: 12),
                              _StatCard(
                                label: 'قسمت دیده‌شده',
                                value: '$episodesCount',
                                icon: Icons.playlist_add_check_rounded,
                                accent: AppColors.watched,
                                compactHorizontal: true,
                              ),
                              const SizedBox(width: 12),
                              Container(
                                height: 70,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 16),
                                decoration: BoxDecoration(
                                  color: AppColors.accentSoft,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color:
                                        AppColors.accent.withValues(alpha: 0.4),
                                  ),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.insights_rounded,
                                      color: AppColors.accent,
                                      size: 20,
                                    ),
                                    SizedBox(width: 8),
                                    Text(
                                      'مشاهده آمار',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.accent,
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
                  )
                else
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'پروفایل من',
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                color: AppColors.inkPrimary,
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
                            const Spacer(),
                            actionButtons,
                          ],
                        ),
                        const SizedBox(height: 16),
                        InkWell(
                          key: const ValueKey('profile_insights_trigger'),
                          borderRadius: BorderRadius.circular(16),
                          onTap: openInsights,
                          child: Row(
                            children: [
                              _StatCard(
                                label: 'فیلم دیده‌شده',
                                value: '$moviesCount',
                                icon: Icons.movie_outlined,
                                accent: AppColors.accent,
                              ),
                              const SizedBox(width: 10),
                              _StatCard(
                                label: 'سریال',
                                value: '$seriesCount',
                                icon: Icons.tv_rounded,
                                accent: AppColors.inkPrimary,
                              ),
                              const SizedBox(width: 10),
                              _StatCard(
                                label: 'قسمت دیده‌شده',
                                value: '$episodesCount',
                                icon: Icons.playlist_add_check_rounded,
                                accent: AppColors.watched,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        segmentedTabs,
                      ],
                    ),
                  ),

                const SizedBox(height: 12),

                // Tab content
                Expanded(
                  child: IndexedStack(
                    index: _selectedTab,
                    children: [
                      _buildWatchedTab(context, provider, isDesktop: isDesktop),
                      _buildGridTab(
                        context,
                        items: provider.watchlist,
                        emptyMessage: 'لیست تماشای شما خالی است',
                        emptyIcon: Icons.bookmark_border_rounded,
                        listName: 'لیست تماشا',
                        keyPrefix: 'watchlist',
                        isDesktop: isDesktop,
                        onRemove: (item) =>
                            provider.removeFromWatchlist(item.mediaUrl),
                      ),
                      _buildGridTab(
                        context,
                        items: provider.favorites,
                        emptyMessage: 'هیچ موردی به علاقه‌مندی‌ها اضافه نشده',
                        emptyIcon: Icons.favorite_border_rounded,
                        listName: 'علاقه‌مندی‌ها',
                        keyPrefix: 'favorites',
                        isDesktop: isDesktop,
                        onRemove: (item) =>
                            provider.removeFromFavorites(item.mediaUrl),
                      ),
                    ],
                  ),
                ),
              ],
            );

            return SafeArea(
              bottom: false,
              child: isDesktop
                  ? Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1280),
                        child: content,
                      ),
                    )
                  : content,
            );
          },
        ),
      ),
    );
  }

  Widget _buildWatchedTab(
    BuildContext context,
    UserActivityProvider provider, {
    required bool isDesktop,
  }) {
    final seriesList = provider.seriesProgressList;
    final moviesList = provider.watchedMovies;

    if (seriesList.isEmpty && moviesList.isEmpty) {
      return _buildEmptyState(
        context,
        message: 'هنوز فیلم یا سریالی تماشا نکرده‌اید',
        icon: Icons.history_rounded,
      );
    }

    final showSeries =
        _filter == _WatchedFilter.all || _filter == _WatchedFilter.series;
    final showMovies =
        _filter == _WatchedFilter.all || _filter == _WatchedFilter.movies;

    final visibleSeries = showSeries ? seriesList : const <SeriesProgress>[];
    final visibleMovies = showMovies ? moviesList : const <WatchedItem>[];

    final newEpisodesMap = provider.newEpisodesBySeriesUrl;
    return RefreshIndicator(
      color: AppColors.accent,
      backgroundColor: AppColors.surfaceElevated,
      onRefresh: () => provider.checkForNewEpisodes(force: true),
      child: ListView(
        padding: isDesktop
            ? const EdgeInsets.fromLTRB(32, 8, 32, 32)
            : const EdgeInsets.fromLTRB(20, 6, 20, 112),
        children: [
          // Filter chips
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('همه'),
                selected: _filter == _WatchedFilter.all,
                onSelected: (_) => setState(() => _filter = _WatchedFilter.all),
                showCheckmark: false,
              ),
              ChoiceChip(
                label: Text('سریال‌ها (${seriesList.length})'),
                selected: _filter == _WatchedFilter.series,
                onSelected: (_) =>
                    setState(() => _filter = _WatchedFilter.series),
                showCheckmark: false,
              ),
              ChoiceChip(
                label: Text('فیلم‌ها (${moviesList.length})'),
                selected: _filter == _WatchedFilter.movies,
                onSelected: (_) =>
                    setState(() => _filter = _WatchedFilter.movies),
                showCheckmark: false,
              ),
            ],
          ),

          const SizedBox(height: 16),

          if (visibleSeries.isEmpty && visibleMovies.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 48),
              child: _buildEmptyState(
                context,
                message: _filter == _WatchedFilter.series
                    ? 'هنوز سریالی تماشا نکرده‌اید'
                    : 'هنوز فیلمی تماشا نکرده‌اید',
                icon: _filter == _WatchedFilter.series
                    ? Icons.tv_rounded
                    : Icons.movie_outlined,
              ),
            ),

          if (visibleSeries.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Text(
                'سریال‌ها و پیشرفت تماشا',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkPrimary,
                ),
              ),
            ),
            if (isDesktop)
              LayoutBuilder(
                builder: (context, constraints) {
                  const spacing = 14.0;
                  final columns = constraints.maxWidth >= 1120 ? 3 : 2;
                  final tileWidth =
                      (constraints.maxWidth - spacing * (columns - 1)) /
                          columns;
                  return Wrap(
                    spacing: spacing,
                    runSpacing: spacing,
                    children: visibleSeries
                        .map(
                          (series) => SizedBox(
                            width: tileWidth,
                            child: _SeriesProgressTile(
                              progress: series,
                              newEpisodesCount:
                                  newEpisodesMap[series.mediaUrl] ?? 0,
                              onDelete: () => _confirmAndDeleteWatchedSeries(
                                context,
                                provider,
                                series,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  );
                },
              )
            else
              ...visibleSeries.map(
                (series) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _SeriesProgressTile(
                    progress: series,
                    newEpisodesCount: newEpisodesMap[series.mediaUrl] ?? 0,
                    onDelete: () => _confirmAndDeleteWatchedSeries(
                      context,
                      provider,
                      series,
                    ),
                  ),
                ),
              ),
          ],

          if (visibleMovies.isNotEmpty) ...[
            Padding(
              padding: EdgeInsets.only(
                top: visibleSeries.isNotEmpty ? (isDesktop ? 22 : 12) : 0,
                bottom: 10,
              ),
              child: const Text(
                'فیلم‌های تماشا شده',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkPrimary,
                ),
              ),
            ),
            if (isDesktop)
              LayoutBuilder(
                builder: (context, constraints) {
                  const spacing = 14.0;
                  final columns = constraints.maxWidth >= 1120 ? 3 : 2;
                  final tileWidth =
                      (constraints.maxWidth - spacing * (columns - 1)) /
                          columns;
                  return Wrap(
                    spacing: spacing,
                    runSpacing: spacing,
                    children: visibleMovies
                        .map(
                          (movie) => SizedBox(
                            width: tileWidth,
                            child: _WatchedMovieTile(
                              item: movie,
                              onDelete: () => _confirmAndDeleteWatchedMovie(
                                context,
                                provider,
                                movie,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  );
                },
              )
            else
              ...visibleMovies.map(
                (movie) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _WatchedMovieTile(
                    item: movie,
                    onDelete: () => _confirmAndDeleteWatchedMovie(
                      context,
                      provider,
                      movie,
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildGridTab(
    BuildContext context, {
    required List<WatchlistItem> items,
    required String emptyMessage,
    required IconData emptyIcon,
    required String listName,
    required String keyPrefix,
    required bool isDesktop,
    required Future<void> Function(WatchlistItem) onRemove,
  }) {
    if (items.isEmpty) {
      return _buildEmptyState(
        context,
        message: emptyMessage,
        icon: emptyIcon,
      );
    }

    final screenWidth = MediaQuery.of(context).size.width;
    final cardWidth = (screenWidth * 0.34).clamp(132.0, 168.0);

    return GridView.builder(
      padding: isDesktop
          ? const EdgeInsets.fromLTRB(32, 10, 32, 32)
          : const EdgeInsets.fromLTRB(20, 8, 20, 112),
      gridDelegate: isDesktop
          ? const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 196,
              crossAxisSpacing: 16,
              mainAxisSpacing: 18,
              childAspectRatio: 0.62,
            )
          : SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: (screenWidth / cardWidth).floor().clamp(2, 4),
              crossAxisSpacing: 12,
              mainAxisSpacing: 16,
              childAspectRatio: 0.62,
            ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return _WatchlistCard(
          item: item,
          listName: listName,
          keyPrefix: keyPrefix,
          onRemove: () async {
            final confirm = await _confirmDeleteDialog(
              context,
              title: 'حذف از $listName',
              message:
                  'آیا مطمئن هستید که می‌خواهید «${item.mediaTitle}» را از $listName حذف کنید؟',
            );
            if (confirm == true && context.mounted) {
              await onRemove(item);
              if (context.mounted) {
                AppSnackBar.showInfo(
                  context,
                  'از $listName حذف شد',
                  duration: const Duration(seconds: 2),
                );
              }
            }
          },
        );
      },
    );
  }

  Widget _buildEmptyState(
    BuildContext context, {
    required String message,
    required IconData icon,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 90),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.border),
              ),
              child: Icon(
                icon,
                size: 40,
                color: AppColors.inkSecondary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                color: AppColors.inkSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<bool?> _confirmDeleteDialog(
    BuildContext context, {
    required String title,
    required String message,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: AppColors.surfaceElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: AppColors.border),
          ),
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('انصراف'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.danger,
                foregroundColor: AppColors.inkPrimary,
              ),
              child: const Text('حذف'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmAndDeleteWatchedMovie(
    BuildContext context,
    UserActivityProvider provider,
    WatchedItem item,
  ) async {
    final confirm = await _confirmDeleteDialog(
      context,
      title: 'حذف از تماشا شده‌ها',
      message:
          'آیا مطمئن هستید که می‌خواهید «${item.mediaTitle}» را از لیست تماشا شده‌ها حذف کنید؟',
    );

    if (confirm == true && context.mounted) {
      await provider.removeWatchedMedia(item.mediaUrl);
      if (context.mounted) {
        AppSnackBar.showInfo(
          context,
          'فیلم از تماشا شده‌ها حذف شد',
          duration: const Duration(seconds: 2),
        );
      }
    }
  }

  Future<void> _confirmAndDeleteWatchedSeries(
    BuildContext context,
    UserActivityProvider provider,
    SeriesProgress progress,
  ) async {
    final confirm = await _confirmDeleteDialog(
      context,
      title: 'حذف از تماشا شده‌ها',
      message:
          'آیا مطمئن هستید که می‌خواهید «${progress.mediaTitle}» و تمام قسمت‌های آن را از لیست تماشا شده‌ها حذف کنید؟',
    );

    if (confirm == true && context.mounted) {
      await provider.removeWatchedMedia(progress.mediaUrl);
      if (context.mounted) {
        AppSnackBar.showInfo(
          context,
          'سریال از تماشا شده‌ها حذف شد',
          duration: const Duration(seconds: 2),
        );
      }
    }
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color accent;
  final bool compactHorizontal;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
    this.compactHorizontal = false,
  });

  @override
  Widget build(BuildContext context) {
    if (compactHorizontal) {
      return Expanded(
        child: Container(
          height: 70,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: accent, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: AppColors.inkPrimary,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: accent, size: 20),
            const SizedBox(height: 5),
            Text(
              value,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: AppColors.inkPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.inkSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SegmentTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SegmentTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? AppColors.canvas : AppColors.inkSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _SeriesProgressTile extends StatelessWidget {
  final SeriesProgress progress;
  final int newEpisodesCount;
  final VoidCallback onDelete;

  const _SeriesProgressTile({
    required this.progress,
    this.newEpisodesCount = 0,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final barColor =
        progress.isCompleted ? AppColors.watched : AppColors.accent;
    final percent = (progress.progress * 100).round();

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () => context.push(
          '/detail?url=${Uri.encodeComponent(progress.mediaUrl)}'
          '&title=${Uri.encodeComponent(progress.mediaTitle)}'
          '&id=${progress.postId ?? ''}'
          '&type=series',
        ),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: progress.isCompleted
                  ? AppColors.watched.withValues(alpha: 0.45)
                  : AppColors.border,
            ),
          ),
          child: Row(
            children: [
              // Poster
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 60,
                  height: 90,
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

              const SizedBox(width: 14),

              // Title, last episode, progress bar
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            progress.mediaTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.inkPrimary,
                            ),
                          ),
                        ),
                        if (newEpisodesCount > 0)
                          Container(
                            margin: const EdgeInsets.only(right: 6),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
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
                              '+$newEpisodesCount قسمت جدید',
                              style: const TextStyle(
                                color: AppColors.accent,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        if (progress.isCompleted)
                          const Padding(
                            padding: EdgeInsets.only(right: 6),
                            child: Icon(
                              Icons.check_circle_rounded,
                              color: AppColors.watched,
                              size: 18,
                            ),
                          ),
                        IconButton(
                          key: ValueKey(
                            'delete_watched_series_${progress.mediaUrl}',
                          ),
                          onPressed: onDelete,
                          tooltip: 'حذف از تماشا شده‌ها',
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 32,
                            minHeight: 32,
                          ),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: AppColors.danger,
                            size: 22,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    if (progress.lastEpisodeLabel != null)
                      Text(
                        'آخرین: ${progress.lastEpisodeLabel} • ${_formatRelativeDate(progress.lastWatchedAt)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: TweenAnimationBuilder<double>(
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeOutCubic,
                        tween: Tween<double>(end: progress.progress),
                        builder: (context, value, _) => LinearProgressIndicator(
                          value: value,
                          minHeight: 7,
                          backgroundColor: AppColors.surfaceElevated,
                          valueColor: AlwaysStoppedAnimation<Color>(barColor),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            progress.totalEpisodes > 0
                                ? '${progress.watchedCount} / ${progress.totalEpisodes} قسمت'
                                : '${progress.watchedCount} قسمت دیده‌شده',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.inkSecondary,
                            ),
                          ),
                        ),
                        if (progress.totalEpisodes > 0)
                          Text(
                            '$percent%',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: barColor,
                            ),
                          ),
                      ],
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

class _WatchedMovieTile extends StatelessWidget {
  final WatchedItem item;
  final VoidCallback onDelete;

  const _WatchedMovieTile({
    required this.item,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () => context.push(
          '/detail?url=${Uri.encodeComponent(item.mediaUrl)}'
          '&title=${Uri.encodeComponent(item.mediaTitle)}'
          '&id=${item.postId ?? ''}'
          '&type=movie',
        ),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 60,
                  height: 90,
                  child: (item.mediaPoster != null &&
                          item.mediaPoster!.isNotEmpty)
                      ? CachedNetworkImage(
                          imageUrl: item.mediaPoster!,
                          fit: BoxFit.cover,
                          placeholder: (_, _) =>
                              Container(color: AppColors.surfaceElevated),
                          errorWidget: (_, _, _) => Container(
                            color: AppColors.surfaceElevated,
                            child: const Icon(
                              Icons.movie_outlined,
                              color: AppColors.inkSecondary,
                            ),
                          ),
                        )
                      : Container(
                          color: AppColors.surfaceElevated,
                          child: const Icon(
                            Icons.movie_outlined,
                            color: AppColors.inkSecondary,
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.mediaTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.movie_outlined,
                          size: 14,
                          color: AppColors.inkSecondary,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          _formatRelativeDate(item.watchedAt),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.inkSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                key: ValueKey('delete_watched_movie_${item.mediaUrl}'),
                onPressed: onDelete,
                tooltip: 'حذف از تماشا شده‌ها',
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.danger,
                  size: 22,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WatchlistCard extends StatelessWidget {
  final WatchlistItem item;
  final String listName;
  final String keyPrefix;
  final VoidCallback onRemove;

  const _WatchlistCard({
    required this.item,
    required this.listName,
    required this.keyPrefix,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push(
        '/detail?url=${Uri.encodeComponent(item.mediaUrl)}'
        '&title=${Uri.encodeComponent(item.mediaTitle)}'
        '&id=${item.postId ?? ''}'
        '&type=${Uri.encodeComponent(item.mediaType)}',
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: AppColors.surface,
          border: Border.all(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  (item.mediaPoster != null && item.mediaPoster!.isNotEmpty)
                      ? CachedNetworkImage(
                          imageUrl: item.mediaPoster!,
                          fit: BoxFit.cover,
                          placeholder: (_, _) =>
                              Container(color: AppColors.surfaceElevated),
                          errorWidget: (_, _, _) => Container(
                            color: AppColors.surfaceElevated,
                            child: const Icon(
                              Icons.movie_outlined,
                              size: 36,
                              color: AppColors.inkSecondary,
                            ),
                          ),
                        )
                      : Container(
                          color: AppColors.surfaceElevated,
                          child: const Icon(
                            Icons.movie_outlined,
                            size: 36,
                            color: AppColors.inkSecondary,
                          ),
                        ),

                  // Remove button
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Tooltip(
                      message: 'حذف از $listName',
                      child: GestureDetector(
                        key: ValueKey('delete_${keyPrefix}_${item.mediaUrl}'),
                        behavior: HitTestBehavior.opaque,
                        onTap: onRemove,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: AppColors.canvas.withValues(alpha: 0.78),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.14),
                            ),
                          ),
                          child: const Icon(
                            Icons.delete_outline_rounded,
                            color: AppColors.danger,
                            size: 18,
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Type badge
                  Positioned(
                    bottom: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.canvas.withValues(alpha: 0.78),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.14),
                        ),
                      ),
                      child: Text(
                        item.mediaType == 'series' ? 'سریال' : 'فیلم',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.inkPrimary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                item.mediaTitle,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 12.5,
                  height: 1.25,
                  color: AppColors.inkPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _formatRelativeDate(DateTime date) {
  final now = DateTime.now();
  final diff = now.difference(date);

  if (diff.inDays == 0) {
    if (diff.inHours == 0) {
      if (diff.inMinutes <= 0) return 'همین الان';
      return '${diff.inMinutes} دقیقه پیش';
    }
    return '${diff.inHours} ساعت پیش';
  } else if (diff.inDays == 1) {
    return 'دیروز';
  } else if (diff.inDays < 7) {
    return '${diff.inDays} روز پیش';
  } else {
    return '${date.year}/${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}';
  }
}
