import 'package:flutter/material.dart';

class MovieDetailScreen extends StatelessWidget {
  final String movieUrl;
  final String title;

  const MovieDetailScreen({
    super.key,
    required this.movieUrl,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Text('Detail Screen\nURL: $movieUrl'),
      ),
    );
  }
}