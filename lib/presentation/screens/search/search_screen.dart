import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/f2m_taxonomy.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/app_settings_provider.dart';
import '../../../providers/search_provider.dart';
import '../../widgets/home/movie_card.dart';
import '../../widgets/navigation/main_shell.dart';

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
    final selected = await _openOptionSheet(
      title: 'مرتب‌سازی نتایج',
      options: const [
        (slug: '', label: 'مرتبط‌ترین'),
        (slug: 'rating:desc', label: 'بالاترین امتیاز'),
        (slug: 'modified_at:desc', label: 'جدیدترین'),
        (slug: 'year:desc', label: 'جدیدترین سال ساخت'),
      ],
      current: provider.filters.sort,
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
    final isDesktop =
        MediaQuery.of(context).size.width >= MainShell.desktopBreakpoint;

    if (isDesktop) {
      return showDialog<String?>(
        context: context,
        builder: (dialogContext) => Directionality(
          textDirection: TextDirection.rtl,
          child: Dialog(
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: AppColors.border),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420, maxHeight: 520),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.inkPrimary,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.close_rounded,
                            color: AppColors.inkSecondary,
                            size: 20,
                          ),
                          onPressed: () => Navigator.pop(dialogContext),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, color: AppColors.border),
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      padding: const EdgeInsets.all(12),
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
                          onTap: () => Navigator.pop(dialogContext, entry.slug),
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

  Widget _buildSearchInputField() {
    return Container(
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
    );
  }

  Widget _buildDesktopFilterTile({
    required Key key,
    required IconData icon,
    required String label,
    required String value,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return Material(
      key: key,
      color: isActive ? AppColors.accentSoft : AppColors.surfaceElevated,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isActive
                  ? AppColors.accent.withValues(alpha: 0.5)
                  : AppColors.border,
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 18,
                color: isActive ? AppColors.accent : AppColors.inkSecondary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color:
                            isActive ? AppColors.accent : AppColors.inkPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_left_rounded,
                size: 18,
                color: AppColors.inkSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth >= MainShell.desktopBreakpoint;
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

              if (isDesktop) {
                return Column(
                  children: [
                    // Desktop Top Bar
                    Container(
                      padding: const EdgeInsets.fromLTRB(24, 14, 24, 14),
                      decoration: const BoxDecoration(
                        color: AppColors.canvas,
                        border: Border(
                          bottom: BorderSide(color: AppColors.border),
                        ),
                      ),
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
                          const SizedBox(width: 14),
                          const Text(
                            'جستجو',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: AppColors.inkPrimary,
                            ),
                          ),
                          const SizedBox(width: 24),
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxWidth: 620),
                                child: _buildSearchInputField(),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Desktop Two-Pane Body
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Filter Sidebar (right side in RTL)
                          Container(
                            width: 264,
                            decoration: const BoxDecoration(
                              color: AppColors.surface,
                              border: Border(
                                left: BorderSide(color: AppColors.border),
                              ),
                            ),
                            child: ListView(
                              padding: const EdgeInsets.all(16),
                              children: [
                                Row(
                                  children: [
                                    const Text(
                                      'فیلترها',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.inkPrimary,
                                      ),
                                    ),
                                    const Spacer(),
                                    if (filters.hasActiveFilters)
                                      TextButton.icon(
                                        key: const ValueKey(
                                          'search_filter_clear',
                                        ),
                                        onPressed: provider.clearFilters,
                                        style: TextButton.styleFrom(
                                          visualDensity: VisualDensity.compact,
                                          foregroundColor: AppColors.danger,
                                        ),
                                        icon: const Icon(
                                          Icons.clear_all_rounded,
                                          size: 16,
                                        ),
                                        label: const Text(
                                          'پاک کردن',
                                          style: TextStyle(fontSize: 12),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                const Text(
                                  'نوع محتوا',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.inkSecondary,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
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
                                    ChoiceChip(
                                      key:
                                          const ValueKey('search_filter_movie'),
                                      label: const Text('فیلم'),
                                      showCheckmark: false,
                                      selected: filters.type == 'post',
                                      onSelected: (_) => provider.updateFilters(
                                        filters.copyWith(type: 'post'),
                                      ),
                                    ),
                                    ChoiceChip(
                                      key: const ValueKey(
                                        'search_filter_series',
                                      ),
                                      label: const Text('سریال'),
                                      showCheckmark: false,
                                      selected: filters.type == 'series',
                                      onSelected: (_) => provider.updateFilters(
                                        filters.copyWith(type: 'series'),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                const Text(
                                  'زبان و صوت',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.inkSecondary,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: FilterChip(
                                    key: const ValueKey('search_filter_dubbed'),
                                    label: const Text('دوبله فارسی'),
                                    showCheckmark: false,
                                    selected: filters.dubbedOnly,
                                    onSelected: (v) => provider.updateFilters(
                                      filters.copyWith(dubbedOnly: v),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 20),
                                const Text(
                                  'جزئیات و مرتب‌سازی',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.inkSecondary,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                _buildDesktopFilterTile(
                                  key: const ValueKey('search_filter_genre'),
                                  icon: Icons.category_rounded,
                                  label: 'ژانر',
                                  value: _genreLabel(filters.genre),
                                  isActive: filters.genre != null,
                                  onTap: () => _openGenreSheet(provider),
                                ),
                                const SizedBox(height: 10),
                                _buildDesktopFilterTile(
                                  key: const ValueKey('search_filter_country'),
                                  icon: Icons.public_rounded,
                                  label: 'کشور سازنده',
                                  value: _countryLabel(filters.country),
                                  isActive: filters.country != null,
                                  onTap: () => _openCountrySheet(provider),
                                ),
                                const SizedBox(height: 10),
                                _buildDesktopFilterTile(
                                  key: const ValueKey('search_filter_sort'),
                                  icon: Icons.sort_rounded,
                                  label: 'مرتب‌سازی',
                                  value: _sortLabel(filters.sort),
                                  isActive: filters.sort != null,
                                  onTap: () => _openSortSheet(provider),
                                ),
                                const SizedBox(height: 10),
                                _buildDesktopFilterTile(
                                  key: const ValueKey('search_filter_year'),
                                  icon: Icons.calendar_today_rounded,
                                  label: 'سال ساخت',
                                  value: (filters.minYear != null ||
                                          filters.maxYear != null)
                                      ? '${filters.minYear ?? '...'} - ${filters.maxYear ?? '...'}'
                                      : 'همه سال‌ها',
                                  isActive: filters.minYear != null ||
                                      filters.maxYear != null,
                                  onTap: () => _openYearSheet(provider),
                                ),
                              ],
                            ),
                          ),

                          // Results Pane
                          Expanded(
                            child: _buildResultsBody(
                              context,
                              provider,
                              crossAxisCount: crossAxisCount,
                              isDesktop: true,
                              recentSearches: recentSearches,
                              settings: settings,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              }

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
                          child: _buildSearchInputField(),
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
                      isDesktop: false,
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
    required bool isDesktop,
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
            padding: isDesktop
                ? const EdgeInsets.fromLTRB(28, 12, 28, 32)
                : const EdgeInsets.fromLTRB(20, 4, 20, 28),
            sliver: SliverGrid(
              gridDelegate: isDesktop
                  ? const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 192,
                      childAspectRatio: 0.58,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 18,
                    )
                  : SliverGridDelegateWithFixedCrossAxisCount(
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
