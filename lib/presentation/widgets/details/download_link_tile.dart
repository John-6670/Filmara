import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
        return Icons.subtitles;
      case 'dubbed':
        return Icons.mic;
      case 'audio':
        return Icons.audiotrack;
      case 'none':
        return Icons.videocam;
      default:
        return Icons.movie;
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
    final title = link.episode != null
        ? 'قسمت ${link.episode}'
        : link.quality;

    final subtitleParts = <String>[
      if (link.episode != null)
        link.quality
      else ...[
        _typeText(),
        if (link.spec != null && link.spec!.isNotEmpty) link.spec!,
      ],
      if (_formattedSize() != null) _formattedSize()!,
    ];

    return Card(
      child: ListTile(
        leading: Icon(_leadingIcon()),
        title: Text(title),
        subtitle: Text(subtitleParts.join(' • ')),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (onToggleWatched != null)
              IconButton(
                onPressed: onToggleWatched,
                icon: Icon(
                  isWatched ? Icons.check_circle : Icons.check_circle_outline,
                ),
                tooltip: isWatched ? 'تماشا شده' : 'علامت‌گذاری تماشا شده',
                color: isWatched ? Colors.green : Colors.grey[500],
              ),
            IconButton(
              onPressed: () => _copyLink(context),
              icon: const Icon(Icons.link_rounded),
              tooltip: 'کپی لینک',
              color: Colors.grey[400],
            ),
            IconButton(
              onPressed: onTap,
              icon: Icon(icon),
              tooltip: 'دانلود/اجرا',
              color: Theme.of(context).colorScheme.primary,
            ),
          ],
        ),
      ),
    );
  }
}
