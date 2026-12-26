import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/media/media.dart';
import '../home/movie_card.dart';

class SimilarMediaSection extends StatelessWidget {
  final List<Media> items;
  final String title;

  const SimilarMediaSection({
    super.key,
    required this.items,
    this.title = 'عناوین مشابه',
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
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
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 256,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final media = items[index];
                return MovieCard(
                  movie: media,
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
          ),
        ],
      ),
    );
  }
}
