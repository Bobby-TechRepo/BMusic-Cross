import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../data/models/song.dart';
import '../platform/android_bridge.dart';
import 'audio_engine.dart';
import 'sound_settings.dart';

/// Android playback through ExoPlayer, like the original app. just_audio takes care of audio
/// focus: calls pause the music, and so does unplugging headphones.
class JustAudioEngine implements AudioEngine {
  JustAudioEngine() {
    _subscriptions = [
      _player.playingStream.listen((playing) => _events.add(PlayingChanged(playing))),
      _player.processingStateStream.listen(_onState),
      _player.durationStream.listen((_) => _events.add(const DurationChanged())),
      _player.currentIndexStream.listen(_onIndex),
      _player.androidAudioSessionIdStream.listen(_onSession),
      _player.errorStream.listen((error) => _fail(error.message ?? 'Error ${error.code}')),
    ];
    _ready = AudioSession.instance.then(
      (session) => session.configure(const AudioSessionConfiguration.music()),
    );
  }

  final _player = AudioPlayer();
  final _events = StreamController<EngineEvent>.broadcast();
  late final List<StreamSubscription<Object?>> _subscriptions;
  late final Future<void> _ready;

  Future<void> _tail = Future.value();
  int _loadId = 0;
  bool _loading = false;
  bool _failed = false;
  bool _hasNext = false;
  int? _session;
  SoundProfile _sound = const SoundProfile();

  @override
  Stream<EngineEvent> get events => _events.stream;

  @override
  Duration get position => _player.position;

  @override
  Duration? get duration => _player.duration;

  static AudioSource _source(Song song) =>
      AudioSource.uri(Uri.parse(song.uri ?? 'content://media/external/audio/media/${song.id}'));

  Future<void> _run(Future<void> Function() command) {
    return _tail = _tail.then((_) => _ready).then((_) => command()).catchError((Object error) {
      debugPrint('Player command failed: $error');
    });
  }

  @override
  Future<void> load(Song song, {Duration position = Duration.zero, required bool play}) {
    final id = ++_loadId;
    _loading = true;
    _hasNext = false;
    return _run(() async {
      if (id != _loadId) return;
      _failed = false;
      try {
        await _player.setAudioSources([_source(song)], initialPosition: position);
      } on PlayerInterruptedException {
        return; // A newer song was chosen meanwhile.
      } on PlayerException catch (error) {
        if (id == _loadId) _fail(error.message ?? 'Error ${error.code}');
        return;
      } finally {
        if (id == _loadId) _loading = false;
      }
      // play() completes only when playback ends, so it must not be awaited.
      if (id == _loadId && play) unawaited(_player.play());
    });
  }

  @override
  Future<void> setNext(Song? song, {Duration crossfade = Duration.zero}) {
    final id = _loadId;
    return _run(() async {
      if (id != _loadId || _failed) return;
      final index = _player.currentIndex ?? 0;
      final count = _player.audioSources.length;
      if (count > index + 1) await _player.removeAudioSourceRange(index + 1, count);
      _hasNext = song != null;
      if (song != null) await _player.addAudioSource(_source(song));
    });
  }

  void _onIndex(int? index) {
    if (_loading || !_hasNext || index == null || index < 1) return;
    _hasNext = false;
    _events.add(const AdvancedToNext());
    _run(() async {
      final current = _player.currentIndex ?? 0;
      if (!_loading && current > 0) await _player.removeAudioSourceRange(0, current);
    });
  }

  void _onState(ProcessingState state) {
    _events.add(BufferingChanged(state == ProcessingState.buffering));
    if (state == ProcessingState.completed && !_loading && !_failed) {
      _run(_player.pause);
      _events.add(const Completed());
    }
  }

  void _fail(String message) {
    if (_failed) return;
    _failed = true;
    _hasNext = false;
    _events.add(PlaybackFailed(message));
  }

  @override
  Future<void> play() => _run(() async => unawaited(_player.play()));

  @override
  Future<void> pause() => _run(_player.pause);

  @override
  Future<void> seek(Duration position) => _run(() => _player.seek(position));

  @override
  Future<void> stop() {
    _loadId++;
    _hasNext = false;
    return _run(() async {
      await _player.stop();
      await _player.clearAudioSources();
    });
  }

  @override
  Future<void> setVolume(double volume) => _run(() => _player.setVolume(volume));

  @override
  final ValueNotifier<SoundSupport> soundSupport = ValueNotifier(SoundSupport.none);

  /// Effects belong to an audio session, which exists once something has been loaded.
  Future<void> _onSession(int? session) async {
    if (session == null || session == _session) return;
    final old = _session;
    _session = session;
    if (old != null) unawaited(AndroidBridge.releaseEffects(old));
    soundSupport.value = await AndroidBridge.openEffects(session);
    await setSound(_sound);
  }

  @override
  Future<void> setSound(SoundProfile profile) async {
    _sound = profile;
    final session = _session;
    if (session != null) await AndroidBridge.applyEffects(session, profile);
  }

  @override
  Future<void> setSpeed(double speed) => _run(() => _player.setSpeed(speed));

  @override
  Future<void> dispose() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await _events.close();
    await _player.dispose();
    if (_session case final session?) await AndroidBridge.releaseEffects(session);
  }
}
