import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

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
            const TextSkeleton(width: 130, height: 26),
            const SizedBox(height: 16),
            SizedBox(
              height: 170,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: 6,
                itemBuilder: (_, _) => const Padding(
                  padding: EdgeInsets.only(right: 16),
                  child: Column(
                    children: [
                      CircleAvatar(radius: 42, backgroundColor: Colors.grey),
                      SizedBox(height: 8),
                      TextSkeleton(width: 70, height: 14),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (cast.isNotEmpty) ...[
            const Text(
              'بازیگران و عوامل',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
          ],
          SizedBox(
            height: 170,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: cast.length,
              itemBuilder: (context, index) {
                final actor = cast[index];
                final canOpen = actor.url != null && actor.url!.isNotEmpty;

                return Padding(
                  padding: const EdgeInsets.only(left: 14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: canOpen
                        ? () => context.push(
                              '/person?url=${Uri.encodeComponent(actor.url!)}'
                              '&name=${Uri.encodeComponent(actor.name)}'
                              '&image=${Uri.encodeComponent(actor.imageUrl ?? '')}',
                              extra: actor,
                            )
                        : null,
                    child: SizedBox(
                      width: 92,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 4,
                        ),
                        child: Column(
                          children: [
                            ClipOval(
                              child: SizedBox(
                                width: 64,
                                height: 64,
                                child: (actor.imageUrl != null &&
                                        actor.imageUrl!.isNotEmpty)
                                    ? CachedNetworkImage(
                                        imageUrl: actor.imageUrl!,
                                        fit: BoxFit.cover,
                                        placeholder: (_, _) => Container(
                                          color: Colors.grey[800],
                                          child: const Icon(
                                            Icons.person,
                                            size: 30,
                                          ),
                                        ),
                                        errorWidget: (_, _, _) => Container(
                                          color: Colors.grey[700],
                                          child: const Icon(
                                            Icons.person,
                                            size: 30,
                                          ),
                                        ),
                                      )
                                    : Container(
                                        color: Colors.grey[700],
                                        child: const Icon(
                                          Icons.person,
                                          size: 30,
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
                                fontSize: 13,
                              ),
                            ),
                            if (actor.role != null &&
                                actor.role!.isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(
                                actor.role!,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey[400],
                                ),
                              ),
                            ],
                          ],
                        ),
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
