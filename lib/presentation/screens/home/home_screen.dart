import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../providers/home_provider.dart';
import '../../widgets/home/movie_card.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/skeletons.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<HomeProvider>().loadHome();
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      appBar: AppBar(
        title: const Text('فیلم آرا'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () => context.push('/search'),
          ),
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: () => context.push('/profile'),
            tooltip: 'پروفایل',
          ),
        ],
      ),
      body: Consumer<HomeProvider>(
        builder: (context, provider, child) {

          if (provider.isLoading) {
            return SingleChildScrollView(
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: TextSkeleton(width: 160, height: 28),
                    ),
                    SizedBox(
                      height: (screenHeight * 0.32).clamp(260.0, 330.0),
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: 6,
                        itemBuilder: (_, __) => const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 8),
                          child: MovieCardSkeleton(),
                        ),
                      ),
                    ),
                    ...List.generate(3, (index) => _buildSectionSkeleton(screenHeight)),
                  ],
                ),
              ),
            );
          }

          if (provider.error != null) {
            if (provider.isFromCache) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                AppSnackBar.showWarning(context, provider.error!);
              });
            } else {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.wifi_off_rounded,
                        size: 64,
                        color: Theme
                            .of(context)
                            .colorScheme
                            .error,
                      ),

                      const SizedBox(height: 16),

                      Text(
                        provider.error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 16),
                      ),
                      const Text(
                          'اتصال اینترنت خود را بررسی کنید. در صورت روشن بودن فیلترشکن، آن را خاموش کرده و دوباره تلاش کنید.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 14)
                      ),

                      const SizedBox(height: 24),

                      FilledButton.icon(
                        onPressed: () {
                          provider.loadHome();
                        },
                        icon: const Icon(Icons.refresh),
                        label: const Text('تلاش مجدد'),
                      ),
                    ],
                  ),
                ),
              );
            }
          }

          if (provider.homeData == null) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final home = provider.homeData!;

          return RefreshIndicator(
            onRefresh: provider.refresh,
            child: SingleChildScrollView(
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'پیشنهاد ویژه',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  SizedBox(
                    height: (screenHeight * 0.32).clamp(260.0, 330.0),
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      itemCount: home.featured.length,
                      itemBuilder: (context, index) {
                        final media = home.featured[index];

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
                    ),
                  ),

                  const SizedBox(height: 24),

                  ...home.sections.map(
                        (section) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          child: Text(
                            section.title,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),

                        SizedBox(
                          height: (screenHeight * 0.32).clamp(260.0, 330.0),
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                            ),
                            itemCount: section.items.length,
                            itemBuilder: (context, index) {
                              final media = section.items[index];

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
                          ),
                        ),

                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          )
          );
        },
      ),
    );
  }

  Widget _buildSectionSkeleton(double screenHeight) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: TextSkeleton(width: 180, height: 26),
        ),
        SizedBox(
          height: (screenHeight * 0.32).clamp(260.0, 330.0),
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: 8,
            itemBuilder: (_, __) => const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: MovieCardSkeleton(),
            ),
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}