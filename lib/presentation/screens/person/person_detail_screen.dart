import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../data/models/media/person_detail.dart';
import '../../../providers/person_provider.dart';
import '../../widgets/skeletons.dart';

enum _CreditFilter { all, movies, series }

class PersonDetailScreen extends StatefulWidget {
  final String personUrl;
  final String name;
  final String? imageUrl;

  const PersonDetailScreen({
    super.key,
    required this.personUrl,
    required this.name,
    this.imageUrl,
  });

  @override
  State<PersonDetailScreen> createState() => _PersonDetailScreenState();
}

class _PersonDetailScreenState extends State<PersonDetailScreen> {
  _CreditFilter _filter = _CreditFilter.all;
  bool _bioExpanded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.personUrl.isNotEmpty) {
        context.read<PersonProvider>().loadPerson(widget.personUrl);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.name.isNotEmpty ? widget.name : 'صفحه بازیگر',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        body: Consumer<PersonProvider>(
          builder: (context, provider, child) {
            if (provider.isLoading) {
              return _buildSkeleton();
            }

            if (provider.error != null) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        size: 56,
                        color: colorScheme.error,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        provider.error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 16),
                      ),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: () => provider.loadPerson(widget.personUrl),
                        icon: const Icon(Icons.refresh),
                        label: const Text('تلاش مجدد'),
                      ),
                    ],
                  ),
                ),
              );
            }

            final person = provider.person;
            if (person == null) {
              return const Center(child: Text('اطلاعاتی یافت نشد'));
            }

            final movieCount =
                person.credits.where((c) => c.media.type != 'series').length;
            final seriesCount =
                person.credits.where((c) => c.media.type == 'series').length;

            final filteredCredits = person.credits.where((credit) {
              if (_filter == _CreditFilter.movies) {
                return credit.media.type != 'series';
              }
              if (_filter == _CreditFilter.series) {
                return credit.media.type == 'series';
              }
              return true;
            }).toList();

            final photo = person.photoUrl ?? widget.imageUrl;

            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header card
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFF141414),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: colorScheme.outline),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: SizedBox(
                                  width: 100,
                                  height: 135,
                                  child: (photo != null && photo.isNotEmpty)
                                      ? CachedNetworkImage(
                                          imageUrl: photo,
                                          fit: BoxFit.cover,
                                          placeholder: (_, _) => Container(
                                            color: Colors.grey[800],
                                          ),
                                          errorWidget: (_, _, _) => Container(
                                            color: Colors.grey[800],
                                            child: const Icon(
                                              Icons.person,
                                              size: 44,
                                            ),
                                          ),
                                        )
                                      : Container(
                                          color: Colors.grey[800],
                                          child: const Icon(
                                            Icons.person,
                                            size: 44,
                                          ),
                                        ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      person.name,
                                      style: const TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    if (person.englishName != null &&
                                        person.englishName!.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        person.englishName!,
                                        textDirection: TextDirection.ltr,
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: colorScheme.onSurface
                                              .withValues(alpha: 0.7),
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 10),
                                    ...person.facts.map(
                                      (fact) => Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 4),
                                        child: Text(
                                          fact,
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: colorScheme.onSurface
                                                .withValues(alpha: 0.8),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Biography
                        if (person.bio != null && person.bio!.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: const Color(0xFF141414),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: colorScheme.outline),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'زندگی‌نامه',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  person.bio!,
                                  textDirection: TextDirection.ltr,
                                  maxLines: _bioExpanded ? null : 4,
                                  overflow: _bioExpanded
                                      ? TextOverflow.visible
                                      : TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    height: 1.5,
                                    color: colorScheme.onSurface
                                        .withValues(alpha: 0.8),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: TextButton(
                                    onPressed: () => setState(
                                      () => _bioExpanded = !_bioExpanded,
                                    ),
                                    child: Text(
                                      _bioExpanded ? 'بستن' : 'ادامه مطلب',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],

                        const SizedBox(height: 20),

                        // Filmography heading & filters
                        Text(
                          'آثار (${person.credits.length})',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          children: [
                            ChoiceChip(
                              label: Text('همه (${person.credits.length})'),
                              selected: _filter == _CreditFilter.all,
                              onSelected: (_) => setState(
                                () => _filter = _CreditFilter.all,
                              ),
                            ),
                            ChoiceChip(
                              label: Text('فیلم‌ها ($movieCount)'),
                              selected: _filter == _CreditFilter.movies,
                              onSelected: (_) => setState(
                                () => _filter = _CreditFilter.movies,
                              ),
                            ),
                            ChoiceChip(
                              label: Text('سریال‌ها ($seriesCount)'),
                              selected: _filter == _CreditFilter.series,
                              onSelected: (_) => setState(
                                () => _filter = _CreditFilter.series,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),

                if (filteredCredits.isEmpty)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: Text('اثری یافت نشد')),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    sliver: SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount:
                            (MediaQuery.of(context).size.width / 150)
                                .floor()
                                .clamp(2, 5),
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 14,
                        childAspectRatio: 0.56,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) => _CreditCard(
                          credit: filteredCredits[index],
                        ),
                        childCount: filteredCredits.length,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildSkeleton() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PosterSkeleton(width: 100, height: 135, borderRadius: 12),
            SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextSkeleton(width: 160, height: 26),
                  SizedBox(height: 10),
                  TextSkeleton(width: 120, height: 16),
                  SizedBox(height: 10),
                  TextSkeleton(width: 180, height: 14),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        const TextSkeleton(width: 120, height: 22),
        const SizedBox(height: 14),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 14,
            childAspectRatio: 0.62,
          ),
          itemCount: 4,
          itemBuilder: (_, _) => const MovieCardSkeleton(),
        ),
      ],
    );
  }
}

class _CreditCard extends StatelessWidget {
  final PersonCredit credit;

  const _CreditCard({required this.credit});

  @override
  Widget build(BuildContext context) {
    final media = credit.media;
    final colorScheme = Theme.of(context).colorScheme;

    return GestureDetector(
      onTap: () => context.push(
        '/detail?url=${Uri.encodeComponent(media.url)}'
        '&title=${Uri.encodeComponent(media.title)}'
        '&id=${media.postId ?? ''}'
        '&type=${Uri.encodeComponent(media.type)}',
        extra: media,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1A1A1A),
          borderRadius: BorderRadius.circular(14),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  (media.posterUrl != null && media.posterUrl!.isNotEmpty)
                      ? CachedNetworkImage(
                          imageUrl: media.posterUrl!,
                          fit: BoxFit.cover,
                          placeholder: (_, _) =>
                              Container(color: Colors.grey[800]),
                          errorWidget: (_, _, _) => Container(
                            color: Colors.grey[800],
                            child: Icon(
                              media.type == 'series' ? Icons.tv : Icons.movie,
                              size: 40,
                            ),
                          ),
                        )
                      : Container(
                          color: Colors.grey[800],
                          child: Icon(
                            media.type == 'series' ? Icons.tv : Icons.movie,
                            size: 40,
                          ),
                        ),
                  if (media.rating != null)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.8),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.star,
                              color: Colors.amber,
                              size: 12,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              media.rating!,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (media.year != null)
                    Positioned(
                      bottom: 6,
                      left: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.75),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          media.year!,
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
              child: Column(
                children: [
                  Text(
                    media.title,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (credit.role != null && credit.role!.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      credit.role!,
                      maxLines: 1,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: colorScheme.primary.withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
