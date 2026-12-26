import 'package:flutter/foundation.dart';

class TrailerPlaybackController extends ChangeNotifier {
  Duration _position;
  Duration _duration = Duration.zero;
  bool _isPlaying;
  bool _isMuted;

  /// Platform video view binds this callback to perform actual seeking.
  void Function(Duration target)? onSeekRequested;

  TrailerPlaybackController({
    Duration initialPosition = Duration.zero,
    bool isPlaying = false,
    bool isMuted = true,
  })  : _position = initialPosition,
        _isPlaying = isPlaying,
        _isMuted = isMuted;

  Duration get position => _position;
  Duration get duration => _duration;
  bool get isPlaying => _isPlaying;
  bool get isMuted => _isMuted;

  void updateProgress(Duration position, Duration duration) {
    final safeDuration = duration.isNegative ? Duration.zero : duration;
    final clampedPos = position.isNegative
        ? Duration.zero
        : (safeDuration > Duration.zero && position > safeDuration
            ? safeDuration
            : position);
    if (clampedPos == _position && safeDuration == _duration) return;
    _position = clampedPos;
    _duration = safeDuration;
    notifyListeners();
  }

  void seekTo(Duration target) {
    Duration clamped = target.isNegative ? Duration.zero : target;
    if (_duration > Duration.zero && clamped > _duration) {
      clamped = _duration;
    }
    _position = clamped;
    onSeekRequested?.call(clamped);
    notifyListeners();
  }

  void setPlaying(bool value) {
    if (_isPlaying == value) return;
    _isPlaying = value;
    notifyListeners();
  }

  void togglePlay() => setPlaying(!_isPlaying);

  void setMuted(bool value) {
    if (_isMuted == value) return;
    _isMuted = value;
    notifyListeners();
  }

  void toggleMute() => setMuted(!_isMuted);
}

String formatTrailerDuration(Duration d) {
  final safe = d.isNegative ? Duration.zero : d;
  final totalSeconds = safe.inSeconds;
  final minutes = totalSeconds ~/ 60;
  final seconds = totalSeconds % 60;
  return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
}
