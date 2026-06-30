import 'package:flutter/material.dart';

import '../../../data/models/media_detail.dart';
import '../../../data/repositories/media_repository_impl.dart';
import '../../widgets/details/detail_backdrop.dart';
import '../../widgets/details/detail_info_row.dart';
import '../../widgets/details/detail_action_buttons.dart';
import '../../widgets/details/detail_description.dart';
import '../../widgets/details/detail_cast.dart';
import '../../widgets/details/download_bottom_sheet.dart';

class MovieDetailScreen extends StatefulWidget {
  final String movieUrl;
  final String title;

  const MovieDetailScreen({
    super.key,
    required this.movieUrl,
    required this.title,
  });

  @override
  State<MovieDetailScreen> createState() => _MovieDetailScreenState();
}

class _MovieDetailScreenState extends State<MovieDetailScreen> {
  MediaDetail? detail;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    final repo = MediaRepositoryImpl();
    final data = await repo.getMediaDetail(widget.movieUrl);
    setState(() {
      detail = data;
      isLoading = false;
    });
  }

  void _showDownloadDialog() {
    if (detail == null) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DownloadBottomSheet(detail: detail!),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final media = detail!;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          DetailBackdrop(movie: media),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DetailInfoRow(movie: media),
                  const SizedBox(height: 24),
                  DetailActionButtons(
                    onPlayPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Player is mock for now')),
                      );
                    },
                    onDownloadPressed: _showDownloadDialog,
                  ),
                  const SizedBox(height: 28),
                  DetailDescription(synopsis: media.synopsis),
                  const SizedBox(height: 28),
                  DetailCast(cast: media.cast),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}