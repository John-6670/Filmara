import 'package:flutter/material.dart';

import '../../../data/models/media/media_detail.dart';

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

  // Group by Type (دوبله/زیرنویس) first, then Quality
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

  String _formatSeasonName(String season) {
    // Remove any existing "فصل" to avoid duplication
    String clean = season.trim().replaceAll(RegExp(r'^فصل\s*'), '');

    // Check if it contains numbers
    final numMatch = RegExp(r'(\d+)').firstMatch(clean);
    if (numMatch != null) {
      return 'فصل ${numMatch.group(0)}';
    }

    // Handle Persian numbers like "اول", "دوم", "سوم", etc.
    if (clean.contains('اول')) return 'فصل اول';
    if (clean.contains('دوم')) return 'فصل دوم';
    if (clean.contains('سوم')) return 'فصل سوم';
    if (clean.contains('چهارم')) return 'فصل چهارم';
    if (clean.contains('پنجم')) return 'فصل پنجم';
    if (clean.contains('ششم')) return 'فصل ششم';
    if (clean.contains('هفتم')) return 'فصل هفتم';
    if (clean.contains('هشتم')) return 'فصل هشتم';
    if (clean.contains('نهم')) return 'فصل نهم';
    if (clean.contains('دهم')) return 'فصل دهم';

    return 'فصل $clean'; // fallback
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
                      onPressed: () {
                        // TODO
                      },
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
              _formatSeasonName(season),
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
                            onPressed: () {
                              // TODO
                            },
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