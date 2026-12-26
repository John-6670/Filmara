import 'package:cached_network_image/cached_network_image.dart';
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
    context.read<SearchProvider>().search(query);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'جستجو فیلم، سریال یا بازیگر...',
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

          if (provider.results.isEmpty && provider.people.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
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

          return Directionality(
            textDirection: TextDirection.rtl,
            child: CustomScrollView(
              slivers: [
                if (provider.people.isNotEmpty) ...[
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
                      child: Text(
                        'بازیگران و عوامل',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 122,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: provider.people.length,
                        itemBuilder: (context, index) {
                          final actor = provider.people[index];
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: actor.url != null
                                  ? () => context.push(
                                        '/person?url=${Uri.encodeComponent(actor.url!)}'
                                        '&name=${Uri.encodeComponent(actor.name)}'
                                        '&image=${Uri.encodeComponent(actor.imageUrl ?? '')}',
                                        extra: actor,
                                      )
                                  : null,
                              child: SizedBox(
                                width: 82,
                                child: Column(
                                  children: [
                                    ClipOval(
                                      child: SizedBox(
                                        width: 60,
                                        height: 60,
                                        child: (actor.imageUrl != null &&
                                                actor.imageUrl!.isNotEmpty)
                                            ? CachedNetworkImage(
                                                imageUrl: actor.imageUrl!,
                                                fit: BoxFit.cover,
                                                placeholder: (_, _) =>
                                                    Container(
                                                  color: Colors.grey[800],
                                                  child: const Icon(
                                                    Icons.person,
                                                  ),
                                                ),
                                                errorWidget: (_, _, _) =>
                                                    Container(
                                                  color: Colors.grey[700],
                                                  child: const Icon(
                                                    Icons.person,
                                                  ),
                                                ),
                                              )
                                            : Container(
                                                color: Colors.grey[700],
                                                child: const Icon(Icons.person),
                                              ),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      actor.name,
                                      maxLines: 2,
                                      textAlign: TextAlign.center,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ],
                if (provider.results.isNotEmpty) ...[
                  if (provider.people.isNotEmpty)
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
                        child: Text(
                          'فیلم‌ها و سریال‌ها',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  SliverPadding(
                    padding: const EdgeInsets.all(12),
                    sliver: SliverGrid(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        childAspectRatio: 0.58,
                        crossAxisSpacing: 14,
                        mainAxisSpacing: 16,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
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
                        childCount: provider.results.length,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
