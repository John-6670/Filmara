import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/media/download_link.dart';
import '../../data/models/media/media_detail.dart';
import '../../data/models/media/series_detail.dart';
import '../../data/repositories/media_repository.dart';
import '../../presentation/widgets/app_snackbar.dart';
import '../../providers/app_settings_provider.dart';
import '../../providers/download_provider.dart';
import '../../providers/player_scan_provider.dart';
import '../../providers/user_activity_provider.dart';
import '../theme/app_theme.dart';
import '../utils/episode_utils.dart';
import '../utils/quality_utils.dart';
import '../utils/utils.dart';
import 'app_settings_service.dart';
import 'next_episode_resolver.dart';

class PlaybackCoordinator {
  const PlaybackCoordinator._();

  static Future<void> _markWatched(
    UserActivityProvider? activity,
    MediaDetail detail,
    DownloadLink link, {
    int totalEpisodes = 0,
  }) async {
    if (activity == null) return;
    final isSeries =
        detail.type == 'series' || detail is SeriesDetail;
    if (isSeries && link.episode != null && link.episode!.trim().isNotEmpty) {
      final sIdx = link.seasonIndex ?? 0;
      final epId = buildEpisodeId(sIdx, link.episode!);
      final sLabel = link.season ?? 'فصل ${sIdx + 1}';
      await activity.markEpisodeWatched(
        mediaUrl: detail.url,
        postId: detail.postId,
        mediaTitle: detail.title,
        mediaPoster: detail.posterUrl,
        episodeId: epId,
        seasonLabel: sLabel,
        episodeLabel: '$sLabel • قسمت ${link.episode}',
        totalEpisodes: totalEpisodes,
      );
    } else {
      await activity.markMovieWatched(
        mediaUrl: detail.url,
        postId: detail.postId,
        mediaTitle: detail.title,
        mediaPoster: detail.posterUrl,
      );
    }
  }

  /// Executes [link] according to [modeOverride] or `settings.defaultPlayMode`.
  /// Automatically falls back to the alternate mode if the chosen one fails.
  static Future<bool> executeLink(
    BuildContext context, {
    required MediaDetail detail,
    required DownloadLink link,
    int totalEpisodes = 0,
    DefaultPlayMode? modeOverride,
  }) async {
    final settings = Provider.of<AppSettingsProvider?>(context, listen: false);
    final downloadProvider =
        Provider.of<DownloadProvider?>(context, listen: false);
    final activity =
        Provider.of<UserActivityProvider?>(context, listen: false);
    final scanProvider =
        Provider.of<PlayerScanProvider?>(context, listen: false);

    final mode = modeOverride ?? settings?.defaultPlayMode ?? DefaultPlayMode.play;
    final choice = settings?.externalPlayer ?? const PlayerChoice.ask();
    final scanned = scanProvider?.players ?? const [];
    final isSeries = detail.type == 'series' || detail is SeriesDetail;
    final epLabel = (isSeries && link.episode != null)
        ? '${link.season ?? 'فصل ${(link.seasonIndex ?? 0) + 1}'} • قسمت ${link.episode}'
        : null;

    Future<bool> tryPlay() => openVideoInExternalPlayer(
          context,
          link.url,
          choice: choice,
          scannedPlayers: scanned,
          title: epLabel != null ? '${detail.title} — $epLabel' : detail.title,
        );

    Future<bool> tryDownload() async {
      if (kIsWeb || downloadProvider == null) return false;
      try {
        await downloadProvider.enqueue(
          mediaUrl: detail.url,
          title: detail.title,
          episodeLabel: epLabel,
          quality: link.quality,
          url: link.url,
        );
        return true;
      } catch (_) {
        return false;
      }
    }

    if (mode == DefaultPlayMode.play) {
      final played = await tryPlay();
      if (played) {
        await _markWatched(activity, detail, link, totalEpisodes: totalEpisodes);
        return true;
      }
      // Fallback to download
      final downloaded = await tryDownload();
      if (downloaded && context.mounted) {
        AppSnackBar.showInfo(
          context,
          'پخش ممکن نشد؛ دانلود شروع شد',
          duration: const Duration(seconds: 3),
        );
        await _markWatched(activity, detail, link, totalEpisodes: totalEpisodes);
        return true;
      }
      return false;
    } else {
      final downloaded = await tryDownload();
      if (downloaded) {
        if (context.mounted) {
          AppSnackBar.showInfo(
            context,
            'دانلود ${epLabel ?? detail.title} شروع شد',
            duration: const Duration(seconds: 3),
          );
        }
        await _markWatched(activity, detail, link, totalEpisodes: totalEpisodes);
        return true;
      }
      // Fallback to stream
      final played = await tryPlay();
      if (played && context.mounted) {
        AppSnackBar.showInfo(
          context,
          'دانلود مستقیم ممکن نشد؛ در حال پخش',
          duration: const Duration(seconds: 3),
        );
        await _markWatched(activity, detail, link, totalEpisodes: totalEpisodes);
        return true;
      }
      return false;
    }
  }

  /// Resolves and immediately plays/downloads the first unwatched episode.
  static Future<void> playNextEpisode(
    BuildContext context, {
    required String seriesUrl,
    String? title,
    int? postId,
    SeriesDetail? preloadedDetail,
  }) async {
    final activity =
        Provider.of<UserActivityProvider?>(context, listen: false);
    final settings = Provider.of<AppSettingsProvider?>(context, listen: false);
    final repo = Provider.of<MediaRepository?>(context, listen: false);

    SeriesDetail? detail = preloadedDetail;
    bool showingDialog = false;

    if (detail == null) {
      if (repo == null) return;
      showingDialog = true;
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(
          child: CircularProgressIndicator(color: AppColors.accent),
        ),
      );
      try {
        final fetched = await repo.getMediaDetail(
          seriesUrl,
          postId: postId,
          type: 'series',
        );
        if (fetched is SeriesDetail) {
          detail = fetched;
        }
      } catch (e) {
        if (context.mounted && showingDialog) {
          Navigator.of(context, rootNavigator: true).pop();
          showingDialog = false;
        }
        if (context.mounted) {
          AppSnackBar.showError(context, 'خطا در دریافت اطلاعات سریال');
        }
        return;
      }
      if (context.mounted && showingDialog) {
        Navigator.of(context, rootNavigator: true).pop();
        showingDialog = false;
      }
    }

    if (!context.mounted || detail == null) return;

    final watched = activity?.watchedEpisodesFor(seriesUrl) ?? const <String>{};
    final resolution = NextEpisodeResolver.resolve(detail, watched);

    if (resolution.allWatched) {
      AppSnackBar.showInfo(context, 'همه قسمت‌ها دیده شده‌اند');
      return;
    }

    final target = resolution.target;
    if (target == null || target.links.isEmpty) {
      AppSnackBar.showWarning(
        context,
        'لینک پخشی برای قسمت بعدی یافت نشد',
      );
      return;
    }

    final best = pickBestLink(
      target.links,
      preferredAudioType: settings?.preferredAudioType,
      preferredQuality: settings?.preferredQuality,
    );
    if (best == null) {
      AppSnackBar.showWarning(context, 'لینک مناسبی یافت نشد');
      return;
    }

    await executeLink(
      context,
      detail: detail,
      link: best,
      totalEpisodes: resolution.totalEpisodes,
    );
  }
}
