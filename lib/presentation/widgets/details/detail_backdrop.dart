import 'dart:async';
import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/services/app_settings_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/share_utils.dart';
import '../../../core/utils/utils.dart';
import '../../../data/models/media/media_detail.dart';
import '../../../providers/app_settings_provider.dart';
import '../../../providers/player_scan_provider.dart';
import 'trailer_fullscreen_page.dart';
import 'trailer_playback_controller.dart';
import 'trailer_player_view.dart';

class DetailBackdrop extends StatefulWidget {
  final MediaDetail movie;
  final bool isLoading;
  final bool isCollapsed;
  final double? expandedHeight;

  const DetailBackdrop({
    super.key,
    required this.movie,
    this.isLoading = false,
    this.isCollapsed = false,
    this.expandedHeight,
  });

  @override
  State<DetailBackdrop> createState() => _DetailBackdropState();
}

class _DetailBackdropState extends State<DetailBackdrop>
    with WidgetsBindingObserver {
  final TrailerPlaybackController _trailerController =
      TrailerPlaybackController();
  Timer? _autoStartTimer;
  bool _trailerMounted = false;
  bool _trailerReady = false;
  bool _trailerFailed = false;
  bool _isDraggingSlider = false;
  double _dragValueMs = 0;
  bool _wasAutoTriggered = false;
  bool _appInBackground = false;
  String? _activeTrailerUrl;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncTrailerSetup();
  }

  @override
  void didUpdateWidget(covariant DetailBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.movie.trailerUrl != widget.movie.trailerUrl ||
        oldWidget.isLoading != widget.isLoading) {
      _resetTrailerState();
      _syncTrailerSetup();
    } else if (oldWidget.isCollapsed != widget.isCollapsed) {
      setState(() {});
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final inBg = state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden;
    if (inBg != _appInBackground) {
      setState(() {
        _appInBackground = inBg;
      });
    }
  }

  void _resetTrailerState() {
    _autoStartTimer?.cancel();
    _autoStartTimer = null;
    _trailerMounted = false;
    _trailerReady = false;
    _trailerFailed = false;
    _wasAutoTriggered = false;
    _activeTrailerUrl = null;
    _trailerController.setPlaying(false);
    _trailerController.updateProgress(Duration.zero, Duration.zero);
  }

  void _syncTrailerSetup() {
    final settings = Provider.of<AppSettingsProvider?>(context, listen: false);
    final autoStream = settings?.autoStreamTrailer ?? true;
    final startMuted = settings?.trailerStartMuted ?? true;
    final url = widget.movie.trailerUrl?.trim();

    if (widget.isLoading || url == null || url.isEmpty) {
      return;
    }

    if (_activeTrailerUrl != url) {
      _activeTrailerUrl = url;
      _trailerController.setMuted(startMuted);
    }

    if (autoStream && !_wasAutoTriggered && !_trailerMounted && !_trailerFailed) {
      _wasAutoTriggered = true;
      _autoStartTimer?.cancel();
      _autoStartTimer = Timer(const Duration(milliseconds: 500), () {
        if (!mounted) return;
        _trailerController.setPlaying(true);
        setState(() {
          _trailerMounted = true;
        });
      });
    }
  }

  void _startManualTrailer() {
    final settings = Provider.of<AppSettingsProvider?>(context, listen: false);
    _trailerController.setMuted(settings?.trailerStartMuted ?? true);
    _trailerController.setPlaying(true);
    setState(() {
      _trailerFailed = false;
      _trailerMounted = true;
    });
  }

  Future<void> _openFullscreen(String trailerUrl) async {
    final wasPlaying = _trailerController.isPlaying;
    _trailerController.setPlaying(false);
    final returnedPos = await Navigator.of(context).push<Duration>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => TrailerFullscreenPage(
          url: trailerUrl,
          title: widget.movie.title,
          initialPosition: _trailerController.position,
          initialMuted: _trailerController.isMuted,
        ),
      ),
    );
    if (!mounted) return;
    if (returnedPos != null) {
      _trailerController.seekTo(returnedPos);
    }
    if (wasPlaying) {
      _trailerController.setPlaying(true);
    }
  }

  @override
  void dispose() {
    _autoStartTimer?.cancel();
    _trailerController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = Provider.of<AppSettingsProvider?>(context);
    final autoStream = settings?.autoStreamTrailer ?? true;

    if (widget.isLoading) {
      return SliverAppBar(
        expandedHeight: widget.expandedHeight ?? 280,
        pinned: true,
        backgroundColor: AppColors.canvas,
        automaticallyImplyLeading: false,
        toolbarHeight: 62,
        flexibleSpace: FlexibleSpaceBar(
          background: Shimmer.fromColors(
            baseColor: AppColors.surface,
            highlightColor: AppColors.surfaceElevated,
            child: Container(color: AppColors.surface),
          ),
        ),
      );
    }

    final heroImage = (widget.movie.backdropUrl != null &&
            widget.movie.backdropUrl!.isNotEmpty)
        ? widget.movie.backdropUrl!
        : (widget.movie.posterUrl ?? '');
    final trailerUrl = widget.movie.trailerUrl?.trim();
    final hasTrailer = trailerUrl != null && trailerUrl.isNotEmpty;

    return SliverAppBar(
      expandedHeight: widget.expandedHeight ?? 290,
      pinned: true,
      backgroundColor: AppColors.canvas,
      surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false,
      toolbarHeight: 62,
      leadingWidth: 68,
      leading: Padding(
        padding: const EdgeInsetsDirectional.only(start: 16, top: 8, bottom: 8),
        child: _FrostedCircleButton(
          key: const ValueKey('detail_back_button'),
          icon: Icons.arrow_forward_rounded,
          tooltip: 'بازگشت',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      actions: [
        Padding(
          padding: const EdgeInsetsDirectional.only(end: 16, top: 8, bottom: 8),
          child: _FrostedCircleButton(
            key: const ValueKey('detail_share_button'),
            icon: Icons.share_rounded,
            tooltip: 'اشتراک‌گذاری',
            onPressed: () => shareMediaCard(context, widget.movie),
          ),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            if (heroImage.isNotEmpty)
              CachedNetworkImage(
                imageUrl: heroImage,
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
                placeholder: (_, _) => Container(color: AppColors.surface),
                errorWidget: (_, _, _) => Container(color: AppColors.surface),
              )
            else
              Container(color: AppColors.surface),

            // Trailer video layer (crossfades in when ready)
            if (hasTrailer && _trailerMounted && !_trailerFailed)
              AnimatedOpacity(
                opacity: _trailerReady ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 400),
                child: AnimatedBuilder(
                  animation: _trailerController,
                  builder: (context, _) {
                    final effectivePlaying = _trailerController.isPlaying &&
                        !widget.isCollapsed &&
                        !_appInBackground;
                    return TrailerPlayerView(
                      url: trailerUrl,
                      isPlaying: effectivePlaying,
                      isMuted: _trailerController.isMuted,
                      controller: _trailerController,
                      onReady: () {
                        if (mounted && !_trailerReady) {
                          setState(() => _trailerReady = true);
                        }
                      },
                      onError: () {
                        if (mounted && !_trailerFailed) {
                          _trailerController.setPlaying(false);
                          setState(() {
                            _trailerFailed = true;
                            _trailerReady = false;
                          });
                        }
                      },
                    );
                  },
                ),
              ),

            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x66080B0E),
                    Colors.transparent,
                    Color(0xBB080B0E),
                    AppColors.canvas,
                  ],
                  stops: [0.0, 0.35, 0.76, 1.0],
                ),
              ),
            ),

            // Manual trailer play pill when auto-stream is disabled or Windows fallback
            if (hasTrailer &&
                ((!autoStream && !_trailerMounted) ||
                    (!kIsWeb &&
                        defaultTargetPlatform == TargetPlatform.windows &&
                        _trailerFailed)))
              Positioned(
                left: 16,
                bottom: 18,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                        child: Material(
                          key: const ValueKey('trailer_manual_play_button'),
                          color: AppColors.surface.withValues(alpha: 0.78),
                          shape: StadiumBorder(
                            side: BorderSide(
                              color: AppColors.accent.withValues(alpha: 0.55),
                            ),
                          ),
                          child: InkWell(
                            customBorder: const StadiumBorder(),
                            onTap: (!kIsWeb &&
                                    defaultTargetPlatform ==
                                        TargetPlatform.windows &&
                                    _trailerFailed)
                                ? () {
                                    final choice =
                                        Provider.of<AppSettingsProvider?>(
                                              context,
                                              listen: false,
                                            )?.externalPlayer ??
                                            const PlayerChoice.ask();
                                    final scanned =
                                        Provider.of<PlayerScanProvider?>(
                                              context,
                                              listen: false,
                                            )?.players ??
                                            const [];
                                    openVideoInExternalPlayer(
                                      context,
                                      trailerUrl,
                                      choice: choice,
                                      scannedPlayers: scanned,
                                    );
                                  }
                                : _startManualTrailer,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.play_arrow_rounded,
                                    color: AppColors.accent,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    (!kIsWeb &&
                                            defaultTargetPlatform ==
                                                TargetPlatform.windows &&
                                            _trailerFailed)
                                        ? 'پخش تریلر در پخش‌کننده خارجی'
                                        : 'پخش تریلر',
                                    style: const TextStyle(
                                      color: AppColors.inkPrimary,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _FrostedCircleButton(
                      key: const ValueKey('trailer_fullscreen_button'),
                      size: 38,
                      iconSize: 20,
                      icon: Icons.fullscreen_rounded,
                      tooltip: 'تمام‌صفحه',
                      onPressed: () => _openFullscreen(trailerUrl),
                    ),
                  ],
                ),
              ),

            // Frosted playback controls + seek slider when trailer is active
            if (hasTrailer && _trailerMounted && _trailerReady && !_trailerFailed)
              Positioned(
                left: 14,
                right: 14,
                bottom: 12,
                child: AnimatedBuilder(
                  animation: _trailerController,
                  builder: (context, _) {
                    final totalMs = _trailerController.duration.inMilliseconds
                        .toDouble();
                    final sliderMax = totalMs > 0 ? totalMs : 1.0;
                    final currentMs = _isDraggingSlider
                        ? _dragValueMs.clamp(0.0, sliderMax)
                        : _trailerController.position.inMilliseconds
                            .toDouble()
                            .clamp(0.0, sliderMax);
                    final shownPos =
                        Duration(milliseconds: currentMs.round());

                    return Row(
                      children: [
                        _FrostedCircleButton(
                          size: 36,
                          iconSize: 18,
                          icon: _trailerController.isMuted
                              ? Icons.volume_off_rounded
                              : Icons.volume_up_rounded,
                          tooltip: _trailerController.isMuted
                              ? 'وصل صدا'
                              : 'بی‌صدا',
                          onPressed: _trailerController.toggleMute,
                        ),
                        const SizedBox(width: 6),
                        _FrostedCircleButton(
                          size: 36,
                          iconSize: 19,
                          icon: _trailerController.isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          tooltip: _trailerController.isPlaying
                              ? 'توقف'
                              : 'پخش',
                          onPressed: _trailerController.togglePlay,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Directionality(
                            textDirection: TextDirection.ltr,
                            child: Row(
                              children: [
                                Text(
                                  formatTrailerDuration(shownPos),
                                  style: const TextStyle(
                                    color: AppColors.inkPrimary,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Expanded(
                                  child: SliderTheme(
                                    data: SliderTheme.of(context).copyWith(
                                      trackHeight: 3,
                                      thumbShape: const RoundSliderThumbShape(
                                        enabledThumbRadius: 6,
                                      ),
                                      overlayShape:
                                          const RoundSliderOverlayShape(
                                        overlayRadius: 12,
                                      ),
                                      activeTrackColor: AppColors.accent,
                                      thumbColor: AppColors.accent,
                                      inactiveTrackColor: Colors.white24,
                                    ),
                                    child: Slider(
                                      key: const ValueKey('trailer_seek_slider'),
                                      value: currentMs,
                                      min: 0.0,
                                      max: sliderMax,
                                      onChangeStart: (v) {
                                        setState(() {
                                          _isDraggingSlider = true;
                                          _dragValueMs = v;
                                        });
                                      },
                                      onChanged: (v) {
                                        setState(() => _dragValueMs = v);
                                      },
                                      onChangeEnd: (v) {
                                        setState(() => _isDraggingSlider = false);
                                        _trailerController.seekTo(
                                          Duration(milliseconds: v.round()),
                                        );
                                      },
                                    ),
                                  ),
                                ),
                                Text(
                                  formatTrailerDuration(
                                    _trailerController.duration,
                                  ),
                                  style: const TextStyle(
                                    color: AppColors.inkSecondary,
                                    fontSize: 10.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        _FrostedCircleButton(
                          key: const ValueKey('trailer_fullscreen_button'),
                          size: 36,
                          iconSize: 19,
                          icon: Icons.fullscreen_rounded,
                          tooltip: 'تمام‌صفحه',
                          onPressed: () => _openFullscreen(trailerUrl),
                        ),
                      ],
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FrostedCircleButton extends StatelessWidget {
  final IconData icon;
  final String? tooltip;
  final VoidCallback onPressed;
  final double size;
  final double iconSize;

  const _FrostedCircleButton({
    super.key,
    required this.icon,
    this.tooltip,
    required this.onPressed,
    this.size = 44,
    this.iconSize = 22,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Material(
            color: AppColors.surface.withValues(alpha: 0.72),
            shape: CircleBorder(
              side: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
            ),
            child: IconButton(
              padding: EdgeInsets.zero,
              tooltip: tooltip,
              icon: Icon(
                icon,
                color: AppColors.inkPrimary,
                size: iconSize,
              ),
              onPressed: onPressed,
            ),
          ),
        ),
      ),
    );
  }
}
