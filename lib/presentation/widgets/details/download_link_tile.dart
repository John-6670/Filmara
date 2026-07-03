import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../data/models/media/download_link.dart';
import '../app_snackbar.dart';

class DownloadLinkTile extends StatelessWidget {
  final DownloadLink link;
  final VoidCallback onDownload;

  const DownloadLinkTile({
    super.key,
    required this.link,
    required this.onDownload,
  });

  void _copyLink(BuildContext context) {
    Clipboard.setData(ClipboardData(text: link.url));

    AppSnackBar.showInfo(
      context,
      'لینک کپی شد',
      duration: const Duration(seconds: 2),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(
          link.type == 'subtitle' ? Icons.subtitles : Icons.mic,
        ),
        title: Text(
          link.episode != null ? 'قسمت ${link.episode ?? "-"}'
            : link.quality,
        ),
        subtitle: Text(
          link.episode != null ? link.quality
              : (link.type == 'dubbed' ? 'دوبله فارسی' : 'زیرنویس فارسی'),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Copy Button
            IconButton(
              onPressed: () => _copyLink(context),
              icon: const Icon(Icons.link_rounded),
              tooltip: 'کپی لینک',
              color: Colors.grey[400],
            ),
            const SizedBox(width: 4),
            // Download Button
            IconButton(
              onPressed: onDownload,
              icon: const Icon(Icons.download_rounded),
              tooltip: 'دانلود',
              color: Theme.of(context).colorScheme.primary,
            ),
          ],
        ),
      ),
    );
  }
}