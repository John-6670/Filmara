import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/f2m_taxonomy.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/app_settings_provider.dart';
import '../../../providers/search_provider.dart';
import '../../widgets/home/movie_card.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();

  void _onChanged(String query) {
    context.read<SearchProvider>().onQueryChanged(query);
    setState(() {});
  }

  void _submitSearch(String query) {
    final trimmed = query.trim();
    if (trimmed.isNotEmpty) {
      Provider.of<AppSettingsProvider?>(context, listen: false)
          ?.addRecentSearch(trimmed);
    }
    context.read<SearchProvider>().search(query);
    setState(() {});
  }

  void _recordRecentIfNonEmpty() {
    final trimmed = _controller.text.trim();
    if (trimmed.isNotEmpty) {
      Provider.of<AppSettingsProvider?>(context, listen: false)
          ?.addRecentSearch(trimmed);
    }
  }

  Future<void> _openSortSheet(SearchProvider provider) async {
    final current = provider.filters.sort;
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
                    'مرتب‌سازی نتایج',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (final entry in const [
                    (value: '', label: 'مرتبط‌ترین'),
                    (value: 'rating:desc', label: 'بالاترین امتیاز'),
                    (value: 'modified_at:desc', label: 'جدیدترین'),
                    (value: 'year:desc', label: 'جدیدترین سال ساخت'),
                  ])
                    ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      title: Text(
                        entry.label,
                        style: TextStyle(
                          color: (current ?? '') == entry.value
                              ? AppColors.accent
                              : AppColors.inkPrimary,
                          fontWeight: (current ?? '') == entry.value
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                      trailing: (current ?? '') == entry.value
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
    await provider.updateFilters(
      selected.isEmpty
          ? provider.filters.copyWith(clearSort: true)
          : provider.filters.copyWith(sort: selected),
    );
  }

  Future<void> _openYearSheet(SearchProvider provider) async {
    final minCtrl =
        TextEditingController(text: provider.filters.minYear ?? '');
    final maxCtrl =
        TextEditingController(text: provider.filters.maxYear ?? '');

    final apply = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: AppColors.surfaceElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: AppColors.border),
          ),
          title: const Text('محدوده سال ساخت'),
          content: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: minCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'از سال',
                    hintText: '2010',
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: maxCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'تا سال',
                    hintText: '2026',
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                minCtrl.clear();
                maxCtrl.clear();
                Navigator.pop(dialogContext, true);
              },
              child: const Text('پاک کردن'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('اعمال'),
            ),
          ],
        ),
      ),
    );

    final minText = minCtrl.text.trim();
    final maxText = maxCtrl.text.trim();
    minCtrl.dispose();
    maxCtrl.dispose();

    if (apply != true) return;
    await provider.updateFilters(
      provider.filters.copyWith(
        minYear: minText.isNotEmpty ? minText : null,
        clearMinYear: minText.isEmpty,
        maxYear: maxText.isNotEmpty ? maxText : null,
        clearMaxYear: maxText.isEmpty,
      ),
    );
  }

  static final List<({String slug, String label})> _genreOptions = [
    (slug: '', label: 'همه ژانرها'),
    ...f2mGenres.map((t) => (slug: t.id, label: t.labelFa)),
  ];

  static final List<({String slug, String label})> _countryOptions = [
    (slug: '', label: 'همه کشورها'),
    ...f2mCountries.map((t) => (slug: t.id, label: t.labelFa)),
  ];

  Future<String?> _openOptionSheet({
    required String title,
    required List<({String slug, String label})> options,
    required String? current,
  }) {
    return showModalBottomSheet<String?>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(sheetContext).size.height * 0.65,
          ),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 12),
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
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.inkPrimary,
                    ),
                  ),
                ),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                    itemCount: options.length,
                    itemBuilder: (context, index) {
                      final entry = options[index];
                      final selected = (current ?? '') == entry.slug;
                      return ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        title: Text(
                          entry.label,
                          style: TextStyle(
                            color: selected
                                ? AppColors.accent
                                : AppColors.inkPrimary,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                        trailing: selected
                            ? const Icon(
                                Icons.check_rounded,
                                color: AppColors.accent,
                              )
                            : null,
                        onTap: () => Navigator.pop(sheetContext, entry.slug),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openGenreSheet(SearchProvider provider) async {
    final selected = await _openOptionSheet(
      title: 'انتخاب ژانر',
      options: _genreOptions,
      current: provider.filters.genre,
    );
    if (selected == null) return;
    await provider.updateFilters(
      selected.isEmpty
          ? provider.filters.copyWith(clearGenre: true)
          : provider.filters.copyWith(genre: selected),
    );
  }

  Future<void> _openCountrySheet(SearchProvider provider) async {
    final selected = await _openOptionSheet(
      title: 'انتخاب کشور سازنده',
      options: _countryOptions,
      current: provider.filters.country,
    );
    if (selected == null) return;
    await provider.updateFilters(
      selected.isEmpty
          ? provider.filters.copyWith(clearCountry: true)
          : provider.filters.copyWith(country: selected),
    );
  }

  String _genreLabel(String? value) => genreLabelFa(value);

  String _countryLabel(String? value) => countryLabelFa(value);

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

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final cardWidth = (screenWidth * 0.34).clamp(132.0, 168.0);
    final crossAxisCount = (screenWidth / cardWidth).floor().clamp(2, 4);
    final settings = Provider.of<AppSettingsProvider?>(context);
    final recentSearches = settings?.recentSearches ?? const <String>[];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.canvas,
        body: SafeArea(
          child: Consumer<SearchProvider>(
            builder: (context, provider, child) {
              final filters = provider.filters;

              return Column(
                children: [
                  // Floating pill search bar
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                    child: Row(
                      children: [
                        Material(
                          color: AppColors.surface,
                          shape: const CircleBorder(
                            side: BorderSide(color: AppColors.border),
                          ),
                          child: IconButton(
                            icon: const Icon(
                              Icons.arrow_forward_rounded,
                              color: AppColors.inkPrimary,
                              size: 21,
                            ),
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Container(
                            height: 50,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceElevated,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: AppColors.border,
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.search_rounded,
                                  color: AppColors.accent,
                                  size: 21,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: TextField(
                                    controller: _controller,
                                    autofocus: true,
                                    textInputAction: TextInputAction.search,
                                    style: const TextStyle(
                                      color: AppColors.inkPrimary,
                                      fontSize: 14.5,
                                    ),
                                    decoration: const InputDecoration(
                                      hintText: 'جستجوی فیلم، سریال یا بازیگر...',
                                      hintStyle: TextStyle(
                                        color: AppColors.inkSecondary,
                                        fontSize: 14,
                                      ),
                                      border: InputBorder.none,
                                      isDense: true,
                                    ),
                                    onChanged: _onChanged,
                                    onSubmitted: _submitSearch,
                                  ),
                                ),
                                if (_controller.text.isNotEmpty)
                                  GestureDetector(
                                    onTap: () {
                                      _controller.clear();
                                      _onChanged('');
                                    },
                                    child: const Icon(
                                      Icons.close_rounded,
                                      color: AppColors.inkSecondary,
                                      size: 19,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Filter strip
                  SizedBox(
                    height: 44,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: [
                        ChoiceChip(
                          key: const ValueKey('search_filter_all'),
                          label: const Text('همه'),
                          showCheckmark: false,
                          selected: filters.type == null,
                          onSelected: (_) => provider.updateFilters(
                            filters.copyWith(clearType: true),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          key: const ValueKey('search_filter_movie'),
                          label: const Text('فیلم'),
                          showCheckmark: false,
                          selected: filters.type == 'post',
                          onSelected: (_) => provider.updateFilters(
                            filters.copyWith(type: 'post'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          key: const ValueKey('search_filter_series'),
                          label: const Text('سریال'),
                          showCheckmark: false,
                          selected: filters.type == 'series',
                          onSelected: (_) => provider.updateFilters(
                            filters.copyWith(type: 'series'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilterChip(
                          key: const ValueKey('search_filter_dubbed'),
                          label: const Text('دوبله فارسی'),
                          showCheckmark: false,
                          selected: filters.dubbedOnly,
                          onSelected: (v) => provider.updateFilters(
                            filters.copyWith(dubbedOnly: v),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ActionChip(
                          key: const ValueKey('search_filter_genre'),
                          avatar: const Icon(Icons.category_rounded, size: 15),
                          label: Text(_genreLabel(filters.genre)),
                          onPressed: () => _openGenreSheet(provider),
                        ),
                        const SizedBox(width: 8),
                        ActionChip(
                          key: const ValueKey('search_filter_country'),
                          avatar: const Icon(Icons.public_rounded, size: 15),
                          label: Text(_countryLabel(filters.country)),
                          onPressed: () => _openCountrySheet(provider),
                        ),
                        const SizedBox(width: 8),
                        ActionChip(
                          key: const ValueKey('search_filter_sort'),
                          avatar: const Icon(Icons.sort_rounded, size: 16),
                          label: Text(_sortLabel(filters.sort)),
                          onPressed: () => _openSortSheet(provider),
                        ),
                        const SizedBox(width: 8),
                        ActionChip(
                          key: const ValueKey('search_filter_year'),
                          avatar:
                              const Icon(Icons.calendar_today_rounded, size: 15),
                          label: Text(
                            (filters.minYear != null || filters.maxYear != null)
                                ? '${filters.minYear ?? '...'} - ${filters.maxYear ?? '...'}'
                                : 'سال ساخت',
                          ),
                          onPressed: () => _openYearSheet(provider),
                        ),
                        if (filters.hasActiveFilters) ...[
                          const SizedBox(width: 8),
                          ActionChip(
                            key: const ValueKey('search_filter_clear'),
                            avatar: const Icon(Icons.clear_all_rounded,
                                size: 16, color: AppColors.danger),
                            label: const Text(
                              'پاک کردن فیلترها',
                              style: TextStyle(color: AppColors.danger),
                            ),
                            onPressed: provider.clearFilters,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),

                  // Results body
                  Expanded(
                    child: _buildResultsBody(
                      context,
                      provider,
                      crossAxisCount: crossAxisCount,
                      recentSearches: recentSearches,
                      settings: settings,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildResultsBody(
    BuildContext context,
    SearchProvider provider, {
    required int crossAxisCount,
    required List<String> recentSearches,
    required AppSettingsProvider? settings,
  }) {
    if (provider.isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.accent),
      );
    }

    final isEmptyInput =
        _controller.text.trim().isEmpty && !provider.filters.hasActiveFilters;

    if (provider.results.isEmpty && provider.people.isEmpty) {
      if (isEmptyInput && recentSearches.isNotEmpty) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            Row(
              children: [
                const Text(
                  'جستجوهای اخیر',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkPrimary,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => settings?.clearRecentSearches(),
                  child: const Text(
                    'پاک کردن',
                    style: TextStyle(color: AppColors.inkSecondary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: recentSearches
                  .map(
                    (item) => InputChip(
                      key: ValueKey('recent_search_$item'),
                      label: Text(item),
                      onPressed: () {
                        _controller.text = item;
                        _controller.selection = TextSelection.fromPosition(
                          TextPosition(offset: item.length),
                        );
                        _submitSearch(item);
                      },
                      onDeleted: () => settings?.removeRecentSearch(item),
                      deleteIconColor: AppColors.inkSecondary,
                    ),
                  )
                  .toList(),
            ),
          ],
        );
      }

      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.border),
              ),
              child: const Icon(
                Icons.search_rounded,
                size: 42,
                color: AppColors.inkSecondary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              isEmptyInput
                  ? 'نام فیلم، سریال یا بازیگر را بنویسید'
                  : 'نتیجه‌ای یافت نشد',
              style: const TextStyle(
                fontSize: 15,
                color: AppColors.inkSecondary,
              ),
            ),
          ],
        ),
      );
    }

    return CustomScrollView(
      slivers: [
        if (provider.people.isNotEmpty) ...[
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, 12, 20, 10),
              child: Text(
                'بازیگران و عوامل',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkPrimary,
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 126,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: provider.people.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final actor = provider.people[index];
                  return InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: actor.url != null
                        ? () {
                            _recordRecentIfNonEmpty();
                            context.push(
                              '/person?url=${Uri.encodeComponent(actor.url!)}'
                              '&name=${Uri.encodeComponent(actor.name)}'
                              '&image=${Uri.encodeComponent(actor.imageUrl ?? '')}',
                              extra: actor,
                            );
                          }
                        : null,
                    child: SizedBox(
                      width: 80,
                      child: Column(
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.accent.withValues(alpha: 0.45),
                                width: 1.5,
                              ),
                            ),
                            child: ClipOval(
                              child: (actor.imageUrl != null &&
                                      actor.imageUrl!.isNotEmpty)
                                  ? CachedNetworkImage(
                                      imageUrl: actor.imageUrl!,
                                      fit: BoxFit.cover,
                                      placeholder: (_, _) => Container(
                                        color: AppColors.surfaceElevated,
                                        child: const Icon(
                                          Icons.person_outline,
                                          color: AppColors.inkSecondary,
                                        ),
                                      ),
                                      errorWidget: (_, _, _) => Container(
                                        color: AppColors.surfaceElevated,
                                        child: const Icon(
                                          Icons.person_outline,
                                          color: AppColors.inkSecondary,
                                        ),
                                      ),
                                    )
                                  : Container(
                                      color: AppColors.surfaceElevated,
                                      child: const Icon(
                                        Icons.person_outline,
                                        color: AppColors.inkSecondary,
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            actor.name,
                            maxLines: 2,
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.inkPrimary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
        if (provider.results.isNotEmpty) ...[
          if (provider.people.isNotEmpty)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, 12, 20, 10),
                child: Text(
                  'فیلم‌ها و سریال‌ها',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkPrimary,
                  ),
                ),
              ),
            ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
            sliver: SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                childAspectRatio: 0.56,
                crossAxisSpacing: 12,
                mainAxisSpacing: 16,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final media = provider.results[index];
                  return MovieCard(
                    movie: media,
                    width: double.infinity,
                    showQuickWatchToggle: true,
                    onTap: () {
                      _recordRecentIfNonEmpty();
                      context.push(
                        '/detail?url=${Uri.encodeComponent(media.url)}'
                        '&title=${Uri.encodeComponent(media.title)}'
                        '&id=${media.postId ?? ''}'
                        '&type=${Uri.encodeComponent(media.type)}',
                        extra: media,
                      );
                    },
                  );
                },
                childCount: provider.results.length,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
