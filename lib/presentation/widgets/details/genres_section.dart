import 'package:flutter/material.dart';

import '../skeletons.dart';

class GenresSection extends StatelessWidget {
  final List<String> genres;
  final bool isLoading;

  const GenresSection({
    super.key,
    required this.genres,
    this.isLoading = true
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const TextSkeleton(width: 90, height: 26),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 10,
              children: List.generate(6, (_) => TextSkeleton(width: 75, height: 38)),
            ),
            const SizedBox(height: 28),
          ],
        ),
      );
    }

    if (genres.isEmpty) {
      return const SizedBox.shrink();
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          Text(
            'ژانرها',
            style: Theme.of(context).textTheme.headlineMedium,
          ),

          const SizedBox(height: 16),

          Wrap(
            spacing: 5,
            runSpacing: 10,
            children: genres.map((genre) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Theme.of(context)
                        .colorScheme
                        .outline,
                  ),
                ),
                child: Text(
                  genre,
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface,
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 28),
        ],
      )
    );
  }
}