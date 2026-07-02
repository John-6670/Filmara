import 'package:filmara/presentation/widgets/details/genres_section.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/detail_provider.dart';

import '../../widgets/details/detail_backdrop.dart';
import '../../widgets/details/detail_info_row.dart';
import '../../widgets/details/detail_action_buttons.dart';
import '../../widgets/details/detail_description.dart';
import '../../widgets/details/detail_cast.dart';
import '../../widgets/details/download_bottom_sheet.dart';

class MovieDetailScreen extends StatefulWidget {
  final String movieUrl;
  final String title;

  const MovieDetailScreen({
    super.key,
    required this.movieUrl,
    required this.title,
  });

  @override
  State<MovieDetailScreen> createState() => _MovieDetailScreenState();
}

class _MovieDetailScreenState extends State<MovieDetailScreen> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DetailProvider>()
          .loadDetails(widget.movieUrl);
    });
  }

  void _showDownloadDialog() {
    final detail = context.read<DetailProvider>().detail;

    if (detail == null) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(20),
        ),
      ),
      builder: (context) => DownloadBottomSheet(
        detail: detail,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<DetailProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (provider.error != null) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.wifi_off_rounded,
                      size: 64,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      provider.error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 16),
                    ),
                    const SizedBox(height: 12),
                    Directionality(
                      textDirection: TextDirection.rtl,
                      child: Text(
                        'اتصال اینترنت خود را بررسی کنید. در صورت روشن بودن فیلترشکن، آن را خاموش کرده و دوباره تلاش کنید.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: () {
                        provider.loadDetails(widget.movieUrl);
                      },
                      icon: const Icon(Icons.refresh),
                      label: const Text('تلاش مجدد'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        if (provider.detail == null) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        final media = provider.detail!;

        return Scaffold(
          body: CustomScrollView(
            slivers: [
              DetailBackdrop(movie: media),

              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      DetailInfoRow(movie: media),

                      const SizedBox(height: 24),

                      DetailActionButtons(
                        onPlayPressed: () {
                          ScaffoldMessenger.of(context)
                              .showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Player is mock for now',
                              ),
                            ),
                          );
                        },
                        onDownloadPressed: _showDownloadDialog,
                      ),

                      const SizedBox(height: 28),

                      Directionality(
                        textDirection: TextDirection.rtl,
                        child: GenresSection(
                          genres: media.genres,
                        ),
                      ),

                      const SizedBox(height: 28),

                      DetailDescription(
                        synopsis: media.synopsis,
                      ),

                      const SizedBox(height: 28),

                      DetailCast(
                        cast: media.cast,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}