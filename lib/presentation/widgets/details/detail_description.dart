import 'package:flutter/material.dart';
import '../../../data/models/media/movie_detail.dart';

class DetailDescription extends StatelessWidget {
  final String? synopsis;

  const DetailDescription({super.key, required this.synopsis});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('داستان', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        Text(
          synopsis ?? '',
          style: TextStyle(fontSize: 16, height: 1.7, color: Colors.grey[300]),
        ),
      ],
    );
  }
}