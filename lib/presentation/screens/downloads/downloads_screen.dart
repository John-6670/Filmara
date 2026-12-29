import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/services/app_settings_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/utils.dart';
import '../../../data/models/download/download_task.dart';
import '../../../providers/app_settings_provider.dart';
import '../../../providers/download_provider.dart';
import '../../../providers/player_scan_provider.dart';
import '../../widgets/app_snackbar.dart';

class DownloadsScreen extends StatelessWidget {
  const DownloadsScreen({super.key});

  String _formatBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    const mb = 1024 * 1024;
    const gb = mb * 1024;
    if (bytes >= gb) return '${(bytes / gb).toStringAsFixed(1)} GB';
    if (bytes >= mb) return '${(bytes / mb).toStringAsFixed(1)} MB';
    return '${(bytes / 1024).round()} KB';
  }

  String _statusLabel(DownloadStatus status) {
    switch (status) {
      case DownloadStatus.queued:
        return 'در صف';
      case DownloadStatus.downloading:
        return 'در حال دانلود';
      case DownloadStatus.paused:
        return 'متوقف شده';
      case DownloadStatus.completed:
        return kIsWeb ? 'ارسال شده به مرورگر' : 'تکمیل شده';
      case DownloadStatus.failed:
        return 'ناموفق';
      case DownloadStatus.canceled:
        return 'لغو شده';
    }
  }

  Color _statusColor(DownloadStatus status) {
    switch (status) {
      case DownloadStatus.completed:
        return AppColors.watched;
      case DownloadStatus.failed:
      case DownloadStatus.canceled:
        return AppColors.danger;
      case DownloadStatus.downloading:
      case DownloadStatus.queued:
        return AppColors.accent;
      case DownloadStatus.paused:
        return AppColors.inkSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.canvas,
        appBar: AppBar(
          backgroundColor: AppColors.canvas,
          title: const Text('دانلودها'),
        ),
        body: Consumer<DownloadProvider>(
          builder: (context, provider, child) {
            final tasks = provider.mediaTasks;
            if (tasks.isEmpty) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Icon(
                        Icons.download_for_offline_outlined,
                        size: 42,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'هنوز دانلودی ثبت نشده است',
                      style: TextStyle(
                        fontSize: 15,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ],
                ),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              itemCount: tasks.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final task = tasks[index];
                final color = _statusColor(task.status);
                final percent = (task.progress * 100).round();

                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              task.episodeLabel != null
                                  ? '${task.title} • ${task.episodeLabel}'
                                  : task.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.inkPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              _statusLabel(task.status),
                              style: TextStyle(
                                color: color,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        task.totalBytes > 0
                            ? '${task.quality} • ${_formatBytes(task.downloadedBytes)} / ${_formatBytes(task.totalBytes)}'
                            : task.quality,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: task.status == DownloadStatus.completed
                              ? 1.0
                              : task.progress,
                          minHeight: 6,
                          backgroundColor: AppColors.surfaceElevated,
                          valueColor: AlwaysStoppedAnimation<Color>(color),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Text(
                            '$percent%',
                            style: TextStyle(
                              color: color,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Spacer(),
                          if (task.status == DownloadStatus.downloading)
                            IconButton(
                              tooltip: 'توقف',
                              onPressed: () => provider.pause(task.id),
                              icon: const Icon(Icons.pause_rounded),
                            ),
                          if (task.status == DownloadStatus.paused ||
                              task.status == DownloadStatus.failed)
                            IconButton(
                              tooltip: 'ادامه',
                              onPressed: () => provider.resume(task.id),
                              icon: const Icon(
                                Icons.play_arrow_rounded,
                                color: AppColors.accent,
                              ),
                            ),
                          if (task.status == DownloadStatus.completed)
                            IconButton(
                              tooltip: 'پخش',
                              onPressed: () async {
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
                                final target =
                                    kIsWeb ? task.url : task.savePath;
                                final ok = await openVideoInExternalPlayer(
                                  context,
                                  target,
                                  choice: player,
                                  scannedPlayers: scanned,
                                );
                                if (!ok && context.mounted) {
                                  AppSnackBar.showWarning(
                                    context,
                                    'پخش‌کننده انتخاب‌شده یافت نشد',
                                  );
                                }
                              },
                              icon: const Icon(
                                Icons.play_circle_fill_rounded,
                                color: AppColors.watched,
                              ),
                            ),
                          IconButton(
                            tooltip: 'حذف',
                            onPressed: () =>
                                provider.remove(task.id, deleteFile: true),
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              color: AppColors.danger,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
