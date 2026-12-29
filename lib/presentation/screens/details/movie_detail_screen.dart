import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/media/media.dart';
import '../../../data/models/media/media_detail.dart';
import '../../../data/models/media/series_detail.dart';
import '../../../providers/detail_provider.dart';
import '../../../providers/user_activity_provider.dart';
import '../../widgets/details/detail_action_buttons.dart';
import '../../widgets/details/detail_backdrop.dart';
import '../../widgets/details/detail_cast.dart';
import '../../widgets/details/detail_description.dart';
import '../../widgets/details/detail_info_row.dart';
import '../../widgets/details/download_bottom_sheet.dart';
import '../../widgets/details/genres_section.dart';
import '../../widgets/details/meta_badge.dart';
import '../../widgets/details/series_episodes_section.dart';
import '../../widgets/details/similar_media_section.dart';
import '../../widgets/navigation/main_shell.dart';
import '../../widgets/skeletons.dart';

class MovieDetailScreen extends StatefulWidget {
  final String movieUrl;
  final String title;
  final int? postId;
  final String? type;
  final Media? seedMedia;
  final bool autoOpenDownload;
  final String? targetSeason;

  const MovieDetailScreen({
    super.key,
    required this.movieUrl,
    required this.title,
    this.postId,
    this.type,
    this.seedMedia,
    this.autoOpenDownload = false,
    this.targetSeason,
  });

  @override
  State<MovieDetailScreen> createState() => _MovieDetailScreenState();
}

