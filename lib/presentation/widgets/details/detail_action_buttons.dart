import 'package:flutter/material.dart';

class DetailActionButtons extends StatelessWidget {
  final VoidCallback onPlayPressed;
  final VoidCallback onDownloadPressed;

  const DetailActionButtons({
    super.key,
    required this.onPlayPressed,
    required this.onDownloadPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 45,
          child: ElevatedButton.icon(
            onPressed: onDownloadPressed,
            icon: const Icon(
              Icons.download,
              size: 20,
            ),
            label: const Text(
              'دانلود',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Theme.of(context).colorScheme.onPrimary,
              shape: RoundedRectangleBorder(
                borderRadius:
                BorderRadius.circular(30),
              ),
            ),
          ),
        ),

        const SizedBox(height: 14),

        SizedBox(
          width: double.infinity,
          height: 45,
          child: OutlinedButton.icon(
            onPressed: onPlayPressed,
            icon: const Icon(
              Icons.play_arrow,
              size: 20,
            ),
            label: const Text(
              'پخش',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.onSurface,
              side: BorderSide(
                color: Theme.of(context).colorScheme.outline,
              ),
              shape: RoundedRectangleBorder(
                borderRadius:
                BorderRadius.circular(30),
              ),
            ),
          ),
        ),
      ],
    );
  }
}