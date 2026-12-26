import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/download/download_task.dart';
import '../../../data/models/media/download_link.dart';
import '../app_snackbar.dart';

class DownloadLinkTile extends StatelessWidget {
  final DownloadLink link;
  final VoidCallback onTap;
  final IconData icon;
  final bool isWatched;
  final VoidCallback? onToggleWatched;
  final DownloadTask? downloadTask;

  const DownloadLinkTile({
    super.key,
    required this.link,
    required this.onTap,
    required this.icon,
    this.isWatched = false,
    this.onToggleWatched,
    this.downloadTask,
  });

  void _copyLink(BuildContext context) {
    Clipboard.setData(ClipboardData(text: link.url));

    AppSnackBar.showInfo(
      context,
      'لینک کپی شد',
      duration: const Duration(seconds: 2),
    );
  }

  IconData _leadingIcon() {
    switch (link.type) {
      case 'subtitle':
        return Icons.subtitles_rounded;
      case 'dubbed':
        return Icons.mic_rounded;
      case 'audio':
        return Icons.audiotrack_rounded;
      case 'none':
        return Icons.videocam_rounded;
      default:
        return Icons.movie_outlined;
    }
  }

  String _typeText() {
    switch (link.type) {
      case 'dubbed':
        return 'دوبله فارسی';
      case 'subtitle':
        return 'زیرنویس فارسی';
      case 'none':
        return 'بدون زیرنویس';
      case 'audio':
        return 'صوت دوبله';
      default:
        return link.type;
    }
  }

  String? _formattedSize() {
    if (link.sizeText != null && link.sizeText!.trim().isNotEmpty) {
      return link.sizeText!.trim();
    }
    final mb = link.sizeMb;
    if (mb == null || mb <= 0) return null;
    if (mb >= 1024) {
      return '${(mb / 1024).toStringAsFixed(1)} GB';
    }
    return '${mb.round()} MB';
  }

  String? _downloadStatusText() {
    final task = downloadTask;
    if (task == null) return null;
    switch (task.status) {
      case DownloadStatus.queued:
        return 'در صف دانلود';
      case DownloadStatus.downloading:
        return task.progress > 0
            ? 'در حال دانلود ${(task.progress * 100).round()}%'
            : 'در حال دانلود...';
      case DownloadStatus.paused:
        return 'متوقف شده';
      case DownloadStatus.completed:
        return 'دانلود شده';
      case DownloadStatus.failed:
        return 'خطا در دانلود';
      case DownloadStatus.canceled:
        return null;
    }
  }

  Color _borderColor() {
    final task = downloadTask;
    if (task != null) {
      switch (task.status) {
        case DownloadStatus.queued:
        case DownloadStatus.downloading:
          return AppColors.accent.withValues(alpha: 0.65);
        case DownloadStatus.completed:
          return AppColors.watched.withValues(alpha: 0.55);
        case DownloadStatus.failed:
          return AppColors.danger.withValues(alpha: 0.55);
        case DownloadStatus.paused:
        case DownloadStatus.canceled:
          break;
      }
    }
    return isWatched
        ? AppColors.watched.withValues(alpha: 0.45)
        : AppColors.border;
  }

  Widget _buildActionIcon() {
    final task = downloadTask;
    if (task == null) {
      return Icon(icon, color: AppColors.accent);
    }
    switch (task.status) {
      case DownloadStatus.queued:
      case DownloadStatus.downloading:
        return SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            value: task.progress > 0 ? task.progress : null,
            strokeWidth: 2.4,
            color: AppColors.accent,
          ),
        );
      case DownloadStatus.completed:
        return const Icon(
          Icons.download_done_rounded,
          color: AppColors.watched,
        );
      case DownloadStatus.paused:
        return const Icon(
          Icons.pause_circle_outline_rounded,
          color: AppColors.accent,
        );
      case DownloadStatus.failed:
        return const Icon(
          Icons.refresh_rounded,
          color: AppColors.danger,
        );
      case DownloadStatus.canceled:
        return Icon(icon, color: AppColors.accent);
    }
  }

  String _actionTooltip() {
    final task = downloadTask;
    if (task == null) return 'دانلود/اجرا';
    switch (task.status) {
      case DownloadStatus.queued:
      case DownloadStatus.downloading:
        return 'در حال دانلود';
      case DownloadStatus.completed:
        return 'دانلود شده';
      case DownloadStatus.paused:
        return 'ادامه دانلود';
      case DownloadStatus.failed:
        return 'تلاش مجدد';
      case DownloadStatus.canceled:
        return 'دانلود/اجرا';
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = link.episode != null ? 'قسمت ${link.episode}' : link.quality;
    final statusText = _downloadStatusText();
    final isActiveDownload = downloadTask != null &&
        (downloadTask!.status == DownloadStatus.downloading ||
            downloadTask!.status == DownloadStatus.queued);

    final subtitleParts = <String>[
      if (link.episode != null)
        link.quality
      else ...[
        _typeText(),
        if (link.spec != null && link.spec!.isNotEmpty) link.spec!,
      ],
      if (_formattedSize() != null) _formattedSize()!,
      ?statusText,
    ];

    final tile = ListTile(
      onTap: onTap,
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(
          _leadingIcon(),
          size: 19,
          color: isWatched ? AppColors.watched : AppColors.inkSecondary,
        ),
      ),
      title: Text(
        title,
        style: const TextStyle(
          color: AppColors.inkPrimary,
          fontWeight: FontWeight.w600,
          fontSize: 14.5,
        ),
      ),
      subtitle: Text(
        subtitleParts.join(' • '),
        style: TextStyle(
          color: isActiveDownload
              ? AppColors.accent
              : (downloadTask?.status == DownloadStatus.completed
                  ? AppColors.watched
                  : (downloadTask?.status == DownloadStatus.failed
                      ? AppColors.danger
                      : AppColors.inkSecondary)),
          fontSize: 12,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (onToggleWatched != null)
            IconButton(
              onPressed: onToggleWatched,
              icon: Icon(
                isWatched
                    ? Icons.check_circle_rounded
                    : Icons.check_circle_outline_rounded,
              ),
              tooltip: isWatched ? 'تماشا شده' : 'علامت‌گذاری تماشا شده',
              color: isWatched ? AppColors.watched : AppColors.inkSecondary,
            ),
          IconButton(
            onPressed: () => _copyLink(context),
            icon: const Icon(Icons.copy_rounded),
            tooltip: 'کپی لینک',
            color: AppColors.inkSecondary,
          ),
          IconButton(
            key: const ValueKey('download_link_action_button'),
            onPressed: onTap,
            icon: _buildActionIcon(),
            tooltip: _actionTooltip(),
            color: AppColors.accent,
          ),
        ],
      ),
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _borderColor(),
        ),
      ),
      child: isActiveDownload
          ? ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  tile,
                  LinearProgressIndicator(
                    value: downloadTask!.progress > 0
                        ? downloadTask!.progress
                        : null,
                    minHeight: 3,
                    backgroundColor: AppColors.surface,
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(AppColors.accent),
                  ),
                ],
              ),
            )
          : tile,
    );
  }
}
