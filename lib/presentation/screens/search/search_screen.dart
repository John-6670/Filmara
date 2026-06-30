import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../data/repositories/movie_repository_impl.dart';
import '../../../data/models/movie.dart';
import '../../widgets/home/movie_card.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  List<Movie> results = [];
  bool isLoading = false;

  final repo = MovieRepositoryImpl();

  void _search(String query) async {
    if (query.isEmpty) {
      setState(() => results = []);
      return;
    }
    setState(() => isLoading = true);
    final data = await repo.searchMovies(query);
    setState(() {
      results = data;
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'جستجو فیلم یا سریال...',
            border: InputBorder.none,
          ),
          onChanged: _search,
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : results.isEmpty
          ? const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search, size: 80, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'جستجو کنید...',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
          ],
        ),
      )
          : GridView.builder(
        padding: const EdgeInsets.all(12),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.6,
          crossAxisSpacing: 14,
          mainAxisSpacing: 16,
        ),
        itemCount: results.length,
        itemBuilder: (context, index) {
          final movie = results[index];
          return MovieCard(
            movie: movie,
            onTap: () => context.push(
              '/detail?url=${Uri.encodeComponent(movie.url)}&title=${Uri.encodeComponent(movie.title)}',
            ),
          );
        },
      ),
    );
  }
}