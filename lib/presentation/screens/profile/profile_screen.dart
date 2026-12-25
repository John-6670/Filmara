import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../../../providers/user_activity_provider.dart';
import '../../../../data/models/user/user_activity.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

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
    return Scaffold(
      appBar: AppBar(
        title: const Text('پروفایل'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Theme.of(context).colorScheme.primary,
          labelColor: Theme.of(context).colorScheme.primary,
          unselectedLabelColor: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
          tabs: const [
            Tab(text: 'مشاهده‌های اخیر'),
            Tab(text: 'لیست تماشا'),
            Tab(text: 'مورد علاقه‌ها'),
          ],
        ),
      ),
      body: Consumer<UserActivityProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          return TabBarView(
            controller: _tabController,
            children: [
              // Tab 1: Watched History
              _buildWatchedHistoryTab(context, provider),

              // Tab 2: Watchlist
              _buildGridTab(
                context,
                items: provider.watchlist,
                emptyMessage: 'لیست تماشای شما خالی است',
                onRemove: (item) => provider.removeFromWatchlist(item.mediaUrl),
              ),

              // Tab 3: Favorites
              _buildGridTab(
                context,
                items: provider.favorites,
                emptyMessage: 'هیچ موردی به علاقه‌مندی‌ها اضافه نشده',
                onRemove: (item) => provider.removeFromFavorites(item.mediaUrl),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildWatchedHistoryTab(BuildContext context, UserActivityProvider provider) {
    if (provider.watchedHistory.isEmpty) {
      return _buildEmptyState(
        context,
        message: 'هنوز محتوایی تماشا نکرده‌اید',
        icon: Icons.history,
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: provider.watchedHistory.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final item = provider.watchedHistory[index];
        return _WatchedHistoryTile(
          item: item,
          onToggle: () => _showToggleConfirmDialog(context, provider, item),
        );
      },
    );
  }

  Widget _buildGridTab(BuildContext context, {
    required List<WatchlistItem> items,
    required String emptyMessage,
    required Function(WatchlistItem) onRemove,
  }) {
    if (items.isEmpty) {
      return _buildEmptyState(
        context,
        message: emptyMessage,
        icon: items.isEmpty && emptyMessage.contains('تماشا') ? Icons.video_library : Icons.favorite,
      );
    }

    final screenWidth = MediaQuery.of(context).size.width;
    final cardWidth = (screenWidth * 0.3).clamp(130.0, 170.0);

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: ((MediaQuery.of(context).size.width / cardWidth).floor()).clamp(2, 4),
        crossAxisSpacing: 12,
        mainAxisSpacing: 16,
        childAspectRatio: 0.7,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return _WatchlistCard(
          item: item,
          onRemove: () => onRemove(item),
          mediaUrl: item.mediaUrl,
        );
      },
    );
  }

  Widget _buildEmptyState(BuildContext context, {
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
            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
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
    final isWatched = item.isWatched;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isWatched ? 'حذف از مشاهده‌ها' : 'بازگشت به مشاهده‌ها'),
        content: Text(
          isWatched
              ? 'آیا مطمئن هستید که می‌خواهید این مورد را از مشاهده‌های اخیر حذف کنید؟'
              : 'آیا می‌خواهید این مورد دوباره به مشاهده‌های اخیر اضافه شود؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: isWatched ? Theme.of(context).colorScheme.error : Theme.of(context).colorScheme.primary,
            ),
            child: Text(isWatched ? 'حذف' : 'بازگشت'),
          ),
        ],
      ),
    );

    if (confirm == true && context.mounted) {
      await provider.toggleWatched(item.storageKey);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isWatched ? 'علامت تماشا شده برداشته شد' : 'به عنوان تماشا شده علامت‌گذاری شد',
              textDirection: TextDirection.rtl,
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }
}

class _WatchedHistoryTile extends StatelessWidget {
  final WatchedItem item;
  final VoidCallback onToggle;

  const _WatchedHistoryTile({
    required this.item,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final hasEpisode = item.episodeId != null;

    return Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(16),
      elevation: 2,
      child: InkWell(
        onTap: () => context.push(
          '/detail?url=${Uri.encodeComponent(item.mediaUrl)}&title=${Uri.encodeComponent(item.mediaTitle)}',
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
                  child: item.mediaPoster != null
                      ? CachedNetworkImage(
                          imageUrl: item.mediaPoster!,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => Container(color: Colors.grey[800]),
                          errorWidget: (_, __, ___) => Container(
                            color: Colors.grey[800],
                            child: Icon(Icons.movie, color: Theme.of(context).colorScheme.onSurface),
                          ),
                        )
                      : Container(
                          color: Colors.grey[800],
                          child: Icon(Icons.movie, color: Theme.of(context).colorScheme.onSurface),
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
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (hasEpisode)
                      Text(
                        item.episodeId!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          item.mediaType == 'series' ? Icons.tv : Icons.movie,
                          size: 14,
                          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _formatDate(item.watchedAt),
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Checkbox to toggle watched
              GestureDetector(
                onTap: onToggle,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.check_circle,
                    color: Theme.of(context).colorScheme.primary,
                    size: 24,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inDays == 0) {
      if (diff.inHours == 0) {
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
}

class _WatchlistCard extends StatelessWidget {
  final WatchlistItem item;
  final VoidCallback onRemove;
  final String mediaUrl;

  const _WatchlistCard({
    required this.item,
    required this.onRemove,
    required this.mediaUrl,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push(
        '/detail?url=${Uri.encodeComponent(mediaUrl)}&title=${Uri.encodeComponent(item.mediaTitle)}',
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: const Color(0xFF1E1E1E),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.5),
              blurRadius: 10,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Poster Section
              Stack(
                children: [
                  AspectRatio(
                    aspectRatio: 2 / 3,
                    child: item.mediaPoster != null
                        ? CachedNetworkImage(
                            imageUrl: item.mediaPoster!,
                            fit: BoxFit.cover,
                            placeholder: (_, __) => Container(color: Colors.grey[800]),
                            errorWidget: (_, __, ___) => Container(
                              color: Colors.grey[800],
                              child: Icon(Icons.movie, size: 50, color: Theme.of(context).colorScheme.onSurface),
                            ),
                          )
                        : Container(
                            color: Colors.grey[800],
                            child: Icon(Icons.movie, size: 50, color: Theme.of(context).colorScheme.onSurface),
                          ),
                  ),

                  // Remove button
                  Positioned(
                    top: 8,
                    right: 8,
                    child: GestureDetector(
                      onTap: () {
                        // Stop propagation to parent onTap
                        // onRemove will be called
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
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.75),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.close,
                          color: Theme.of(context).colorScheme.error,
                          size: 18,
                        ),
                      ),
                    ),
                  ),

                  // Type badge
                  Positioned(
                    bottom: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.75),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        item.mediaType == 'series' ? 'مجموعه' : 'فیلم',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              // Title
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
                child: Text(
                  item.mediaTitle,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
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