import 'package:flutter/material.dart';
import '../../../../data/models/movie_detail.dart';

class DetailDescription extends StatelessWidget {
  final MovieDetail movie;

  const DetailDescription({super.key, required this.movie});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('داستان', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        Text(
          movie.synopsis ?? '',
          style: TextStyle(fontSize: 16, height: 1.7, color: Colors.grey[300]),
        ),
      ],
    );
  }
}