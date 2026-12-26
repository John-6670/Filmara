import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../providers/search_provider.dart';
import '../../widgets/home/movie_card.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();

  void _search(String query) {
    context.read<SearchProvider>()
        .search(query);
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
      body: Consumer<SearchProvider>(
        builder: (context, provider, child) {

          if (provider.isLoading) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (provider.results.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment:
                MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.search,
                    size: 80,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'جستجو کنید...',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            );
          }

          return GridView.builder(
            padding: const EdgeInsets.all(12),
            gridDelegate:
            const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.58,
              crossAxisSpacing: 14,
              mainAxisSpacing: 16,
            ),
            itemCount: provider.results.length,
            itemBuilder: (context, index) {
              final media = provider.results[index];

              return MovieCard(
                movie: media,
                onTap: () => context.push(
                  '/detail?url=${Uri.encodeComponent(media.url)}'
                      '&title=${Uri.encodeComponent(media.title)}'
                      '&id=${media.postId ?? ''}'
                      '&type=${Uri.encodeComponent(media.type)}',
                  extra: media,
                ),
              );
            },
          );
        },
      ),
    );
  }
}