import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../data/models/media/media_detail.dart';
import '../../../data/models/media/download_link.dart';

class DownloadBottomSheet extends StatelessWidget {
  final MediaDetail detail;

  const DownloadBottomSheet({
    super.key,
    required this.detail,
  });

  Map<String, List<DownloadLink>> _groupBySeason(
      List<DownloadLink> links,
      ) {
    final result = <String, List<DownloadLink>>{};

    for (final link in links) {
      final season = link.season ?? 'Movie';
      result.putIfAbsent(season, () => []);
      result[season]!.add(link);
    }

    return result;
  }

  Map<String, Map<String, List<DownloadLink>>> _groupByTypeThenQuality(
      List<DownloadLink> links,
      ) {
    final result = <String, Map<String, List<DownloadLink>>>{};

    for (final link in links) {
      final typeKey = link.type == 'subtitle' ? 'زیرنویس' : 'دوبله';

      result.putIfAbsent(typeKey, () => {});
      final qualityMap = result[typeKey]!;

      qualityMap.putIfAbsent(link.quality, () => []);
      qualityMap[link.quality]!.add(link);
    }

    return result;
  }

  Future<void> _launchDownload(BuildContext context, String url) async {
    final uri = Uri.parse(url.trim());

    if (url.isEmpty) {
      _showError(context, 'لینک دانلود نامعتبر است');
      return;
    }

    try {
      // Try Chrome Custom Tabs first
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
        webViewConfiguration: const WebViewConfiguration(
          enableJavaScript: true,
          enableDomStorage: true,
        ),
      );

      if (!launched) {
        // Fallback
        await launchUrl(
          uri,
          mode: LaunchMode.inAppBrowserView,
        );
      }
    } catch (e) {
      debugPrint('Launch error: $e');
      _showError(context, 'خطا در باز کردن لینک دانلود');
    }
  }

  void _showError(BuildContext context, String message) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red.shade700,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Widget _buildMovieDownloads(BuildContext context) {
    final grouped = _groupByTypeThenQuality(detail.downloadLinks);

    return ListView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: grouped.entries.map((typeEntry) {
        final qualityMap = typeEntry.value;

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ExpansionTile(
            title: Text(
              typeEntry.key,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            leading: Icon(
              typeEntry.key == 'زیرنویس' ? Icons.subtitles : Icons.mic,
            ),
            children: qualityMap.entries.map((qualityEntry) {
              return ExpansionTile(
                leading: const Icon(Icons.high_quality),
                title: Text(
                  qualityEntry.key,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                children: qualityEntry.value.map((link) {
                  return ListTile(
                    leading: Icon(
                      link.type == 'subtitle' ? Icons.subtitles : Icons.mic,
                    ),
                    title: Text(
                      link.type == 'subtitle' ? 'نسخه زیرنویس' : 'نسخه دوبله',
                    ),
                    trailing: FilledButton.icon(
                      onPressed: () => _launchDownload(context, link.url),
                      icon: const Icon(Icons.download, size: 18),
                      label: const Text('دانلود'),
                    ),
                  );
                }).toList(),
              );
            }).toList(),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSeriesDownloads(BuildContext context) {
    final seasons = _groupBySeason(detail.downloadLinks);

    final seasonKeys = seasons.keys.toList()
      ..sort((a, b) {
        final aNum = int.tryParse(a.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
        final bNum = int.tryParse(b.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
        return aNum.compareTo(bNum);
      });

    return ListView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: seasonKeys.map((season) {
        final seasonLinks = seasons[season]!;
        final typeThenQuality = _groupByTypeThenQuality(seasonLinks);

        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          child: ExpansionTile(
            initiallyExpanded: false,
            leading: const Icon(Icons.video_library),
            title: Text(
              season,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            children: typeThenQuality.entries.map((typeEntry) {
              final qualityMap = typeEntry.value;

              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: ExpansionTile(
                  leading: Icon(
                    typeEntry.key == 'زیرنویس' ? Icons.subtitles : Icons.mic,
                  ),
                  title: Text(
                    typeEntry.key,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  children: qualityMap.entries.map((qualityEntry) {
                    return ExpansionTile(
                      leading: const Icon(Icons.high_quality),
                      title: Text(
                        qualityEntry.key,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      children: qualityEntry.value.map((link) {
                        return ListTile(
                          leading: const Icon(Icons.movie_creation_outlined),
                          title: Text('قسمت ${link.episode ?? "-"}'),
                          subtitle: Text(
                            link.type == 'subtitle'
                                ? 'زیرنویس فارسی'
                                : 'دوبله فارسی',
                          ),
                          trailing: FilledButton.icon(
                            onPressed: () => _launchDownload(context, link.url),
                            icon: const Icon(Icons.download, size: 18),
                            label: const Text('دانلود'),
                          ),
                        );
                      }).toList(),
                    );
                  }).toList(),
                ),
              );
            }).toList(),
          ),
        );
      }).toList(),
    );
  }

  bool get _isSeries {
    return detail.downloadLinks.any((e) => e.season != null);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.85,
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 50,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.grey[600],
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'دانلود',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _isSeries
                    ? _buildSeriesDownloads(context)
                    : _buildMovieDownloads(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}