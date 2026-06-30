import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../data/repositories/media_repository.dart';
import '../../../data/repositories/media_repository_impl.dart';
import '../../../data/models/media.dart';
import '../../widgets/home/movie_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final MediaRepository repository;
  List<Media> newestMovies = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    repository = MediaRepositoryImpl();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => isLoading = true);
    final movies = await repository.getNewestMedia();
    setState(() {
      newestMovies = movies;
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Filmara'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () => context.push('/search'),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Newest movies',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
              ),
              SizedBox(
                height: 310,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: newestMovies.length,
                  itemBuilder: (context, index) {
                    final movie = newestMovies[index];
                    return MovieCard(
                      movie: movie,
                      onTap: () => context.push(
                        '/detail?url=${Uri.encodeComponent(movie.url)}&title=${Uri.encodeComponent(movie.title)}',
                      ),
                    );
                  },
                ),
              ),
              SizedBox(
                height: 330,
              ),
              Row(
                children: [
                  SizedBox(width: 330),
                  FloatingActionButton(
                    onPressed: () {context.pushNamed('search');},
                    child: const Icon(Icons.search),
                  )
                ],
              )
            ],
          ),
        ),
      ),
    );
  }
}