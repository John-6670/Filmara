import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import 'trailer_playback_controller.dart';
import 'trailer_player_view.dart';

/// Fullscreen horizontal trailer player returning the last playback [Duration]
/// when closed.
class TrailerFullscreenPage extends StatefulWidget {
  final String url;
  final String title;
  final Duration initialPosition;
  final bool initialMuted;

  const TrailerFullscreenPage({
    super.key,
    required this.url,
    required this.title,
    this.initialPosition = Duration.zero,
    this.initialMuted = false,
  });

  @override
  State<TrailerFullscreenPage> createState() => _TrailerFullscreenPageState();
}

class _TrailerFullscreenPageState extends State<TrailerFullscreenPage> {
  late final TrailerPlaybackController _controller;
  bool _isDragging = false;
  double _dragValueMs = 0;
  bool _isReady = false;
  bool _hasError = false;

  bool get _isMobile =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  void initState() {
    super.initState();
    _controller = TrailerPlaybackController(
      initialPosition: widget.initialPosition,
      isPlaying: true,
      isMuted: widget.initialMuted,
    );
    if (_isMobile) {
      SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    }
  }

  @override
  void dispose() {
    if (_isMobile) {
      SystemChrome.setPreferredOrientations(DeviceOrientation.values);
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
    _controller.dispose();
    super.dispose();
  }

  void _exit() {
    Navigator.of(context).pop<Duration>(_controller.position);
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        key: const ValueKey('trailer_fullscreen_page'),
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Center(
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) => TrailerPlayerView(
                    url: widget.url,
                    isPlaying: _controller.isPlaying,
                    isMuted: _controller.isMuted,
                    controller: _controller,
                    initialPosition: widget.initialPosition,
                    onReady: () {
                      if (mounted && !_isReady) {
                        setState(() => _isReady = true);
                      }
                    },
                    onError: () {
                      if (mounted && !_hasError) {
                        setState(() => _hasError = true);
                      }
                    },
                  ),
                ),
              ),
            ),

            if (!_isReady && !_hasError)
              const Center(
                child: CircularProgressIndicator(color: AppColors.accent),
              )
            else if (_hasError)
              const Center(
                child: Text(
                  'پخش تریلر ممکن نشد',
                  style: TextStyle(
                    color: AppColors.inkSecondary,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

            // Top bar with exit/back button on the right (RTL)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xB3000000), Colors.transparent],
                    ),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        key: const ValueKey('trailer_fullscreen_back_button'),
                        tooltip: 'بازگشت',
                        icon: const Icon(
                          Icons.arrow_forward_rounded,
                          color: AppColors.inkPrimary,
                        ),
                        onPressed: _exit,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          widget.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.inkPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Bottom seek slider & controls bar
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [Color(0xCC000000), Colors.transparent],
                    ),
                  ),
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) {
                      final totalMs = _controller.duration.inMilliseconds
                          .toDouble();
                      final sliderMax = totalMs > 0 ? totalMs : 1.0;
                      final currentMs = _isDragging
                          ? _dragValueMs.clamp(0.0, sliderMax)
                          : _controller.position.inMilliseconds
                              .toDouble()
                              .clamp(0.0, sliderMax);
                      final shownPos =
                          Duration(milliseconds: currentMs.round());

                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Directionality(
                            textDirection: TextDirection.ltr,
                            child: Row(
                              children: [
                                Text(
                                  formatTrailerDuration(shownPos),
                                  style: const TextStyle(
                                    color: AppColors.inkPrimary,
                                    fontSize: 12,
                                  ),
                                ),
                                Expanded(
                                  child: SliderTheme(
                                    data: SliderTheme.of(context).copyWith(
                                      trackHeight: 3.5,
                                      thumbShape: const RoundSliderThumbShape(
                                        enabledThumbRadius: 7,
                                      ),
                                      activeTrackColor: AppColors.accent,
                                      thumbColor: AppColors.accent,
                                      inactiveTrackColor: Colors.white24,
                                    ),
                                    child: Slider(
                                      key: const ValueKey(
                                        'trailer_fullscreen_slider',
                                      ),
                                      value: currentMs,
                                      min: 0.0,
                                      max: sliderMax,
                                      onChangeStart: (v) {
                                        setState(() {
                                          _isDragging = true;
                                          _dragValueMs = v;
                                        });
                                      },
                                      onChanged: (v) {
                                        setState(() => _dragValueMs = v);
                                      },
                                      onChangeEnd: (v) {
                                        setState(() => _isDragging = false);
                                        _controller.seekTo(
                                          Duration(milliseconds: v.round()),
                                        );
                                      },
                                    ),
                                  ),
                                ),
                                Text(
                                  formatTrailerDuration(_controller.duration),
                                  style: const TextStyle(
                                    color: AppColors.inkSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Row(
                            children: [
                              IconButton(
                                tooltip: _controller.isPlaying ? 'توقف' : 'پخش',
                                icon: Icon(
                                  _controller.isPlaying
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                  color: AppColors.inkPrimary,
                                  size: 28,
                                ),
                                onPressed: _controller.togglePlay,
                              ),
                              IconButton(
                                tooltip:
                                    _controller.isMuted ? 'وصل صدا' : 'بی‌صدا',
                                icon: Icon(
                                  _controller.isMuted
                                      ? Icons.volume_off_rounded
                                      : Icons.volume_up_rounded,
                                  color: AppColors.inkPrimary,
                                  size: 24,
                                ),
                                onPressed: _controller.toggleMute,
                              ),
                              const Spacer(),
                              IconButton(
                                key: const ValueKey(
                                  'trailer_exit_fullscreen_button',
                                ),
                                tooltip: 'خروج از تمام‌صفحه',
                                icon: const Icon(
                                  Icons.fullscreen_exit_rounded,
                                  color: AppColors.inkPrimary,
                                  size: 26,
                                ),
                                onPressed: _exit,
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
