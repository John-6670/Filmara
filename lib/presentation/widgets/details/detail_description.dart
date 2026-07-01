import 'package:flutter/material.dart';

class DetailDescription extends StatelessWidget {
  final String? synopsis;

  const DetailDescription({
    super.key,
    required this.synopsis,
  });

  @override
  Widget build(BuildContext context) {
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