class _MovieDetailScreenState extends State<MovieDetailScreen> {
  final ScrollController _scrollController = ScrollController();
  bool _isCollapsed = false;
  bool _didAutoOpenDownload = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<UserActivityProvider?>(context, listen: false)
          ?.clearNewEpisodeBadge(widget.movieUrl);
      context.read<DetailProvider>().loadDetails(
            widget.movieUrl,
            postId: widget.postId,
            type: widget.type,
            seedMedia: widget.seedMedia,
          );
    });
  }

  void _onScroll() {
    final collapsed = _scrollController.hasClients && _scrollController.offset > 200;
    if (collapsed != _isCollapsed && mounted) {
      setState(() => _isCollapsed = collapsed);
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _showDownloadDialog(bool isDownload, {String? initialSeason}) {
    final detail = context.read<DetailProvider>().detail;
    if (detail == null) return;

    final isDesktop =
        MediaQuery.of(context).size.width >= MainShell.desktopBreakpoint;

    if (isDesktop) {
      showDialog(
        context: context,
        builder: (context) => Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 680,
              maxHeight: MediaQuery.of(context).size.height * 0.82,
            ),
            child: DownloadBottomSheet(
              detail: detail,
              isDownload: isDownload,
              initialSeason: initialSeason,
              isDialog: true,
            ),
          ),
        ),
      );
    } else {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) => DownloadBottomSheet(
          detail: detail,
          isDownload: isDownload,
          initialSeason: initialSeason,
        ),
      );
    }
  }

  Widget _buildDesktopHeroInfo(
    MediaDetail media, {
    required bool isLoading,
  }) {
    if (isLoading) {
      return const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PosterSkeleton(width: 180, height: 268, borderRadius: 18),
          SizedBox(width: 28),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextSkeleton(height: 34, width: 320),
                SizedBox(height: 12),
                TextSkeleton(height: 18, width: 200),
                SizedBox(height: 18),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    TextSkeleton(width: 76, height: 30, borderRadius: 999),
                    TextSkeleton(width: 76, height: 30, borderRadius: 999),
                    TextSkeleton(width: 90, height: 30, borderRadius: 999),
                  ],
                ),
                SizedBox(height: 24),
                TextSkeleton(width: 260, height: 46, borderRadius: 14),
              ],
            ),
          ),
        ],
      );
    }

    final subtitleParts = <String>[
      if (media.year != null && media.year!.isNotEmpty) media.year!,
      if (media is SeriesDetail) ...[
        if (media.seasons != null) '${media.seasons} فصل',
        if (media.episodes != null) '${media.episodes} قسمت',
      ] else
        'فیلم',
    ];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                blurRadius: 24,
                offset: const Offset(0, 12),
                color: Colors.black.withValues(alpha: 0.55),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: CachedNetworkImage(
            imageUrl: media.posterUrl ?? '',
            width: 180,
            height: 268,
            fit: BoxFit.cover,
            placeholder: (_, _) => Container(
              width: 180,
              height: 268,
              color: AppColors.surface,
            ),
            errorWidget: (_, _, _) => Container(
              width: 180,
              height: 268,
              color: AppColors.surface,
              child: const Icon(
                Icons.movie_outlined,
                color: AppColors.inkSecondary,
                size: 44,
              ),
            ),
          ),
        ),
        const SizedBox(width: 28),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                media.title,
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  height: 1.15,
                  color: AppColors.inkPrimary,
                ),
              ),
              if (media.titleFa != null &&
                  media.titleFa!.trim().isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  media.titleFa!,
                  textDirection: TextDirection.rtl,
                  style: const TextStyle(
                    fontSize: 15,
                    color: AppColors.inkSecondary,
                  ),
                ),
              ],
              if (subtitleParts.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  subtitleParts.join(' • '),
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.inkSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (media.rating != null && media.rating!.isNotEmpty)
                    MetaBadge(
                      icon: Icons.star_rounded,
                      text: media.rating!,
                      iconColor: AppColors.accent,
                      highlight: true,
                    ),
                  if (media.time != null && media.time! > 0)
                    MetaBadge(
                      icon: Icons.schedule_rounded,
                      text: '${media.time} دقیقه',
                    ),
                  if (media.country != null && media.country!.isNotEmpty)
                    MetaBadge(
                      icon: Icons.public_rounded,
                      text: media.country!,
                    ),
                  if (media.doubled == true)
                    const MetaBadge(
                      icon: Icons.mic_rounded,
                      text: 'دوبله',
                      iconColor: AppColors.accent,
                    ),
                  if (media.subtitle == true)
                    const MetaBadge(
                      icon: Icons.subtitles_rounded,
                      text: 'زیرنویس',
                    ),
                ],
              ),
              if (media.genres.isNotEmpty) ...[
                const SizedBox(height: 18),
                GenresSection(
                  genres: media.genres,
                  isLoading: isLoading,
                ),
              ],
              const SizedBox(height: 22),
              DetailActionButtons(
                media: media,
                isLoading: isLoading,
                isDesktop: true,
                onPlayPressed: () => _showDownloadDialog(false),
                onDownloadPressed: () => _showDownloadDialog(true),
              ),
            ],
          ),
        ),
      ],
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
          if (widget.autoOpenDownload && !_didAutoOpenDownload && !isLoading) {
            _didAutoOpenDownload = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                _showDownloadDialog(
                  false,
                  initialSeason: widget.targetSeason,
                );
              }
            });
          }
        }

        final size = MediaQuery.of(context).size;
        final isDesktop = size.width >= MainShell.desktopBreakpoint;
        final backdropHeight =
            isDesktop ? (size.height * 0.45).clamp(340.0, 450.0) : null;

        return Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            backgroundColor: AppColors.canvas,
            body: CustomScrollView(
              controller: _scrollController,
              slivers: [
                DetailBackdrop(
                  movie: media,
                  isLoading: isLoading,
                  isCollapsed: _isCollapsed,
                  expandedHeight: backdropHeight,
                ),
                SliverToBoxAdapter(
                  child: isDesktop
                      ? Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1200),
                            child: Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(36, 12, 36, 48),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildDesktopHeroInfo(
                                    media,
                                    isLoading: isLoading,
                                  ),
                                  const SizedBox(height: 32),
                                  if (!isLoading && media is SeriesDetail)
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          flex: 5,
                                          child: DetailDescription(
                                            synopsis: media.synopsis,
                                            isLoading: isLoading,
                                          ),
                                        ),
                                        const SizedBox(width: 28),
                                        Expanded(
                                          flex: 6,
                                          child: SeriesEpisodesSection(
                                            series: media,
                                          ),
                                        ),
                                      ],
                                    )
                                  else
                                    ConstrainedBox(
                                      constraints:
                                          const BoxConstraints(maxWidth: 820),
                                      child: DetailDescription(
                                        synopsis: media.synopsis,
                                        isLoading: isLoading,
                                      ),
                                    ),
                                  const SizedBox(height: 32),
                                  DetailCast(
                                    cast: media.cast,
                                    isLoading: isLoading,
                                  ),
                                  if (!isLoading &&
                                      provider.similarMedia.isNotEmpty) ...[
                                    const SizedBox(height: 32),
                                    SimilarMediaSection(
                                      items: provider.similarMedia,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        )
                      : Padding(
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
                                onDownloadPressed: () =>
                                    _showDownloadDialog(true),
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
                              if (!isLoading &&
                                  provider.similarMedia.isNotEmpty) ...[
                                const SizedBox(height: 28),
                                SimilarMediaSection(
                                  items: provider.similarMedia,
                                ),
                              ],
                            ],
                          ),
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
