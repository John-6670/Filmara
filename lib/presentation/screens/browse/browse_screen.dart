import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../providers/browse_provider.dart';
import '../../widgets/home/movie_card.dart';
import '../../widgets/skeletons.dart';

class BrowseScreen extends StatefulWidget {
  final String title;
  final String? type;
  final String? sort;
  final bool dubbed;
  final String? genre;
  final String? minYear;
  final String? maxYear;

  const BrowseScreen({
    super.key,
    required this.title,
    this.type,
    this.sort,
    this.dubbed = false,
    this.genre,
    this.minYear,
    this.maxYear,
  });

  @override
  State<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends State<BrowseScreen> {
  String? _type;
  String? _sort;
  bool _dubbed = false;

  @override
  void initState() {
    super.initState();
    _type = widget.type == 'movie' ? 'post' : widget.type;
    _sort = widget.sort;
    _dubbed = widget.dubbed;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _load();
    });
  }

  Future<void> _load() {
    return context.read<BrowseProvider>().load(
          type: _type,
          sort: _sort,
          dubbed: _dubbed ? true : null,
          genre: widget.genre,
          minYear: widget.minYear,
          maxYear: widget.maxYear,
        );
  }

  String _sortLabel(String? sort) {
    switch (sort) {
      case 'rating:desc':
        return 'بالاترین امتیاز';
      case 'modified_at:desc':
        return 'جدیدترین';
      case 'year:desc':
        return 'سال ساخت';
      default:
        return 'مرتب‌سازی';
    }
  }

  Future<void> _openSortSheet() async {
    final selected = await showModalBottomSheet<String?>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'مرتب‌سازی',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (final entry in const [
                    (value: '', label: 'پیش‌فرض'),
                    (value: 'rating:desc', label: 'بالاترین امتیاز'),
                    (value: 'modified_at:desc', label: 'جدیدترین'),
                    (value: 'year:desc', label: 'سال ساخت'),
                  ])
                    ListTile(
                      title: Text(
                        entry.label,
                        style: TextStyle(
                          color: (_sort ?? '') == entry.value
                              ? AppColors.accent
                              : AppColors.inkPrimary,
                        ),
                      ),
                      trailing: (_sort ?? '') == entry.value
                          ? const Icon(Icons.check_rounded,
                              color: AppColors.accent)
                          : null,
                      onTap: () => Navigator.pop(sheetContext, entry.value),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (selected == null) return;
    setState(() {
      _sort = selected.isEmpty ? null : selected;
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final cardWidth = (screenWidth * 0.34).clamp(132.0, 168.0);
    final crossAxisCount = (screenWidth / cardWidth).floor().clamp(2, 4);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.canvas,
        appBar: AppBar(
          backgroundColor: AppColors.canvas,
          title: Text(widget.title),
        ),
        body: Column(
          children: [
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  ChoiceChip(
                    label: const Text('همه'),
                    showCheckmark: false,
                    selected: _type == null,
                    onSelected: (_) {
                      setState(() => _type = null);
                      _load();
                    },
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('فیلم'),
                    showCheckmark: false,
                    selected: _type == 'post',
                    onSelected: (_) {
                      setState(() => _type = 'post');
                      _load();
                    },
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('سریال'),
                    showCheckmark: false,
                    selected: _type == 'series',
                    onSelected: (_) {
                      setState(() => _type = 'series');
                      _load();
                    },
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: const Text('دوبله فارسی'),
                    showCheckmark: false,
                    selected: _dubbed,
                    onSelected: (v) {
                      setState(() => _dubbed = v);
                      _load();
                    },
                  ),
                  const SizedBox(width: 8),
                  ActionChip(
                    avatar: const Icon(Icons.sort_rounded, size: 16),
                    label: Text(_sortLabel(_sort)),
                    onPressed: _openSortSheet,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Consumer<BrowseProvider>(
                builder: (context, provider, child) {
                  if (provider.isLoading) {
                    return GridView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        childAspectRatio: 0.56,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 16,
                      ),
                      itemCount: 8,
                      itemBuilder: (_, _) => const MovieCardSkeleton(),
                    );
                  }

                  if (provider.error != null) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.wifi_off_rounded,
                              size: 42,
                              color: AppColors.danger,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              provider.error!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: AppColors.inkPrimary,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              onPressed: _load,
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('تلاش مجدد'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  if (provider.items.isEmpty) {
                    return const Center(
                      child: Text(
                        'موردی یافت نشد',
                        style: TextStyle(
                          color: AppColors.inkSecondary,
                          fontSize: 15,
                        ),
                      ),
                    );
                  }

                  return RefreshIndicator(
                    color: AppColors.accent,
                    backgroundColor: AppColors.surfaceElevated,
                    onRefresh: _load,
                    child: GridView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        childAspectRatio: 0.56,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 16,
                      ),
                      itemCount: provider.items.length,
                      itemBuilder: (context, index) {
                        final media = provider.items[index];
                        return MovieCard(
                          movie: media,
                          width: double.infinity,
                          onTap: () => context.push(
                            '/detail?url=${Uri.encodeComponent(media.url)}'
                            '&title=${Uri.encodeComponent(media.title)}'
                            '&id=${media.postId ?? ''}'
                            '&type=${Uri.encodeComponent(media.type)}',
                            extra: media,
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
