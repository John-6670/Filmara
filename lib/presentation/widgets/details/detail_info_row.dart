import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../data/models/media/media_detail.dart';
import '../../../../data/models/media/series_detail.dart';
import '../skeletons.dart';
import 'meta_badge.dart';

class DetailInfoRow extends StatelessWidget {
  final MediaDetail movie;
  final bool isLoading;

  const DetailInfoRow({
    super.key,
    required this.movie,
    this.isLoading = true,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PosterSkeleton(width: 132, height: 196, borderRadius: 16),
          SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextSkeleton(height: 28, width: 220),
                SizedBox(height: 10),
                TextSkeleton(height: 16, width: 150),
                SizedBox(height: 18),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    TextSkeleton(width: 72, height: 30, borderRadius: 999),
                    TextSkeleton(width: 72, height: 30, borderRadius: 999),
                    TextSkeleton(width: 84, height: 30, borderRadius: 999),
                  ],
                ),
              ],
            ),
          ),
        ],
      );
    }

    final subtitleParts = <String>[
      if (movie.year != null && movie.year!.isNotEmpty) movie.year!,
      if (movie is SeriesDetail) ...[
        if ((movie as SeriesDetail).seasons != null)
          '${(movie as SeriesDetail).seasons} فصل',
        if ((movie as SeriesDetail).episodes != null)
          '${(movie as SeriesDetail).episodes} قسمت',
      ] else
        'فیلم',
    ];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                blurRadius: 20,
                offset: const Offset(0, 10),
                color: Colors.black.withValues(alpha: 0.55),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: CachedNetworkImage(
            imageUrl: movie.posterUrl ?? '',
            width: 132,
            height: 196,
            fit: BoxFit.cover,
            placeholder: (_, _) => Container(
              width: 132,
              height: 196,
              color: AppColors.surface,
            ),
            errorWidget: (_, _, _) => Container(
              width: 132,
              height: 196,
              color: AppColors.surface,
              child: const Icon(
                Icons.movie_outlined,
                color: AppColors.inkSecondary,
                size: 36,
              ),
            ),
          ),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                movie.title,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  height: 1.15,
                  color: AppColors.inkPrimary,
                ),
              ),
              if (movie.titleFa != null &&
                  movie.titleFa!.trim().isNotEmpty) ...[
                const SizedBox(height: 5),
                Text(
                  movie.titleFa!,
                  textDirection: TextDirection.rtl,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.inkSecondary,
                  ),
                ),
              ],
              if (subtitleParts.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  subtitleParts.join(' • '),
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.inkSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (movie.rating != null && movie.rating!.isNotEmpty)
                    MetaBadge(
                      icon: Icons.star_rounded,
                      text: movie.rating!,
                      iconColor: AppColors.accent,
                      highlight: true,
                    ),
                  if (movie.time != null && movie.time! > 0)
                    MetaBadge(
                      icon: Icons.schedule_rounded,
                      text: '${movie.time} دقیقه',
                    ),
                  if (movie.country != null && movie.country!.isNotEmpty)
                    MetaBadge(
                      icon: Icons.public_rounded,
                      text: movie.country!,
                    ),
                  if (movie.doubled == true)
                    const MetaBadge(
                      icon: Icons.mic_rounded,
                      text: 'دوبله',
                      iconColor: AppColors.accent,
                    ),
                  if (movie.subtitle == true)
                    const MetaBadge(
                      icon: Icons.subtitles_rounded,
                      text: 'زیرنویس',
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
