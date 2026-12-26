import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../providers/search_provider.dart';
import '../../widgets/home/movie_card.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();

  void _search(String query) {
    context.read<SearchProvider>().search(query);
    setState(() {});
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

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.canvas,
        body: SafeArea(
          child: Column(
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
                                onChanged: _search,
                              ),
                            ),
                            if (_controller.text.isNotEmpty)
                              GestureDetector(
                                onTap: () {
                                  _controller.clear();
                                  _search('');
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

              // Results body
              Expanded(
                child: Consumer<SearchProvider>(
                  builder: (context, provider, child) {
                    if (provider.isLoading) {
                      return const Center(
                        child:
                            CircularProgressIndicator(color: AppColors.accent),
                      );
                    }

                    if (provider.results.isEmpty && provider.people.isEmpty) {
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
                              _controller.text.trim().isEmpty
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
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 20),
                                itemCount: provider.people.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 12),
                                itemBuilder: (context, index) {
                                  final actor = provider.people[index];
                                  return InkWell(
                                    borderRadius: BorderRadius.circular(14),
                                    onTap: actor.url != null
                                        ? () => context.push(
                                              '/person?url=${Uri.encodeComponent(actor.url!)}'
                                              '&name=${Uri.encodeComponent(actor.name)}'
                                              '&image=${Uri.encodeComponent(actor.imageUrl ?? '')}',
                                              extra: actor,
                                            )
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
                                                color: AppColors.accent
                                                    .withValues(alpha: 0.45),
                                                width: 1.5,
                                              ),
                                            ),
                                            child: ClipOval(
                                              child: (actor.imageUrl != null &&
                                                      actor
                                                          .imageUrl!.isNotEmpty)
                                                  ? CachedNetworkImage(
                                                      imageUrl: actor.imageUrl!,
                                                      fit: BoxFit.cover,
                                                      placeholder: (_, _) =>
                                                          Container(
                                                        color: AppColors
                                                            .surfaceElevated,
                                                        child: const Icon(
                                                          Icons.person_outline,
                                                          color: AppColors
                                                              .inkSecondary,
                                                        ),
                                                      ),
                                                      errorWidget: (_, _, _) =>
                                                          Container(
                                                        color: AppColors
                                                            .surfaceElevated,
                                                        child: const Icon(
                                                          Icons.person_outline,
                                                          color: AppColors
                                                              .inkSecondary,
                                                        ),
                                                      ),
                                                    )
                                                  : Container(
                                                      color: AppColors
                                                          .surfaceElevated,
                                                      child: const Icon(
                                                        Icons.person_outline,
                                                        color: AppColors
                                                            .inkSecondary,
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
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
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
                                    onTap: () => context.push(
                                      '/detail?url=${Uri.encodeComponent(media.url)}'
                                      '&title=${Uri.encodeComponent(media.title)}'
                                      '&id=${media.postId ?? ''}'
                                      '&type=${Uri.encodeComponent(media.type)}',
                                      extra: media,
                                    ),
                                  );
                                },
                                childCount: provider.results.length,
                              ),
                            ),
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
