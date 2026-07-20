import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

class PosterSkeleton extends StatelessWidget {
  final double? width;
  final double? height;
  final double borderRadius;

  const PosterSkeleton({
    super.key,
    this.width,
    this.height = 180,
    this.borderRadius = 12,
  });

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Colors.grey[850]!,
      highlightColor: Colors.grey[700]!,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: Colors.grey[900],
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
    );
  }
}

class TextSkeleton extends StatelessWidget {
  final double width;
  final double height;
  final double borderRadius;

  const TextSkeleton({
    super.key,
    this.width = double.infinity,
    this.height = 16,
    this.borderRadius = 4,
  });

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Colors.grey[850]!,
      highlightColor: Colors.grey[700]!,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: Colors.grey[900],
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
    );
  }
}

class MovieCardSkeleton extends StatelessWidget {
  const MovieCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 140,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PosterSkeleton(width: 140, height: 200),
          const SizedBox(height: 8),
          TextSkeleton(width: 110, height: 14),
          const SizedBox(height: 6),
          TextSkeleton(width: 70, height: 12),
        ],
      ),
    );
  }
}