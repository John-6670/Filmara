import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../skeletons.dart';

class DetailDescription extends StatelessWidget {
  final String? synopsis;
  final bool isLoading;

  const DetailDescription({
    super.key,
    required this.synopsis,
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
            const TextSkeleton(width: 80, height: 22),
            const SizedBox(height: 12),
            ...List.generate(
              4,
              (_) => const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: TextSkeleton(height: 15),
              ),
            ),
          ],
        ),
      );
    }

    if (synopsis == null || synopsis!.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'داستان',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.inkPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            synopsis!,
            style: const TextStyle(
              fontSize: 14.5,
              height: 1.85,
              color: AppColors.inkSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
