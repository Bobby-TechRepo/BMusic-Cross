import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';

import '../data/models/song.dart';
import 'audio_engine.dart';
import 'sound_settings.dart';
import 'transitions.dart';

enum _Phase { idle, prepared, fading }

/// Adds crossfading to an engine by using two of them, like the two decks of a DJ: near the end
/// of a song the next one starts on the other deck, and the two change places.
///
/// The second deck is only created once a crossfade is needed.
class TransitionEngine implements AudioEngine {
  TransitionEngine(this._createEngine) {
    _active = _first;
    _listen(_first);
  }

  static const _tick = Duration(milliseconds: 40);

  /// The next song is loaded this long before its crossfade, so it can start at once.
  static const _prepareLead = Duration(seconds: 4);

  final AudioEngine Function() _createEngine;
  late final AudioEngine _first = _createEngine();
  final _events = StreamController<EngineEvent>.broadcast(sync: true);
  final _subscriptions = <StreamSubscription<EngineEvent>>[];

  /// The engine playing the current song.
  late AudioEngine _active;

  /// The other one: loading the next song, or fading out the last one.
  AudioEngine? _other;

  _Phase _phase = _Phase.idle;
  Timer? _timer;
  Song? _next;
  Duration _crossfade = Duration.zero;
  bool _playing = false;
  bool _prepareFailed = false;
  double _volume = 1;
  double _speed = 1;
  SoundProfile _sound = const SoundProfile();

  final _fadeClock = clock.stopwatch();
  Duration _fadeLength = Duration.zero;
  double _outgoingVolume = 1;

  @override
  Stream<EngineEvent> get events => _events.stream;

  @override
  Duration get position => _active.position;

  @override
  Duration? get duration => _active.duration;

  @override
  ValueListenable<SoundSupport> get soundSupport => _first.soundSupport;

  void _listen(AudioEngine engine) =>
      _subscriptions.add(engine.events.listen((event) => _onEvent(engine, event)));

  void _onEvent(AudioEngine engine, EngineEvent event) {
    if (!identical(engine, _active)) {
      if (event is PlaybackFailed && _phase == _Phase.prepared) _prepareFailed = true;
      return;
    }
    if (event is PlayingChanged) {
      _playing = event.playing;
      _updateTimer();
    }
    // The song ended without its crossfade (its length was unknown, or the next file would not
    // open in time): go straight on.
    if (event is Completed && _next != null) {
      final next = _next!;
      _endTransition();
      _next = null;
      _active.setVolume(_volume);
      _active.load(next, play: true);
      _events.add(const AdvancedToNext());
      return;
    }
    _events.add(event);
  }

  void _updateTimer() {
    final needed =
        _playing && (_phase != _Phase.idle || (_next != null && _crossfade > Duration.zero));
    if (needed) {
      _timer ??= Timer.periodic(_tick, (_) => _onTick());
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  void _onTick() {
    if (_phase == _Phase.fading) {
      final progress = _fadeClock.elapsedMicroseconds / _fadeLength.inMicroseconds;
      if (progress >= 1) return _endTransition();
      _active.setVolume(_volume * crossfadeInVolume(progress));
      _other!.setVolume(_outgoingVolume * crossfadeOutVolume(progress));
      return;
    }
    final next = _next;
    final length = _active.duration;
    if (next == null || length == null || _crossfade <= Duration.zero) return;
    final overlap = crossfadeLength(_crossfade, length);
    if (overlap < minCrossfade) return;
    // In real time: at double speed the song ends twice as soon.
    final left = (length - _active.position) * (1 / _speed);
    if (_phase == _Phase.idle) {
      if (left <= overlap + _prepareLead && left > Duration.zero) _prepare(next);
    } else if (left > overlap + _prepareLead * 2) {
      _endTransition(); // The listener went back; prepare again later.
    } else if (left <= overlap && !_prepareFailed) {
      _start(left < overlap ? left : overlap);
    }
  }

  void _prepare(Song song) {
    var other = _other;
    if (other == null) {
      other = _other = _createEngine();
      _listen(other);
      other.setSound(_sound);
    }
    _phase = _Phase.prepared;
    _prepareFailed = false;
    other
      ..setVolume(0)
      ..setSpeed(_speed)
      ..load(song, play: false);
  }

  void _start(Duration length) {
    if (length < minCrossfade) return;
    final incoming = _other!;
    _other = _active;
    _active = incoming;
    _outgoingVolume = _volume;
    _fadeLength = length;
    _fadeClock
      ..reset()
      ..start();
    _phase = _Phase.fading;
    _next = null;
    incoming.play();
    _events.add(const AdvancedToNext());
  }

  /// Ends an overlap at once, or forgets a prepared song.
  void _endTransition() {
    if (_phase == _Phase.idle) return;
    final wasFading = _phase == _Phase.fading;
    _phase = _Phase.idle;
    _fadeClock.stop();
    _other?.stop();
    if (wasFading) _active.setVolume(_volume);
    _updateTimer();
  }

  @override
  Future<void> load(Song song, {Duration position = Duration.zero, required bool play}) {
    _endTransition();
    _next = null;
    return _active.load(song, position: position, play: play);
  }

  @override
  Future<void> setNext(Song? song, {Duration crossfade = Duration.zero}) async {
    if (_phase == _Phase.prepared && (song?.id != _next?.id || crossfade <= Duration.zero)) {
      _endTransition();
    }
    _next = null;
    final overlaps = song != null && crossfade > Duration.zero;
    if (overlaps) _next = song;
    _crossfade = overlaps ? crossfade : Duration.zero;
    _updateTimer();
    await _active.setNext(overlaps ? null : song);
  }

  @override
  Future<void> play() => _active.play();

  @override
  Future<void> pause() {
    if (_phase == _Phase.fading) _endTransition();
    return _active.pause();
  }

  @override
  Future<void> seek(Duration position) {
    if (_phase == _Phase.fading) _endTransition();
    return _active.seek(position);
  }

  @override
  Future<void> stop() {
    _endTransition();
    _next = null;
    return _active.stop();
  }

  @override
  Future<void> setVolume(double volume) async {
    _volume = volume;
    if (_phase != _Phase.fading) await _active.setVolume(volume);
  }

  @override
  Future<void> setSpeed(double speed) async {
    _speed = speed;
    await _active.setSpeed(speed);
    await _other?.setSpeed(speed);
  }

  @override
  Future<void> setSound(SoundProfile profile) async {
    _sound = profile;
    await _active.setSound(profile);
    await _other?.setSound(profile);
  }

  @override
  Future<void> dispose() async {
    _timer?.cancel();
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await _events.close();
    await _active.dispose();
    await _other?.dispose();
  }
}
