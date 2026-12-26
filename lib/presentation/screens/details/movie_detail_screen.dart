import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/media/media.dart';
import '../../../data/models/media/media_detail.dart';
import '../../../data/models/media/series_detail.dart';
import '../../../providers/detail_provider.dart';
import '../../widgets/details/detail_action_buttons.dart';
import '../../widgets/details/detail_backdrop.dart';
import '../../widgets/details/detail_cast.dart';
import '../../widgets/details/detail_description.dart';
import '../../widgets/details/detail_info_row.dart';
import '../../widgets/details/download_bottom_sheet.dart';
import '../../widgets/details/genres_section.dart';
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
      backgroundColor: Colors.transparent,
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
            backgroundColor: AppColors.canvas,
            body: Directionality(
              textDirection: TextDirection.rtl,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.border),
                        ),
                        child: const Icon(
                          Icons.wifi_off_rounded,
                          size: 44,
                          color: AppColors.danger,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        provider.error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'اتصال اینترنت خود را بررسی کنید. در صورت روشن بودن فیلترشکن، آن را خاموش کرده و دوباره تلاش کنید.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13.5,
                          color: AppColors.inkSecondary,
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
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('تلاش مجدد'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        if (provider.detail == null && !isLoading) {
          return const Scaffold(
            backgroundColor: AppColors.canvas,
            body: Center(
              child: CircularProgressIndicator(color: AppColors.accent),
            ),
          );
        }

        var media = MediaDetail(title: 'nothing', url: '/nothing');
        if (provider.detail != null) {
          media = provider.detail!;
        }

        return Scaffold(
          backgroundColor: AppColors.canvas,
          body: CustomScrollView(
            slivers: [
              DetailBackdrop(movie: media, isLoading: isLoading),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DetailInfoRow(movie: media, isLoading: isLoading),
                      const SizedBox(height: 22),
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
                      const SizedBox(height: 26),
                      GenresSection(
                        genres: media.genres,
                        isLoading: isLoading,
                      ),
                      const SizedBox(height: 24),
                      DetailDescription(
                        synopsis: media.synopsis,
                        isLoading: isLoading,
                      ),
                      const SizedBox(height: 24),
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
