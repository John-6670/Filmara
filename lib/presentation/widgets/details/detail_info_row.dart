import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../../data/models/media/media_detail.dart';

class DetailInfoRow extends StatelessWidget {
  final MediaDetail movie;

  const DetailInfoRow({super.key, required this.movie});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: CachedNetworkImage(
            imageUrl: movie.posterUrl ?? '',
            width: 120,
            height: 170,
            fit: BoxFit.cover,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              Text(
                movie.title,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(movie.year ?? '', style: const TextStyle(fontSize: 16)),
                  const SizedBox(width: 12),
                  if (movie.rating != null)
                    Row(
                      children: [
                        const Icon(Icons.star, color: Colors.amber, size: 20),
                        Text(' ${movie.rating}', style: const TextStyle(fontSize: 16)),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: movie.genres
                    .map((g) => Chip(
                  label: Text(g),
                  backgroundColor: Colors.grey[800],
                ))
                    .toList(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}