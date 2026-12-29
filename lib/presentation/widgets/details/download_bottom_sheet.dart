import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/services/app_settings_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/episode_utils.dart';
import '../../../core/utils/quality_utils.dart';
import '../../../core/utils/utils.dart';
import '../../../data/models/download/download_task.dart';
import '../../../data/models/media/download_link.dart';
import '../../../data/models/media/media_detail.dart';
import '../../../data/models/media/series_detail.dart';
import '../../../providers/app_settings_provider.dart';
import '../../../providers/download_provider.dart';
import '../../../providers/player_scan_provider.dart';
import '../../../providers/user_activity_provider.dart';
import '../app_snackbar.dart';
import 'download_link_tile.dart';

class DownloadBottomSheet extends StatefulWidget {
  final MediaDetail detail;
  final bool? isDownload;
  final String? initialSeason;
  final bool isDialog;

  const DownloadBottomSheet({
    super.key,
    required this.detail,
    this.isDownload,
    this.initialSeason,
    this.isDialog = false,
  });

  @override
  State<DownloadBottomSheet> createState() => _DownloadBottomSheetState();
}

class _DownloadBottomSheetState extends State<DownloadBottomSheet> {
  String? selectedSeason;
  String? selectedType;
  String? selectedQuality;
  late final int _totalEpisodes;
  bool _useInAppDownload = true;
  String? _feedbackMessage;
  Timer? _feedbackTimer;

  @override
  void initState() {
    super.initState();
    final d = widget.detail;
    if (d is SeriesDetail) {
      final seasons = extractSeriesSeasons(d);
      _totalEpisodes = resolveTotalEpisodes(d, seasons);
    } else {
      _totalEpisodes = 0;
    }
    _initDefaultSelections();
  }

  @override
  void dispose() {
    _feedbackTimer?.cancel();
    super.dispose();
  }

