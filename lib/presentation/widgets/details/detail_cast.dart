import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/media/cast.dart';
import '../skeletons.dart';

class DetailCast extends StatelessWidget {
  final List<Cast> cast;
  final bool isLoading;

  const DetailCast({
    super.key,
    required this.cast,
    this.isLoading = true,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const TextSkeleton(width: 130, height: 22),
            const SizedBox(height: 14),
            SizedBox(
              height: 140,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: 6,
                separatorBuilder: (_, _) => const SizedBox(width: 14),
                itemBuilder: (_, _) => const Column(
                  children: [
                    PosterSkeleton(width: 68, height: 68, borderRadius: 999),
                    SizedBox(height: 8),
                    TextSkeleton(width: 68, height: 12),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (cast.isEmpty) {
      return const SizedBox.shrink();
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'بازیگران و عوامل',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.inkPrimary,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 146,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: cast.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final actor = cast[index];
                final canOpen = actor.url != null && actor.url!.isNotEmpty;

                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: canOpen
                      ? () => context.push(
                            '/person?url=${Uri.encodeComponent(actor.url!)}'
                            '&name=${Uri.encodeComponent(actor.name)}'
                            '&image=${Uri.encodeComponent(actor.imageUrl ?? '')}',
                            extra: actor,
                          )
                      : null,
                  child: SizedBox(
                    width: 86,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        children: [
                          Container(
                            width: 68,
                            height: 68,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: canOpen
                                    ? AppColors.accent.withValues(alpha: 0.4)
                                    : AppColors.border,
                                width: 1.5,
                              ),
                            ),
                            child: ClipOval(
                              child: (actor.imageUrl != null &&
                                      actor.imageUrl!.isNotEmpty)
                                  ? CachedNetworkImage(
                                      imageUrl: actor.imageUrl!,
                                      fit: BoxFit.cover,
                                      placeholder: (_, _) => Container(
                                        color: AppColors.surfaceElevated,
                                        child: const Icon(
                                          Icons.person_outline_rounded,
                                          size: 28,
                                          color: AppColors.inkSecondary,
                                        ),
                                      ),
                                      errorWidget: (_, _, _) => Container(
                                        color: AppColors.surfaceElevated,
                                        child: const Icon(
                                          Icons.person_outline_rounded,
                                          size: 28,
                                          color: AppColors.inkSecondary,
                                        ),
                                      ),
                                    )
                                  : Container(
                                      color: AppColors.surfaceElevated,
                                      child: const Icon(
                                        Icons.person_outline_rounded,
                                        size: 28,
                                        color: AppColors.inkSecondary,
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            actor.name,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 12.5,
                              color: AppColors.inkPrimary,
                              height: 1.2,
                            ),
                          ),
                          if (actor.role != null &&
                              actor.role!.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              actor.role!,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.inkSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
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
