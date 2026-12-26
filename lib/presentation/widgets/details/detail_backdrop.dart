import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../../data/models/media/media_detail.dart';

class DetailBackdrop extends StatelessWidget {
  final MediaDetail movie;
  final bool isLoading;

  const DetailBackdrop({
    super.key,
    required this.movie,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return SliverAppBar(
        expandedHeight: 250,
        pinned: true,
        automaticallyImplyLeading: false,
        toolbarHeight: 60,
        leading: const SizedBox(), // or back button
        flexibleSpace: FlexibleSpaceBar(
          background: Shimmer.fromColors(
            baseColor: Colors.grey[850]!,
            highlightColor: Colors.grey[700]!,
            child: Container(color: Colors.grey[900]),
          ),
        ),
      );
    }

    return SliverAppBar(
      expandedHeight: 250,
      pinned: true,
      automaticallyImplyLeading: false,
      toolbarHeight: 60,

      leading: Container(
        margin: const EdgeInsets.only(left: 12, top: 12),
        decoration: BoxDecoration(
          color: Color(0xAA091A1D),
          shape: BoxShape.circle,
        ),
        child: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 26),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),

      flexibleSpace: FlexibleSpaceBar(
        title: Text(
          movie.title,
          style: const TextStyle(fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
        background: movie.backdropUrl != null
            ? Stack(
          fit: StackFit.expand,
          children: [
            // The backdrop image
            CachedNetworkImage(
              imageUrl: movie.backdropUrl!,
              fit: BoxFit.cover,
              placeholder: (_, _) => Container(color: Colors.grey[900]),
              errorWidget: (_, _, _) => Container(color: Colors.grey[900]),
            ),

            // Fade gradient at the bottom
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.transparent,
                    Color(0xCC000000),
                  ],
                  stops: [0.0, 0.3, 1.0],
                ),
              ),
            ),
          ],
        )
            : Container(color: Colors.grey[900]),
      ),
    );
  }
}