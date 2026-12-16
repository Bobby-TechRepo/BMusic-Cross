import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:media_kit/media_kit.dart';

import '../data/models/song.dart';
import 'audio_engine.dart';
import 'sound_settings.dart';

/// Desktop playback through libmpv, which plays every common audio format.
class MediaKitEngine implements AudioEngine {
  MediaKitEngine() : _player = Player(configuration: const PlayerConfiguration(title: 'BMusic')) {
    _subscriptions = [
      _player.stream.playing.listen((playing) {
        // Between two songs mpv briefly reports a stop, which is not one.
        final changingSong = _player.state.completed && _next != null;
        if (!_loading && !changingSong) _events.add(PlayingChanged(playing));
      }),
      _player.stream.buffering.listen((buffering) => _events.add(BufferingChanged(buffering))),
      _player.stream.duration.listen((duration) {
        if (duration <= Duration.zero) return;
        _opened = true;
        _events.add(const DurationChanged());
      }),
      _player.stream.playlist.listen(_onPlaylist),
      _player.stream.completed.listen((completed) {
        if (completed && !_loading && !_failed && _next == null) _events.add(const Completed());
      }),
      _player.stream.error.listen(_onError),
    ];
    _ready = _configure();
  }

  final Player _player;
  final _events = StreamController<EngineEvent>.broadcast();
  late final List<StreamSubscription<Object?>> _subscriptions;
  late final Future<void> _ready;

  /// Commands run one after another; a newer [load] makes older queued ones pointless.
  Future<void> _tail = Future.value();
  int _loadId = 0;
  bool _loading = false;
  bool _failed = false;

  /// The current file was opened successfully.
  bool _opened = false;
  Song? _next;
  double _volume = 1;
  SoundProfile _sound = const SoundProfile();
  Timer? _filterTimer;
  String _filter = '';

  @override
  Stream<EngineEvent> get events => _events.stream;

  @override
  Duration get position => _player.state.position;

  @override
  Duration? get duration {
    final value = _player.state.duration;
    return value > Duration.zero ? value : null;
  }

  Future<void> _set(String property, String value) async {
    final platform = _player.platform;
    if (platform is NativePlayer) await platform.setProperty(property, value);
  }

  Future<void> _configure() async {
    await _set('vid', 'no'); // Cover art inside a file is a "video" to mpv.
    await _set('gapless-audio', 'yes');
    await _set('volume-max', '200'); // Room for the loudness boost.
    // Without a sound device, mpv would otherwise rush through the queue.
    await _set('audio-fallback-to-null', 'yes');
    await _set('prefetch-playlist', 'yes');
  }

  Future<void> _run(Future<void> Function() command) {
    return _tail = _tail.then((_) => _ready).then((_) => command()).catchError((Object error) {
      debugPrint('Player command failed: $error');
    });
  }

  @override
  Future<void> load(Song song, {Duration position = Duration.zero, required bool play}) {
    final id = ++_loadId;
    _loading = true;
    _next = null;
    return _run(() async {
      if (id != _loadId) return;
      _failed = _opened = false;
      await _player.open(
        Media(song.path, start: position > Duration.zero ? position : null),
        play: play,
      );
      if (id != _loadId) return;
      _loading = false;
      _events.add(PlayingChanged(play));
    });
  }

  @override
  Future<void> setNext(Song? song, {Duration crossfade = Duration.zero}) {
    final id = _loadId;
    return _run(() async {
      if (id != _loadId || _failed) return;
      while (_player.state.playlist.medias.length > _player.state.playlist.index + 1) {
        await _player.remove(_player.state.playlist.medias.length - 1);
      }
      _next = song;
      if (song != null) await _player.add(Media(song.path));
    });
  }

  void _onPlaylist(Playlist playlist) {
    if (_loading || _next == null || playlist.index != 1 || playlist.medias.length < 2) return;
    // mpv moves on by itself when a file is broken, sometimes before it says why.
    if (!_opened) return _fail('The file could not be opened');
    _next = null;
    _opened = false;
    _events.add(const AdvancedToNext());
    _run(() async {
      if (!_loading && _player.state.playlist.index > 0) await _player.remove(0);
    });
  }

