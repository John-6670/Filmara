import 'package:flutter/material.dart';

import '../skeletons.dart';

class DetailDescription extends StatelessWidget {
  final String? synopsis;
  final bool isLoading;

  const DetailDescription({
    super.key,
    required this.synopsis,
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
            const TextSkeleton(width: 100, height: 26),
            const SizedBox(height: 16),
            Column(
              children: List.generate(5, (i) =>
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: TextSkeleton(height: 16),
                  )
              ),
            ),
          ],
        ),
      );
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Column(
        crossAxisAlignment:
        CrossAxisAlignment.start,
        children: [
          const Text(
            'داستان',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 16),

          Text(
            synopsis ?? '',
            style: TextStyle(
              fontSize: 16,
              height: 1.9,
              color: Colors.grey.shade300,
            ),
          ),
        ],
      )
    );
  }
}