import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/media/download_link.dart';
import '../app_snackbar.dart';

class DownloadLinkTile extends StatelessWidget {
  final DownloadLink link;
  final VoidCallback onTap;
  final IconData icon;
  final bool isWatched;
  final VoidCallback? onToggleWatched;

  const DownloadLinkTile({
    super.key,
    required this.link,
    required this.onTap,
    required this.icon,
    this.isWatched = false,
    this.onToggleWatched,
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

  @override
  Widget build(BuildContext context) {
    final title = link.episode != null ? 'قسمت ${link.episode}' : link.quality;

    final subtitleParts = <String>[
      if (link.episode != null)
        link.quality
      else ...[
        _typeText(),
        if (link.spec != null && link.spec!.isNotEmpty) link.spec!,
      ],
      if (_formattedSize() != null) _formattedSize()!,
    ];

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isWatched
              ? AppColors.watched.withValues(alpha: 0.45)
              : AppColors.border,
        ),
      ),
      child: ListTile(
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
          style: const TextStyle(
            color: AppColors.inkSecondary,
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
              icon: const Icon(Icons.link_rounded),
              tooltip: 'کپی لینک',
              color: AppColors.inkSecondary,
            ),
            IconButton(
              onPressed: onTap,
              icon: Icon(icon),
              tooltip: 'دانلود/اجرا',
              color: AppColors.accent,
            ),
          ],
        ),
      ),
    );
  }
}
