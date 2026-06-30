import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../data/models/media/media_detail.dart';

class DetailBackdrop extends StatelessWidget {
  final MediaDetail movie;

  const DetailBackdrop({super.key, required this.movie});

  @override
  Widget build(BuildContext context) {
    return SliverAppBar(
      expandedHeight: 320,
      pinned: true,
      flexibleSpace: FlexibleSpaceBar(
        title: Text(movie.title, style: const TextStyle(fontWeight: FontWeight.bold)),
        background: movie.backdropUrl != null
            ? CachedNetworkImage(
          imageUrl: movie.backdropUrl!,
          fit: BoxFit.cover,
          placeholder: (_, __) => Container(color: Colors.grey[900]),
        )
            : Container(color: Colors.grey[900]),
      ),
    );
  }
}