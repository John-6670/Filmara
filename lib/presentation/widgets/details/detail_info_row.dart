import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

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
    this.isLoading = true
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PosterSkeleton(width: 150, height: 220, borderRadius: 20),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextSkeleton(height: 32, width: 240),
                const SizedBox(height: 12),
                TextSkeleton(height: 18, width: 160),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 10,
                  runSpacing: 12,
                  children: List.generate(
                    4, (_) => TextSkeleton(width: 80, height: 34),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    String subtitle = '';
    if (movie.year != null) {
      subtitle += movie.year!;
    }

    if (movie.type == 'series') {
      final series = movie as SeriesDetail;

      if (series.seasons != null) {
        subtitle += subtitle.isEmpty
            ? '${series.seasons} Seasons'
            : ' • ${series.seasons} Seasons';
      }
      if (series.episodes != null) {
        subtitle += ' • ${series.episodes} Episodes';
      }
    } else {
      subtitle += subtitle.isEmpty ? 'Movie' : ' • Movie';
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(
                blurRadius: 20,
                spreadRadius: 2,
                offset: Offset(0, 8),
                color: Colors.black54,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: CachedNetworkImage(
              imageUrl: movie.posterUrl ?? '',
              width: 150,
              height: 220,
              fit: BoxFit.cover,
              placeholder: (_, __) => Container(
                width: 135,
                height: 200,
                color: Colors.grey.shade900,
                child: const Center(
                  child: CircularProgressIndicator(),
                ),
              ),
              errorWidget: (_, __, ___) => Container(
                width: 135,
                height: 200,
                color: Colors.grey.shade900,
                child: const Icon(Icons.movie),
              ),
            ),
          ),
        ),

        const SizedBox(width: 20),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                movie.title,
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey.shade400,
                ),
              ),

              const SizedBox(height: 18),

              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (movie.country != null)
                    MetaBadge(
                      icon: Icons.public,
                      text: movie.country!,
                    ),

                  if (movie.rating != null)
                    MetaBadge(
                      icon: Icons.star_rounded,
                      text: movie.rating!,
                    ),

                  if (movie.time != null)
                    MetaBadge(
                      icon: Icons.schedule_rounded,
                      text: '${movie.time} min',
                    ),

                  if (movie.doubled == true)
                    const MetaBadge(
                      icon: Icons.mic,
                      text: 'Dubbed',
                    ),

                  if (movie.subtitle == true)
                    const MetaBadge(
                      icon: Icons.subtitles,
                      text: 'Subtitle',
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