  void _onError(String message) {
    // mpv reports many harmless problems here; only these mean the song will not play.
    final fatal =
        message.startsWith('Failed to open') ||
        message.startsWith('Failed to recognize') ||
        message.startsWith('Cannot open file') ||
        message.contains('no audio or video data played');
    debugPrint('mpv: $message');
    if (fatal) _fail(message);
  }

  void _fail(String message) {
    if (_failed) return;
    _failed = true;
    _next = null;
    final id = _loadId;
    _run(() async {
      await _player.stop();
      // Let late messages about this file arrive before the next one is loaded.
      await Future<void>.delayed(const Duration(milliseconds: 200));
      if (id == _loadId) _events.add(PlaybackFailed(message));
    });
  }

  @override
  Future<void> play() => _run(_player.play);

  @override
  Future<void> pause() => _run(_player.pause);

  @override
  Future<void> seek(Duration position) => _run(() => _player.seek(position));

  @override
  Future<void> stop() {
    _loadId++;
    _next = null;
    return _run(_player.stop);
  }

  @override
  Future<void> setVolume(double volume) {
    _volume = volume;
    return _applyVolume();
  }

  /// mpv's volume is a percentage whose cube is the amplitude.
  Future<void> _applyVolume() => _run(() {
    final gain = pow(10, soundGainDb(_sound) / 20);
    return _player.setVolume(100 * pow(_volume * gain, 1 / 3).toDouble());
  });

  @override
  ValueListenable<SoundSupport> get soundSupport => const _Constant(SoundSupport.desktop);

  @override
  Future<void> setSound(SoundProfile profile) async {
    if (profile == _sound) return;
    _sound = profile;
    // Changing filters interrupts the sound for an instant, so not on every step of a slider.
    _filterTimer ??= Timer(const Duration(milliseconds: 120), () {
      _filterTimer = null;
      final filter = soundFilter(_sound);
      if (filter != _filter) {
        _filter = filter;
        _run(() => _set('af', filter));
      }
      _applyVolume();
    });
  }

  @override
  Future<void> setSpeed(double speed) => _run(() => _player.setRate(speed));

  @override
  Future<void> dispose() async {
    _filterTimer?.cancel();
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await _events.close();
    await _player.dispose();
  }
}

/// The mpv filter chain for [profile]. The audio libraries shipped for Windows and macOS have
/// one adjustable filter, ffmpeg's "equalizer", so bass boost is a wide band of it too.
String soundFilter(SoundProfile profile) {
  final bands = [
    for (final (i, band) in SoundSupport.desktop.bands.indexed)
      if (i < profile.levels.length && profile.levels[i] != 0)
        'equalizer=f=${band.frequency}:t=o:w=2:g=${(profile.levels[i] / 100).toStringAsFixed(2)}',
    if (profile.bassBoost > 0)
      'equalizer=f=55:t=o:w=2.5:g=${(_bassDb(profile)).toStringAsFixed(2)}',
  ];
  // The equalizer needs separate channels of floating-point samples; mpv converts to that.
  return bands.isEmpty ? '' : 'format=format=floatp,lavfi=[${bands.join(',')}]';
}

double _bassDb(SoundProfile profile) => profile.bassBoost / effectMax * 10;

/// Volume change that goes with [soundFilter]: the loudness boost, minus room for raised bands
/// so they do not distort.
double soundGainDb(SoundProfile profile) {
  final raised = profile.levels.fold(0, max) / 100;
  return profile.loudness / effectMax * 6 - max(raised, _bassDb(profile)) / 2;
}

class _Constant implements ValueListenable<SoundSupport> {
  const _Constant(this.value);

  @override
  final SoundSupport value;
  @override
  void addListener(VoidCallback listener) {}
  @override
  void removeListener(VoidCallback listener) {}
}