  void _showInSheetFeedback(String message) {
    _feedbackTimer?.cancel();
    setState(() => _feedbackMessage = message);
    _feedbackTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) {
        setState(() => _feedbackMessage = null);
      }
    });
  }

  void _openDownloads(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    Navigator.of(context).maybePop();
    router?.push('/downloads');
  }

  void _initDefaultSelections() {
    if (_isSeries) {
      final seasons = _availableSeasons;
      if (seasons.isNotEmpty) {
        final target = widget.initialSeason?.trim();
        if (target != null && target.isNotEmpty) {
          final targetNum = target.replaceAll(RegExp(r'[^0-9]'), '');
          final matched = seasons.where((s) {
            if (s == target) return true;
            final sNum = s.replaceAll(RegExp(r'[^0-9]'), '');
            return targetNum.isNotEmpty && sNum == targetNum;
          }).firstOrNull;
          selectedSeason = matched ?? seasons.first;
        } else {
          selectedSeason = seasons.first;
        }
      }
    }
    _resetAndSelectDefaults();
  }

  void _resetAndSelectDefaults() {
    selectedType = null;
    selectedQuality = null;

    final settings = Provider.of<AppSettingsProvider?>(context, listen: false);
    final preferredType = settings?.preferredAudioType;
    final preferredQuality = settings?.preferredQuality;

    final types = _availableTypes;
    if (types.isNotEmpty) {
      if (preferredType != null && types.contains(preferredType)) {
        selectedType = preferredType;
      } else {
        selectedType = types.first;
      }
    }

    final qualities = _availableQualities;
    if (qualities.isNotEmpty) {
      selectedQuality = matchPreferredQuality(qualities, preferredQuality);
    }
  }

  bool get _isSeries =>
      widget.detail.type == 'series' ||
      widget.detail.downloadLinks.any((e) => e.season != null);

  String _typeLabel(String type) {
    switch (type) {
      case 'dubbed':
        return 'دوبله';
      case 'subtitle':
        return 'زیرنویس';
      case 'none':
        return 'بدون زیرنویس';
      case 'audio':
        return 'صوت دوبله';
      default:
        return type;
    }
  }

  List<DownloadLink> get _filteredLinks {
    return widget.detail.downloadLinks.where((link) {
      if (_isSeries &&
          selectedSeason != null &&
          link.season != selectedSeason) {
        return false;
      }
      if (selectedType != null && _typeLabel(link.type) != selectedType) {
        return false;
      }
      if (selectedQuality != null && link.quality != selectedQuality) {
        return false;
      }
      return true;
    }).toList();
  }

  List<String> get _availableSeasons {
    final seasons = widget.detail.downloadLinks
        .where((link) => link.season != null && link.season!.isNotEmpty)
        .map((link) => link.season!)
        .toSet()
        .toList();

    seasons.sort((a, b) {
      final aNum = int.tryParse(a.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
      final bNum = int.tryParse(b.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
      return aNum.compareTo(bNum);
    });
    return seasons;
  }

  List<String> get _availableTypes {
    final types = <String>{};
    for (var link in _filteredLinksBySeason) {
      types.add(_typeLabel(link.type));
    }
    return types.toList();
  }

  List<String> get _availableQualities {
    final qualities = <String>{};
    for (var link in _filteredLinksBySeasonAndType) {
      qualities.add(link.quality);
    }
    return qualities.toList()..sort();
  }

  List<DownloadLink> get _filteredLinksBySeason =>
      _isSeries && selectedSeason != null
          ? widget.detail.downloadLinks
              .where((l) => l.season == selectedSeason)
              .toList()
          : widget.detail.downloadLinks;

  List<DownloadLink> get _filteredLinksBySeasonAndType =>
      _filteredLinksBySeason.where((link) {
        if (selectedType == null) return true;
        return _typeLabel(link.type) == selectedType;
      }).toList();

  Future<void> _markLinkWatched(
    UserActivityProvider activity,
    DownloadLink link,
  ) async {
    final detail = widget.detail;
    if (_isSeries && link.episode != null && link.episode!.trim().isNotEmpty) {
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
        totalEpisodes: _totalEpisodes,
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

  Widget _buildFilterChip({
    required String label,
    required bool selected,
    required ValueChanged<bool> onSelected,
  }) {
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: FilterChip(
        selected: selected,
        label: Text(label),
        onSelected: onSelected,
        showCheckmark: false,
        shape: const StadiumBorder(),
        backgroundColor: AppColors.surfaceElevated,
        selectedColor: AppColors.accentSoft,
        side: BorderSide(
          color: selected
              ? AppColors.accent.withValues(alpha: 0.7)
              : AppColors.border,
          width: 1.2,
        ),
        labelStyle: TextStyle(
          color: selected ? AppColors.accent : AppColors.inkSecondary,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          fontSize: 13,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activity = context.watch<UserActivityProvider>();
    final downloadProvider = Provider.of<DownloadProvider?>(context);
    final activeTasks = downloadProvider?.activeTasks ?? const <DownloadTask>[];
    final activeCount = activeTasks.length;
    final isDownloadMode = widget.isDownload ?? true;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: widget.isDialog
              ? BorderRadius.circular(24)
              : const BorderRadius.vertical(top: Radius.circular(24)),
          border: widget.isDialog
              ? Border.all(color: AppColors.border)
              : const Border(
                  top: BorderSide(color: AppColors.border),
                ),
        ),
        child: SafeArea(
          child: SizedBox(
            height: widget.isDialog
                ? MediaQuery.of(context).size.height * 0.82
                : MediaQuery.of(context).size.height * 0.86,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!widget.isDialog) ...[
                  const SizedBox(height: 12),
                  Center(
                    child: Container(
                      width: 44,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ],
                SizedBox(height: widget.isDialog ? 16 : 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      const SizedBox(width: 44),
                      Expanded(
                        child: Text(
                          isDownloadMode ? 'لینک‌های دانلود' : 'انتخاب پخش',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: AppColors.inkPrimary,
                          ),
                        ),
                      ),
                      if (isDownloadMode)
                        IconButton(
                          key: const ValueKey('sheet_downloads_button'),
                          tooltip: 'مدیریت دانلودها',
                          onPressed: () => _openDownloads(context),
                          icon: Badge.count(
                            count: activeCount,
                            isLabelVisible: activeCount > 0,
                            backgroundColor: AppColors.accent,
                            textColor: AppColors.canvas,
                            child: const Icon(
                              Icons.download_for_offline_outlined,
                              color: AppColors.inkPrimary,
                            ),
                          ),
                        )
                      else
                        const SizedBox(width: 44),
                    ],
                  ),
                ),
                if (widget.isDownload ?? true) ...[
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Wrap(
                      spacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        ChoiceChip(
                          label: const Text('دانلود درون‌برنامه‌ای'),
                          showCheckmark: false,
                          selected: _useInAppDownload,
                          onSelected: (_) =>
                              setState(() => _useInAppDownload = true),
                        ),
                        ChoiceChip(
                          label: const Text('باز کردن در مرورگر'),
                          showCheckmark: false,
                          selected: !_useInAppDownload,
                          onSelected: (_) =>
                              setState(() => _useInAppDownload = false),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),

                // Season Filter
                if (_isSeries && _availableSeasons.isNotEmpty) ...[
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'فصل',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 42,
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      scrollDirection: Axis.horizontal,
                      itemCount: _availableSeasons.length,
                      itemBuilder: (context, index) {
                        final season = _availableSeasons[index];
                        return _buildFilterChip(
                          label: season,
                          selected: selectedSeason == season,
                          onSelected: (selected) {
                            setState(() {
                              selectedSeason = selected ? season : null;
                              _resetAndSelectDefaults();
                            });
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // Type Filter
                if (_availableTypes.isNotEmpty) ...[
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'نوع',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 42,
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      scrollDirection: Axis.horizontal,
                      itemCount: _availableTypes.length,
                      itemBuilder: (context, index) {
                        final type = _availableTypes[index];
                        return _buildFilterChip(
                          label: type,
                          selected: selectedType == type,
                          onSelected: (selected) {
                            setState(() {
                              selectedType = selected ? type : null;
                              selectedQuality = null;
                            });
                            if (selected) {
                              Provider.of<AppSettingsProvider?>(
                                context,
                                listen: false,
                              )?.setPreferredAudioType(type);
                              final qualities = _availableQualities;
                              if (qualities.isNotEmpty) {
                                final settings =
                                    Provider.of<AppSettingsProvider?>(
                                  context,
                                  listen: false,
                                );
                                setState(() {
                                  selectedQuality = matchPreferredQuality(
                                    qualities,
                                    settings?.preferredQuality,
                                  );
                                });
                              }
                            }
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // Quality Filter
                if (_availableQualities.isNotEmpty) ...[
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'کیفیت',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 42,
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      scrollDirection: Axis.horizontal,
                      itemCount: _availableQualities.length,
                      itemBuilder: (context, index) {
                        final quality = _availableQualities[index];
                        return _buildFilterChip(
                          label: quality,
                          selected: selectedQuality == quality,
                          onSelected: (selected) {
                            setState(() =>
                                selectedQuality = selected ? quality : null);
                            if (selected) {
                              final token =
                                  extractResolutionToken(quality) ?? quality;
                              Provider.of<AppSettingsProvider?>(
                                context,
                                listen: false,
                              )?.setPreferredQuality(token);
                            }
                          },
                        );
                      },
                    ),
                  ),
                ],

                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Divider(height: 1, color: AppColors.border),
                ),

                Expanded(
                  child: _filteredLinks.isEmpty
                      ? const Center(
                          child: Text(
                            'لینکی یافت نشد',
                            style: TextStyle(
                              fontSize: 15,
                              color: AppColors.inkSecondary,
                            ),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: _filteredLinks.length,
                          itemBuilder: (context, index) {
                            final link = _filteredLinks[index];
                            final isEpisode = _isSeries &&
                                link.episode != null &&
                                link.episode!.trim().isNotEmpty;
                            final epId = isEpisode
                                ? buildEpisodeId(
                                    link.seasonIndex ?? 0,
                                    link.episode!,
                                  )
                                : null;
                            final isWatched = isEpisode
                                ? activity.isEpisodeWatched(
                                    widget.detail.url,
                                    epId!,
                                  )
                                : activity.isMovieWatched(widget.detail.url);

                            final task = isDownloadMode
                                ? downloadProvider?.taskForUrl(link.url)
                                : null;

                            return DownloadLinkTile(
                              link: link,
                              isWatched: isWatched,
                              downloadTask: task,
                              onToggleWatched: () {
                                if (isEpisode) {
                                  final sIdx = link.seasonIndex ?? 0;
                                  final sLabel =
                                      link.season ?? 'فصل ${sIdx + 1}';
                                  activity.toggleEpisodeWatched(
                                    mediaUrl: widget.detail.url,
                                    postId: widget.detail.postId,
                                    mediaTitle: widget.detail.title,
                                    mediaPoster: widget.detail.posterUrl,
                                    episodeId: epId!,
                                    seasonLabel: sLabel,
                                    episodeLabel:
                                        '$sLabel • قسمت ${link.episode}',
                                    totalEpisodes: _totalEpisodes,
                                  );
                                } else {
                                  activity.toggleMovieWatched(
                                    mediaUrl: widget.detail.url,
                                    postId: widget.detail.postId,
                                    mediaTitle: widget.detail.title,
                                    mediaPoster: widget.detail.posterUrl,
                                  );
                                }
                              },
                              onTap: () async {
                                await _markLinkWatched(activity, link);
                                if (!context.mounted) return;
                                if (isDownloadMode) {
                                  final dlProvider =
                                      Provider.of<DownloadProvider?>(
                                    context,
                                    listen: false,
                                  );
                                  if (_useInAppDownload && dlProvider != null) {
                                    if (task != null &&
                                        (task.status ==
                                                DownloadStatus.downloading ||
                                            task.status ==
                                                DownloadStatus.queued)) {
                                      _showInSheetFeedback(
                                        'این فایل در حال دانلود است',
                                      );
                                    } else if (task != null &&
                                        (task.status == DownloadStatus.paused ||
                                            task.status ==
                                                DownloadStatus.failed)) {
                                      await dlProvider.resume(task.id);
                                      if (mounted) {
                                        _showInSheetFeedback(
                                          'ادامه دانلود شروع شد',
                                        );
                                      }
                                    } else {
                                      await dlProvider.enqueue(
                                        mediaUrl: widget.detail.url,
                                        title: widget.detail.title,
                                        episodeLabel: link.episode != null
                                            ? 'قسمت ${link.episode}'
                                            : null,
                                        quality: link.quality,
                                        url: link.url,
                                      );
                                      if (mounted) {
                                        _showInSheetFeedback('دانلود شروع شد');
                                      }
                                    }
                                  } else {
                                    await _launchDownload(context, link.url);
                                  }
                                } else {
                                  final player =
                                      Provider.of<AppSettingsProvider?>(
                                            context,
                                            listen: false,
                                          )?.externalPlayer ??
                                          const PlayerChoice.ask();
                                  final scanned =
                                      Provider.of<PlayerScanProvider?>(
                                            context,
                                            listen: false,
                                          )?.players ??
                                          const [];
                                  final launched =
                                      await openVideoInExternalPlayer(
                                    context,
                                    link.url,
                                    choice: player,
                                    scannedPlayers: scanned,
                                  );
                                  if (!launched && context.mounted) {
                                    AppSnackBar.showWarning(
                                      context,
                                      'پخش‌کننده انتخاب‌شده یافت نشد',
                                    );
                                  }
                                }
                              },
                              icon: (widget.isDownload ?? true)
                                  ? Icons.download_rounded
                                  : Icons.play_arrow_rounded,
                            );
                          },
                        ),
                ),
                if (isDownloadMode &&
                    (_feedbackMessage != null || activeCount > 0))
                  Container(
                    key: const ValueKey('sheet_download_banner'),
                    margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.accent.withValues(alpha: 0.55),
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.downloading_rounded,
                                color: AppColors.accent,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      _feedbackMessage ??
                                          'در حال دانلود $activeCount فایل',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppColors.inkPrimary,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    if (activeTasks.isNotEmpty)
                                      Text(
                                        activeTasks.first.progress > 0
                                            ? '${activeTasks.first.title} • ${(activeTasks.first.progress * 100).round()}%'
                                            : '${activeTasks.first.title} • در صف دانلود',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: AppColors.inkSecondary,
                                          fontSize: 11.5,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              TextButton(
                                key: const ValueKey(
                                  'sheet_open_downloads_button',
                                ),
                                onPressed: () => _openDownloads(context),
                                style: TextButton.styleFrom(
                                  foregroundColor: AppColors.accent,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                ),
                                child: const Text(
                                  'مشاهده دانلودها',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (activeCount > 0 && downloadProvider != null)
                          LinearProgressIndicator(
                            value: downloadProvider.aggregateProgress > 0
                                ? downloadProvider.aggregateProgress
                                : null,
                            minHeight: 3,
                            backgroundColor: AppColors.surface,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              AppColors.accent,
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _launchDownload(BuildContext context, String url) async {
    final uri = Uri.parse(url.trim());
    if (url.isEmpty) {
      AppSnackBar.showError(context, 'لینک دانلود نامعتبر است');
      return;
    }

    try {
      final launched =
          await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched) {
        await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
      }
    } catch (_) {
      if (context.mounted) {
        AppSnackBar.showError(context, 'خطا در باز کردن لینک دانلود');
      }
    }
  }
}
