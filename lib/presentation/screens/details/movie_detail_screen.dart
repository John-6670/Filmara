import 'package:filmara/data/models/media/media.dart';
import 'package:filmara/data/models/media/media_detail.dart';
import 'package:filmara/data/models/media/series_detail.dart';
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
import '../../widgets/details/series_episodes_section.dart';

class MovieDetailScreen extends StatefulWidget {
  final String movieUrl;
  final String title;
  final int? postId;
  final String? type;
  final Media? seedMedia;

  const MovieDetailScreen({
    super.key,
    required this.movieUrl,
    required this.title,
    this.postId,
    this.type,
    this.seedMedia,
  });

  @override
  State<MovieDetailScreen> createState() => _MovieDetailScreenState();
}

class _MovieDetailScreenState extends State<MovieDetailScreen> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DetailProvider>().loadDetails(
            widget.movieUrl,
            postId: widget.postId,
            type: widget.type,
            seedMedia: widget.seedMedia,
          );
    });
  }

  void _showDownloadDialog(bool isDownload) {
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
        isDownload: isDownload,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<DetailProvider>(
      builder: (context, provider, child) {
        final isLoading = provider.isLoading;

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
                        provider.loadDetails(
                          widget.movieUrl,
                          postId: widget.postId,
                          type: widget.type,
                          seedMedia: widget.seedMedia,
                        );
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

        if (provider.detail == null && !isLoading) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        var media = MediaDetail(title: 'nothing', url: '/nothing');
        try {
          media = provider.detail!;
        } catch (e) {
          debugPrint('media not loaded yet');
        }
        return Scaffold(
          body: CustomScrollView(
            slivers: [
              DetailBackdrop(movie: media, isLoading: isLoading),

              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      DetailInfoRow(movie: media, isLoading: isLoading),

                      const SizedBox(height: 24),

                      DetailActionButtons(
                        media: media,
                        isLoading: isLoading,
                        onPlayPressed: () => _showDownloadDialog(false),
                        onDownloadPressed: () => _showDownloadDialog(true),
                      ),

                      if (!isLoading && media is SeriesDetail) ...[
                        const SizedBox(height: 24),
                        SeriesEpisodesSection(series: media),
                      ],

                      const SizedBox(height: 28),

                      Directionality(
                        textDirection: TextDirection.rtl,
                        child: GenresSection(
                          genres: media.genres,
                          isLoading: isLoading,
                        ),
                      ),

                      const SizedBox(height: 28),

                      DetailDescription(
                        synopsis: media.synopsis,
                        isLoading: isLoading,
                      ),

                      const SizedBox(height: 28),

                      DetailCast(
                        cast: media.cast,
                        isLoading: isLoading,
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