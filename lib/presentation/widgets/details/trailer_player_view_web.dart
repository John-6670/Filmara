import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

import 'trailer_playback_controller.dart';

/// Inline HTML5 `<video>` trailer backdrop for Flutter Web.
class TrailerPlayerView extends StatefulWidget {
  final String url;
  final bool isPlaying;
  final bool isMuted;
  final TrailerPlaybackController? controller;
  final Duration? initialPosition;
  final VoidCallback? onReady;
  final VoidCallback? onError;

  const TrailerPlayerView({
    super.key,
    required this.url,
    required this.isPlaying,
    required this.isMuted,
    this.controller,
    this.initialPosition,
    this.onReady,
    this.onError,
  });

  @override
  State<TrailerPlayerView> createState() => _TrailerPlayerViewState();
}

class _TrailerPlayerViewState extends State<TrailerPlayerView> {
  static int _viewCounter = 0;
  late final String _viewType;
  web.HTMLVideoElement? _video;
  bool _readyNotified = false;
  bool _initialSeekApplied = false;

  @override
  void initState() {
    super.initState();
    _viewType = 'filmara-trailer-${_viewCounter++}';
    widget.controller?.onSeekRequested = _seekVideo;

    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int _) {
      final video = web.HTMLVideoElement()
        ..src = widget.url
        ..loop = true
        ..muted = widget.isMuted
        ..autoplay = widget.isPlaying
        ..playsInline = true
        ..controls = false;
      video.style
        ..width = '100%'
        ..height = '100%'
        ..objectFit = 'cover'
        ..pointerEvents = 'none'
        ..border = 'none';

      video.addEventListener(
        'loadedmetadata',
        ((web.Event _) {
          if (!mounted) return;
          final initial = widget.initialPosition;
          if (!_initialSeekApplied && initial != null && initial > Duration.zero) {
            _initialSeekApplied = true;
            try {
              video.currentTime = initial.inMilliseconds / 1000.0;
            } catch (_) {}
          }
          _reportProgress(video);
        }).toJS,
      );

      video.addEventListener(
        'timeupdate',
        ((web.Event _) {
          if (mounted) _reportProgress(video);
        }).toJS,
      );

      video.addEventListener(
        'canplay',
        ((web.Event _) {
          if (!_readyNotified && mounted) {
            _readyNotified = true;
            widget.onReady?.call();
          }
        }).toJS,
      );

      video.addEventListener(
        'error',
        ((web.Event _) {
          if (mounted) widget.onError?.call();
        }).toJS,
      );

      _video = video;
      return video;
    });
  }

  void _reportProgress(web.HTMLVideoElement video) {
    final controller = widget.controller;
    if (controller == null) return;
    final durSec = video.duration;
    final posSec = video.currentTime;
    final duration = (durSec.isFinite && durSec > 0)
        ? Duration(milliseconds: (durSec * 1000).round())
        : Duration.zero;
    final position = (posSec.isFinite && posSec >= 0)
        ? Duration(milliseconds: (posSec * 1000).round())
        : Duration.zero;
    controller.updateProgress(position, duration);
  }

  void _seekVideo(Duration target) {
    final video = _video;
    if (video == null) return;
    try {
      video.currentTime = target.inMilliseconds / 1000.0;
    } catch (_) {}
  }

  @override
  void didUpdateWidget(covariant TrailerPlayerView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      if (oldWidget.controller?.onSeekRequested == _seekVideo) {
        oldWidget.controller?.onSeekRequested = null;
      }
      widget.controller?.onSeekRequested = _seekVideo;
    }

    final video = _video;
    if (video == null) return;

    if (oldWidget.isMuted != widget.isMuted) {
      video.muted = widget.isMuted;
    }
    if (oldWidget.isPlaying != widget.isPlaying) {
      if (widget.isPlaying) {
        video.play();
      } else {
        video.pause();
      }
    }
  }

  @override
  void dispose() {
    if (widget.controller?.onSeekRequested == _seekVideo) {
      widget.controller?.onSeekRequested = null;
    }
    try {
      _video?.pause();
      _video?.src = '';
    } catch (_) {}
    _video = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return HtmlElementView(viewType: _viewType);
  }
}
