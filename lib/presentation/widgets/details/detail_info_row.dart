import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../../data/models/media/media_detail.dart';
import '../../../../data/models/media/series_detail.dart';

class DetailInfoRow extends StatelessWidget {
  final MediaDetail movie;

  const DetailInfoRow({
    super.key,
    required this.movie,
  });

  @override
  Widget build(BuildContext context) {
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
                    _MetaBadge(
                      icon: Icons.public,
                      text: movie.country!,
                    ),

                  if (movie.rating != null)
                    _MetaBadge(
                      icon: Icons.star_rounded,
                      text: movie.rating!,
                    ),

                  if (movie.time != null)
                    _MetaBadge(
                      icon: Icons.schedule_rounded,
                      text: '${movie.time} min',
                    ),

                  if (movie.doubled == true)
                    const _MetaBadge(
                      icon: Icons.mic,
                      text: 'Dubbed',
                    ),

                  if (movie.subtitle == true)
                    const _MetaBadge(
                      icon: Icons.subtitles,
                      text: 'Subtitle',
                    ),
                ],
              ),

              // const SizedBox(height: 20),

              // if (movie.genres.isNotEmpty)
              //   Wrap(
              //     spacing: 8,
              //     runSpacing: 8,
              //     children: movie.genres.map((genre) {
              //       return Container(
              //         padding: const EdgeInsets.symmetric(
              //           horizontal: 14,
              //           vertical: 7,
              //         ),
              //         decoration: BoxDecoration(
              //           color: Colors.white.withOpacity(0.08),
              //           borderRadius: BorderRadius.circular(20),
              //           border: Border.all(
              //             color: Colors.white12,
              //           ),
              //         ),
              //         child: Text(
              //           genre,
              //           style: const TextStyle(
              //             fontSize: 13,
              //           ),
              //         ),
              //       );
              //     }).toList(),
              //   ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MetaBadge extends StatelessWidget {
  final IconData icon;
  final String text;

  const _MetaBadge({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 9,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(50),
        border: Border.all(
          color: Colors.white12,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 17,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}