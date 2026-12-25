import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../providers/detail_provider.dart';
import '../../../../data/models/media/media_detail.dart';

class DetailActionButtons extends StatefulWidget {
  final VoidCallback onPlayPressed;
  final VoidCallback onDownloadPressed;

  const DetailActionButtons({
    super.key,
    required this.onPlayPressed,
    required this.onDownloadPressed,
  });

  @override
  State<DetailActionButtons> createState() => _DetailActionButtonsState();
}

class _DetailActionButtonsState extends State<DetailActionButtons> {
  bool _isWatched = false;
  bool _isChecking = true;

  @override
  void initState() {
    super.initState();
    _checkWatchedStatus();
  }

  Future<void> _checkWatchedStatus() async {
    final provider = context.read<DetailProvider>();
    final detail = provider.detail;
    
    if (detail == null) {
      setState(() => _isChecking = false);
      return;
    }

    try {
      final mediaId = detail.url;

      if (mediaId.isNotEmpty) {
        final watched = await provider.isWatched(mediaId);
        if (mounted) {
          setState(() {
            _isWatched = watched;
            _isChecking = false;
          });
        }
      } else {
        if (mounted) setState(() => _isChecking = false);
      }
    } catch (e) {
      if (mounted) setState(() => _isChecking = false);
    }
  }

  Future<void> _toggleWatched() async {
    final provider = context.read<DetailProvider>();
    final detail = provider.detail;
    
    if (detail == null) return;

    final mediaId = detail.url;

    if (mediaId.isEmpty) return;

    // Optimistic update
    setState(() {
      _isWatched = !_isWatched;
    });

    try {
      if (_isWatched) {
        await provider.markAsWatched(
          mediaUrl: mediaId,
          mediaTitle: detail.title,
          mediaPoster: detail.posterUrl ?? '',
          mediaType: detail.type,
        );
      } else {
        // Need to find the storage key to toggle off
        final key = mediaId;
        await provider.toggleWatched(key);
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isWatched ? 'به عنوان تماشا شده علامت‌گذاری شد' : 'علامت تماشا شده برداشته شد',
              textDirection: TextDirection.rtl,
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      // Revert on error
      if (mounted) {
        setState(() {
          _isWatched = !_isWatched;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;
    final onSurfaceColor = Theme.of(context).colorScheme.onSurface;

    return Column(
      children: [
        // Main action buttons (Download, Play)
        SizedBox(
          width: double.infinity,
          height: 45,
          child: ElevatedButton.icon(
            onPressed: widget.onDownloadPressed,
            icon: const Icon(Icons.download, size: 20),
            label: const Text(
              'دانلود',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              foregroundColor: Theme.of(context).colorScheme.onPrimary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            ),
          ),
        ),

        const SizedBox(height: 14),

        SizedBox(
          width: double.infinity,
          height: 45,
          child: OutlinedButton.icon(
            onPressed: widget.onPlayPressed,
            icon: const Icon(Icons.play_arrow, size: 20),
            label: const Text(
              'پخش',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: onSurfaceColor,
              side: BorderSide(
                color: Theme.of(context).colorScheme.outline,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Watched toggle button
        _isChecking
            ? const SizedBox(
                height: 40,
                child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
              )
            : SizedBox(
                width: double.infinity,
                height: 40,
                child: OutlinedButton.icon(
                  onPressed: _toggleWatched,
                  icon: Icon(
                    _isWatched ? Icons.check_circle : Icons.check_circle_outline,
                    size: 20,
                  ),
                  label: Text(
                    _isWatched ? 'تماشا شده' : 'علامت‌گذاری به عنوان تماشا شده',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _isWatched 
                        ? Colors.green 
                        : onSurfaceColor,
                    side: BorderSide(
                      color: _isWatched 
                          ? Colors.green 
                          : Theme.of(context).colorScheme.outline,
                      width: 1.5,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    backgroundColor: _isWatched 
                        ? Colors.green.withOpacity(0.1) 
                        : Colors.transparent,
                  ),
                ),
              ),
      ],
    );
  }
}