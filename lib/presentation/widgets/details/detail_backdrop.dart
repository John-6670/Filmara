import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/theme/app_theme.dart';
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
        expandedHeight: 280,
        pinned: true,
        backgroundColor: AppColors.canvas,
        automaticallyImplyLeading: false,
        toolbarHeight: 62,
        flexibleSpace: FlexibleSpaceBar(
          background: Shimmer.fromColors(
            baseColor: AppColors.surface,
            highlightColor: AppColors.surfaceElevated,
            child: Container(color: AppColors.surface),
          ),
        ),
      );
    }

    final heroImage = (movie.backdropUrl != null && movie.backdropUrl!.isNotEmpty)
        ? movie.backdropUrl!
        : (movie.posterUrl ?? '');

    return SliverAppBar(
      expandedHeight: 290,
      pinned: true,
      backgroundColor: AppColors.canvas,
      surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false,
      toolbarHeight: 62,
      leadingWidth: 68,
      leading: Padding(
        padding: const EdgeInsets.only(left: 16, top: 8, bottom: 8),
        child: ClipOval(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: Material(
              color: AppColors.surface.withValues(alpha: 0.72),
              shape: CircleBorder(
                side: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
              ),
              child: IconButton(
                icon: const Icon(
                  Icons.arrow_back_rounded,
                  color: AppColors.inkPrimary,
                  size: 22,
                ),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ),
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        background: heroImage.isNotEmpty
            ? Stack(
                fit: StackFit.expand,
                children: [
                  CachedNetworkImage(
                    imageUrl: heroImage,
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                    placeholder: (_, _) => Container(color: AppColors.surface),
                    errorWidget: (_, _, _) =>
                        Container(color: AppColors.surface),
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x66080B0E),
                          Colors.transparent,
                          Color(0xBB080B0E),
                          AppColors.canvas,
                        ],
                        stops: [0.0, 0.35, 0.76, 1.0],
                      ),
                    ),
                  ),
                ],
              )
            : Container(color: AppColors.surface),
      ),
    );
  }
}
