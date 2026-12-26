import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../data/models/user/user_activity.dart';
import '../../../../providers/user_activity_provider.dart';

enum _WatchedFilter { all, series, movies }

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  _WatchedFilter _filter = _WatchedFilter.all;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<UserActivityProvider>().loadAll();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('پروفایل'),
          bottom: TabBar(
            controller: _tabController,
            indicatorColor: colorScheme.primary,
            labelColor: colorScheme.primary,
            unselectedLabelColor: colorScheme.onSurface.withValues(alpha: 0.6),
            tabs: const [
              Tab(text: 'تماشا شده‌ها'),
              Tab(text: 'لیست تماشا'),
              Tab(text: 'مورد علاقه‌ها'),
            ],
          ),
        ),
        body: Consumer<UserActivityProvider>(
          builder: (context, provider, child) {
            if (provider.isLoading && !provider.isLoaded) {
              return const Center(child: CircularProgressIndicator());
            }

            return TabBarView(
              controller: _tabController,
              children: [
                _buildWatchedTab(context, provider),
                _buildGridTab(
                  context,
                  items: provider.watchlist,
                  emptyMessage: 'لیست تماشای شما خالی است',
                  emptyIcon: Icons.bookmark_border,
                  onRemove: (item) =>
                      provider.removeFromWatchlist(item.mediaUrl),
                ),
                _buildGridTab(
                  context,
                  items: provider.favorites,
                  emptyMessage: 'هیچ موردی به علاقه‌مندی‌ها اضافه نشده',
                  emptyIcon: Icons.favorite_border,
                  onRemove: (item) =>
                      provider.removeFromFavorites(item.mediaUrl),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildWatchedTab(BuildContext context, UserActivityProvider provider) {
    final seriesList = provider.seriesProgressList;
    final moviesList = provider.watchedMovies;

    if (seriesList.isEmpty && moviesList.isEmpty) {
      return _buildEmptyState(
        context,
        message: 'هنوز فیلم یا سریالی تماشا نکرده‌اید',
        icon: Icons.history,
      );
    }

    final showSeries =
        _filter == _WatchedFilter.all || _filter == _WatchedFilter.series;
    final showMovies =
        _filter == _WatchedFilter.all || _filter == _WatchedFilter.movies;

    final visibleSeries = showSeries ? seriesList : const <SeriesProgress>[];
    final visibleMovies = showMovies ? moviesList : const <WatchedItem>[];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Summary stats card
        Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          decoration: BoxDecoration(
            color: const Color(0xFF141414),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Theme.of(context).colorScheme.outline),
          ),
          child: Row(
            children: [
              _StatItem(
                label: 'فیلم دیده‌شده',
                value: '${moviesList.length}',
                icon: Icons.movie_outlined,
              ),
              _StatItem(
                label: 'سریال',
                value: '${seriesList.length}',
                icon: Icons.tv_outlined,
              ),
              _StatItem(
                label: 'قسمت دیده‌شده',
                value: '${provider.totalWatchedEpisodesCount}',
                icon: Icons.playlist_add_check_rounded,
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // Filter chips
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: const Text('همه'),
              selected: _filter == _WatchedFilter.all,
              onSelected: (_) => setState(() => _filter = _WatchedFilter.all),
            ),
            ChoiceChip(
              label: Text('سریال‌ها (${seriesList.length})'),
              selected: _filter == _WatchedFilter.series,
              onSelected: (_) =>
                  setState(() => _filter = _WatchedFilter.series),
            ),
            ChoiceChip(
              label: Text('فیلم‌ها (${moviesList.length})'),
              selected: _filter == _WatchedFilter.movies,
              onSelected: (_) =>
                  setState(() => _filter = _WatchedFilter.movies),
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
              icon: _filter == _WatchedFilter.series ? Icons.tv : Icons.movie,
            ),
          ),

        if (visibleSeries.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: Text(
              'سریال‌ها و پیشرفت تماشا',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
          ...visibleSeries.map(
            (series) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _SeriesProgressTile(progress: series),
            ),
          ),
        ],

        if (visibleMovies.isNotEmpty) ...[
          Padding(
            padding: EdgeInsets.only(
              top: visibleSeries.isNotEmpty ? 12 : 0,
              bottom: 10,
            ),
            child: const Text(
              'فیلم‌های تماشا شده',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
          ...visibleMovies.map(
            (movie) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _WatchedMovieTile(
                item: movie,
                onToggle: () => _showToggleConfirmDialog(
                  context,
                  provider,
                  movie,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildGridTab(
    BuildContext context, {
    required List<WatchlistItem> items,
    required String emptyMessage,
    required IconData emptyIcon,
    required Function(WatchlistItem) onRemove,
  }) {
    if (items.isEmpty) {
      return _buildEmptyState(
        context,
        message: emptyMessage,
        icon: emptyIcon,
      );
    }

    final screenWidth = MediaQuery.of(context).size.width;
    final cardWidth = (screenWidth * 0.3).clamp(130.0, 170.0);

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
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
          onRemove: () => onRemove(item),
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 64,
            color:
                Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showToggleConfirmDialog(
    BuildContext context,
    UserActivityProvider provider,
    WatchedItem item,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('حذف از تماشا شده‌ها'),
          content: const Text(
            'آیا مطمئن هستید که می‌خواهید این فیلم را از لیست تماشا شده‌ها حذف کنید؟',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('انصراف'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error,
              ),
              child: const Text('حذف'),
            ),
          ],
        ),
      ),
    );

    if (confirm == true && context.mounted) {
      await provider.toggleWatched(item.storageKey);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'علامت تماشا شده برداشته شد',
              textDirection: TextDirection.rtl,
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _StatItem({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: colorScheme.primary, size: 22),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              color: colorScheme.onSurface.withValues(alpha: 0.65),
            ),
          ),
        ],
      ),
    );
  }
}

class _SeriesProgressTile extends StatelessWidget {
  final SeriesProgress progress;

  const _SeriesProgressTile({required this.progress});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final barColor = progress.isCompleted ? Colors.green : colorScheme.primary;
    final percent = (progress.progress * 100).round();

    return Material(
      color: colorScheme.surface,
      borderRadius: BorderRadius.circular(16),
      elevation: 2,
      child: InkWell(
        onTap: () => context.push(
          '/detail?url=${Uri.encodeComponent(progress.mediaUrl)}'
          '&title=${Uri.encodeComponent(progress.mediaTitle)}'
          '&id=${progress.postId ?? ''}'
          '&type=series',
        ),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Poster
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: 60,
                  height: 90,
                  child: (progress.mediaPoster != null &&
                          progress.mediaPoster!.isNotEmpty)
                      ? CachedNetworkImage(
                          imageUrl: progress.mediaPoster!,
                          fit: BoxFit.cover,
                          placeholder: (_, _) =>
                              Container(color: Colors.grey[800]),
                          errorWidget: (_, _, _) => Container(
                            color: Colors.grey[800],
                            child:
                                Icon(Icons.tv, color: colorScheme.onSurface),
                          ),
                        )
                      : Container(
                          color: Colors.grey[800],
                          child: Icon(Icons.tv, color: colorScheme.onSurface),
                        ),
                ),
              ),

              const SizedBox(width: 12),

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
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ),
                        if (progress.isCompleted)
                          const Padding(
                            padding: EdgeInsets.only(right: 6),
                            child: Icon(
                              Icons.check_circle_rounded,
                              color: Colors.green,
                              size: 18,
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
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color:
                                  colorScheme.onSurface.withValues(alpha: 0.65),
                            ),
                      ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: progress.progress,
                        minHeight: 7,
                        backgroundColor: Colors.grey.shade800,
                        valueColor: AlwaysStoppedAnimation<Color>(barColor),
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
                            style: TextStyle(
                              fontSize: 12,
                              color:
                                  colorScheme.onSurface.withValues(alpha: 0.75),
                            ),
                          ),
                        ),
                        if (progress.totalEpisodes > 0)
                          Text(
                            '$percent%',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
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
  final VoidCallback onToggle;

  const _WatchedMovieTile({
    required this.item,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      color: colorScheme.surface,
      borderRadius: BorderRadius.circular(16),
      elevation: 2,
      child: InkWell(
        onTap: () => context.push(
          '/detail?url=${Uri.encodeComponent(item.mediaUrl)}'
          '&title=${Uri.encodeComponent(item.mediaTitle)}'
          '&id=${item.postId ?? ''}'
          '&type=movie',
        ),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Poster
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: 60,
                  height: 90,
                  child: (item.mediaPoster != null &&
                          item.mediaPoster!.isNotEmpty)
                      ? CachedNetworkImage(
                          imageUrl: item.mediaPoster!,
                          fit: BoxFit.cover,
                          placeholder: (_, _) =>
                              Container(color: Colors.grey[800]),
                          errorWidget: (_, _, _) => Container(
                            color: Colors.grey[800],
                            child: Icon(Icons.movie,
                                color: colorScheme.onSurface),
                          ),
                        )
                      : Container(
                          color: Colors.grey[800],
                          child:
                              Icon(Icons.movie, color: colorScheme.onSurface),
                        ),
                ),
              ),

              const SizedBox(width: 12),

              // Title & Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.mediaTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          Icons.movie,
                          size: 14,
                          color: colorScheme.onSurface.withValues(alpha: 0.6),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _formatRelativeDate(item.watchedAt),
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurface
                                        .withValues(alpha: 0.6),
                                  ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Toggle watched button
              IconButton(
                onPressed: onToggle,
                tooltip: 'حذف علامت تماشا شده',
                icon: const Icon(
                  Icons.check_circle,
                  color: Colors.green,
                  size: 26,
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
  final VoidCallback onRemove;

  const _WatchlistCard({
    required this.item,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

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
          color: const Color(0xFF1E1E1E),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.5),
              blurRadius: 10,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Column(
            children: [
              // Poster Section
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    (item.mediaPoster != null && item.mediaPoster!.isNotEmpty)
                        ? CachedNetworkImage(
                            imageUrl: item.mediaPoster!,
                            fit: BoxFit.cover,
                            placeholder: (_, _) =>
                                Container(color: Colors.grey[800]),
                            errorWidget: (_, _, _) => Container(
                              color: Colors.grey[800],
                              child: Icon(Icons.movie,
                                  size: 40, color: colorScheme.onSurface),
                            ),
                          )
                        : Container(
                            color: Colors.grey[800],
                            child: Icon(Icons.movie,
                                size: 40, color: colorScheme.onSurface),
                          ),

                    // Remove button
                    Positioned(
                      top: 8,
                      right: 8,
                      child: GestureDetector(
                        onTap: () {
                          onRemove();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                item.isFavorite
                                    ? 'از علاقه‌مندی‌ها حذف شد'
                                    : 'از لیست تماشا حذف شد',
                                textDirection: TextDirection.rtl,
                              ),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.75),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.close,
                            color: colorScheme.error,
                            size: 16,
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
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.75),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          item.mediaType == 'series' ? 'سریال' : 'فیلم',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Title
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(
                  item.mediaTitle,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    height: 1.3,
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
