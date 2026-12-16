import 'dart:math';

/// Decides when a song counts as played: after half of it or 30 seconds of real listening,
/// whichever is shorter. Jumps larger than the polling step (seeks) do not count.
class PlayCountTracker {
  PlayCountTracker({this.minListenMs = 30000});

  final int minListenMs;
  int _durationMs = 0;
  int _listenedMs = 0;
  int _lastPositionMs = 0;
  bool _active = false;

  int get thresholdMs => _durationMs > 0 ? min(minListenMs, _durationMs ~/ 2) : minListenMs;

  void start(int durationMs, int positionMs) {
    _durationMs = max(0, durationMs);
    _listenedMs = 0;
    _lastPositionMs = positionMs;
    _active = true;
  }

  void reset() => _active = false;

  /// Call regularly while playing. Returns true once, when the song reaches the threshold.
  bool onProgress(int positionMs, {int maxStepMs = 3000}) {
    if (!_active) return false;
    final step = positionMs - _lastPositionMs;
    _lastPositionMs = positionMs;
    if (step > 0 && step <= maxStepMs) _listenedMs += step;
    if (_listenedMs < thresholdMs) return false;
    _active = false;
    return true;
  }
}
