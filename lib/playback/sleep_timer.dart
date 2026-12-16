import 'package:flutter/foundation.dart';

enum SleepTimerMode { off, counting, endOfTrack }

/// The sleep timer's state. [PlayerController] watches it and stops playback.
class SleepTimer extends ChangeNotifier {
  SleepTimer({int Function()? clock}) : _clock = clock ?? _monotonicClock();

  /// Length of the volume fade before the timer stops playback.
  static const fadeMs = 10000;

  final int Function() _clock;
  SleepTimerMode _mode = SleepTimerMode.off;
  int _endsAt = 0;

  SleepTimerMode get mode => _mode;

  static int Function() _monotonicClock() {
    final watch = Stopwatch()..start();
    return () => watch.elapsedMilliseconds;
  }

  void start(int minutes) {
    _mode = SleepTimerMode.counting;
    _endsAt = _clock() + minutes * 60000;
    notifyListeners();
  }

  void extend(int minutes) {
    if (_mode != SleepTimerMode.counting) return start(minutes);
    _endsAt += minutes * 60000;
    notifyListeners();
  }

  void stopAfterCurrentTrack() {
    _mode = SleepTimerMode.endOfTrack;
    notifyListeners();
  }

  void cancel() {
    if (_mode == SleepTimerMode.off) return;
    _mode = SleepTimerMode.off;
    notifyListeners();
  }

  /// Time left on a countdown, never negative; null when not counting.
  int? get remainingMs {
    if (_mode != SleepTimerMode.counting) return null;
    final left = _endsAt - _clock();
    return left < 0 ? 0 : left;
  }

  bool get isExpired => remainingMs == 0;

  /// 1 until the last [fadeMs] of a countdown, then falling to 0.
  double get volumeFactor {
    final left = remainingMs;
    return left == null ? 1 : (left / fadeMs).clamp(0, 1).toDouble();
  }
}
