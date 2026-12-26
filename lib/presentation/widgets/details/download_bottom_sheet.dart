import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/utils/utils.dart';
import '../../../data/models/media/media_detail.dart';
import '../../../data/models/media/download_link.dart';
import 'download_link_tile.dart';

class DownloadBottomSheet extends StatefulWidget {
  final MediaDetail detail;
  final bool? isDownload;

  const DownloadBottomSheet({
    super.key,
    required this.detail,
    this.isDownload
  });

  @override
  State<DownloadBottomSheet> createState() => _DownloadBottomSheetState();
}

class _DownloadBottomSheetState extends State<DownloadBottomSheet> {
  String? selectedSeason;
  String? selectedType;
  String? selectedQuality;

  @override
  void initState() {
    super.initState();
    _initDefaultSelections();
  }

  void _initDefaultSelections() {
    if (_isSeries) {
      final seasons = _availableSeasons;
      if (seasons.isNotEmpty) selectedSeason = seasons.first;
    }

    _resetAndSelectDefaults();
  }

  void _resetAndSelectDefaults() {
    // Reset
    selectedType = null;
    selectedQuality = null;

    // Auto-select first available
    final types = _availableTypes;
    if (types.isNotEmpty) selectedType = types.first;

    final qualities = _availableQualities;
    if (qualities.isNotEmpty) selectedQuality = qualities.first;
  }

  bool get _isSeries => widget.detail.downloadLinks.any((e) => e.season != null);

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
      if (_isSeries && selectedSeason != null && link.season != selectedSeason) return false;
      if (selectedType != null && _typeLabel(link.type) != selectedType) return false;
      if (selectedQuality != null && link.quality != selectedQuality) return false;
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
          ? widget.detail.downloadLinks.where((l) => l.season == selectedSeason).toList()
          : widget.detail.downloadLinks;

  List<DownloadLink> get _filteredLinksBySeasonAndType =>
      _filteredLinksBySeason.where((link) {
        if (selectedType == null) return true;
        return _typeLabel(link.type) == selectedType;
      }).toList();

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.88,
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
            Text(
              (widget.isDownload ?? true) ? 'دانلود' : 'پخش',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 24),

            // Season Filter
            if (_isSeries) ...[
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Text('فصل', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 50,
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: _availableSeasons.length,
                  itemBuilder: (context, index) {
                    final season = _availableSeasons[index];
                    return Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: FilterChip(
                        selected: selectedSeason == season,
                        label: Text(season),
                        onSelected: (selected) {
                          setState(() {
                            selectedSeason = selected ? season : null;
                            selectedType = null;
                            selectedQuality = null;
                            _resetAndSelectDefaults();
                          });
                        },
                        shape: const StadiumBorder(),
                        backgroundColor: Colors.transparent,
                        selectedColor: primaryColor.withOpacity(0.15),
                        checkmarkColor: primaryColor,
                        side: BorderSide(
                          color: selectedSeason == season ? primaryColor : primaryColor.withOpacity(0.5),
                          width: 1.5
                        ),
                        labelStyle: TextStyle(
                          color: selectedSeason == season ? primaryColor : Colors.white70,
                          fontWeight: selectedSeason == season ? FontWeight.w600 : FontWeight.w500,
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Type Filter
            if (_availableTypes.isNotEmpty) ...[
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Text('نوع', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 50,
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: _availableTypes.length,
                  itemBuilder: (context, index) {
                    final type = _availableTypes[index];
                    return Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: FilterChip(
                        selected: selectedType == type,
                        label: Text(type),
                        onSelected: (selected) {
                          setState(() {
                            selectedType = selected ? type : null;
                            selectedQuality = null;
                          });
                        },
                        shape: const StadiumBorder(),
                        backgroundColor: Colors.transparent,
                        selectedColor: primaryColor.withOpacity(0.15),
                        checkmarkColor: primaryColor,
                        side: BorderSide(
                          color: selectedType == type ? primaryColor : primaryColor.withOpacity(0.5),
                          width: 1.5,
                        ),
                        labelStyle: TextStyle(
                          color: selectedType == type ? primaryColor : Colors.white70,
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Quality Filter
            if (_availableQualities.isNotEmpty) ...[
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Text('کیفیت', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 50,
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: _availableQualities.length,
                  itemBuilder: (context, index) {
                    final quality = _availableQualities[index];
                    return Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: FilterChip(
                        selected: selectedQuality == quality,
                        label: Text(quality),
                        onSelected: (selected) {
                          setState(() => selectedQuality = selected ? quality : null);
                        },
                        shape: const StadiumBorder(),
                        backgroundColor: Colors.transparent,
                        selectedColor: primaryColor.withOpacity(0.15),
                        checkmarkColor: primaryColor,
                        side: BorderSide(
                          color: selectedQuality == quality ? primaryColor : primaryColor.withOpacity(0.5),
                          width: 1.5,
                        ),
                        labelStyle: TextStyle(
                          color: selectedQuality == quality ? primaryColor : Colors.white70,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],

            const Divider(height: 32),

            Expanded(
              child: _filteredLinks.isEmpty
                  ? const Center(child: Text('لینکی یافت نشد', style: TextStyle(fontSize: 16)))
                  : ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _filteredLinks.length,
                itemBuilder: (context, index) {
                  final link = _filteredLinks[index];
                  return DownloadLinkTile(
                    link: link,
                    onTap: () => (widget.isDownload ?? true)
                      ? _launchDownload(context, link.url)
                      : openInKMPlayer(link.url),
                    icon: (widget.isDownload ?? true)
                        ? Icons.download_rounded
                        : Icons.play_arrow_rounded
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _launchDownload(BuildContext context, String url) async {
    final uri = Uri.parse(url.trim());
    if (url.isEmpty) {
      _showError(context, 'لینک دانلود نامعتبر است');
      return;
    }

    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched) {
        await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
      }
    } catch (e) {
      _showError(context, 'خطا در باز کردن لینک دانلود');
    }
  }

  void _showError(BuildContext context, String message) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red.shade700),
      );
    }
  }
}