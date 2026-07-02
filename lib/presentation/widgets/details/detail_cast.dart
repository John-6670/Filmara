import 'package:flutter/material.dart';

import '../../../data/models/media/cast.dart';

class DetailCast extends StatelessWidget {
  final List<Cast> cast;

  const DetailCast({super.key, required this.cast});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (cast.isNotEmpty) ...[
            const Text('بازیگران اصلی',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
          ],
          SizedBox(
            height: 170,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: cast.length,
              itemBuilder: (context, index) {
                final actor = cast[index];

                return Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: SizedBox(
                    width: 90,
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 32,
                          backgroundColor: Colors.grey[700],
                          backgroundImage: actor.imageUrl != null
                              ? NetworkImage(actor.imageUrl!)
                              : null,
                          child: actor.imageUrl == null
                              ? const Icon(Icons.person, size: 32)
                              : null,
                        ),

                        const SizedBox(height: 8),

                        Text(
                          actor.name,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                          ),
                        ),

                        if (actor.role != null) ...[
                          const SizedBox(height: 4),

                          Text(
                            actor.role!,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[400],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          )
        ],
      )
    );
  }
}