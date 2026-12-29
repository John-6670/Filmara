import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../../core/utils/trailer_diagnostics.dart';
import 'trailer_playback_controller.dart';

/// Native inline trailer video view backed by `video_player` on
/// Android, iOS, and macOS. Falls back silently to [onError] on unsupported
/// desktop platforms so [DetailBackdrop] keeps showing the static image.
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
  Map<String, String> get _headers => <String, String>{
        'User-Agent': defaultTargetPlatform == TargetPlatform.windows
            ? 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36'
            : 'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
      };

  VideoPlayerController? _vpController;
  bool _initialized = false;
  bool _errorNotified = false;
  bool _readyNotified = false;
  int _initGeneration = 0;

  bool get _isSupportedPlatform =>
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.macOS ||
      defaultTargetPlatform == TargetPlatform.windows;

  @override
  void initState() {
    super.initState();
    widget.controller?.onSeekRequested = _seekVideo;
    if (!_isSupportedPlatform) {
      _notifyErrorLater();
      return;
    }
    _initController();
  }

  void _notifyErrorLater() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_errorNotified) {
        _errorNotified = true;
        widget.onError?.call();
      }
    });
  }

  Future<void> _initController() async {
    final generation = ++_initGeneration;
    _errorNotified = false;
    _readyNotified = false;
    _initialized = false;
    _disposeVpController();

    final uri = Uri.tryParse(widget.url.trim());
    if (uri == null || !(uri.isScheme('http') || uri.isScheme('https'))) {
      TrailerDiagnostics.record('آدرس تریلر نامعتبر است: ${widget.url}');
      _notifyErrorLater();
      return;
    }

    final controller = VideoPlayerController.networkUrl(
      uri,
      httpHeaders: _headers,
    );
    _vpController = controller;

    try {
      await controller.initialize();
      if (!mounted || generation != _initGeneration) {
        await controller.dispose();
        return;
      }

      await controller.setLooping(true);
      await controller.setVolume(widget.isMuted ? 0.0 : 1.0);
      final initial = widget.initialPosition;
      if (initial != null && initial > Duration.zero) {
        await controller.seekTo(initial);
      }

      controller.addListener(_onVideoUpdated);

      if (widget.isPlaying) {
        await controller.play();
      }

      if (!mounted || generation != _initGeneration) return;
      TrailerDiagnostics.clear();
      setState(() {
        _initialized = true;
      });
      _onVideoUpdated();
      if (!_readyNotified) {
        _readyNotified = true;
        widget.onReady?.call();
      }
    } catch (e) {
      debugPrint('TrailerPlayerView init failed: $e');
      TrailerDiagnostics.record('خطا در بارگذاری تریلر: $e');
      if (identical(_vpController, controller)) {
        _vpController = null;
      }
      if (mounted && generation == _initGeneration && !_errorNotified) {
        _errorNotified = true;
        widget.onError?.call();
      }
      unawaited(controller.dispose().catchError((_) {}));
    }
  }

  void _onVideoUpdated() {
    final controller = _vpController;
    if (controller == null || !mounted) return;
    final value = controller.value;
    if (value.hasError) {
      TrailerDiagnostics.record(
        'خطای پخش تریلر: ${value.errorDescription ?? 'unknown'}',
      );
      if (!_errorNotified) {
        _errorNotified = true;
        widget.onError?.call();
      }
      return;
    }
    widget.controller?.updateProgress(value.position, value.duration);
  }

  void _seekVideo(Duration target) {
    final controller = _vpController;
    if (controller == null || !_initialized) return;
    controller.seekTo(target);
  }

  void _disposeVpController() {
    final controller = _vpController;
    _vpController = null;
    if (controller == null) return;
    try {
      controller.removeListener(_onVideoUpdated);
      controller.dispose();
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

    if (oldWidget.url != widget.url) {
      if (_isSupportedPlatform) {
        _initController();
      } else {
        _notifyErrorLater();
      }
      return;
    }

    final controller = _vpController;
    if (controller == null || !_initialized) return;

    if (oldWidget.isMuted != widget.isMuted) {
      controller.setVolume(widget.isMuted ? 0.0 : 1.0);
    }
    if (oldWidget.isPlaying != widget.isPlaying) {
      if (widget.isPlaying) {
        controller.play();
      } else {
        controller.pause();
      }
    }
  }

  @override
  void dispose() {
    _initGeneration++;
    if (widget.controller?.onSeekRequested == _seekVideo) {
      widget.controller?.onSeekRequested = null;
    }
    _disposeVpController();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _vpController;
    if (!_initialized || controller == null) {
      return const SizedBox.shrink();
    }

    final size = controller.value.size;
    if (size.width > 0 && size.height > 0) {
      return ClipRect(
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: size.width,
            height: size.height,
            child: VideoPlayer(controller),
          ),
        ),
      );
    }

    return VideoPlayer(controller);
  }
}
