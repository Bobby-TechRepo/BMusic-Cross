import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/app_settings.dart';
import '../data/json_store.dart';
import '../data/library/music_library.dart';
import '../data/models/media_source.dart';
import '../data/models/song.dart';
import '../data/tags/replay_gain.dart';
import '../data/tags/song_tags.dart';
import '../data/user_data.dart';
import 'audio_engine.dart';
import 'play_count_tracker.dart';
import 'play_queue.dart';
import 'sleep_timer.dart';
import 'transitions.dart';

/// The player every screen, the notification and the keyboard talk to. It owns the queue,
/// tells the engine what to play, counts plays, runs the sleep timer, and saves the queue and
/// position so the app reopens where it stopped.
class PlayerController extends ChangeNotifier {
  PlayerController({
    required this._engine,
    required this._library,
    required this._userData,
    required this._settings,
    required this._tags,
    required this._queueStore,
    required this._positionStore,
    SleepTimer? sleepTimer,
    PlayQueue? queue,
  }) : sleepTimer = sleepTimer ?? SleepTimer(),
       _queue = queue ?? PlayQueue() {
    _events = _engine.events.listen(_onEngineEvent);
    this.sleepTimer.addListener(_onSleepTimer);
    _library.addListener(_onLibrary);
    _settings.addListener(_onSettings);
  }

  static const _tick = Duration(milliseconds: 200);
  static const _fadeTick = Duration(milliseconds: 50);
  static const _snapshotEvery = Duration(seconds: 15);
  static const _maxConsecutiveErrors = 5;
  static const minSpeed = 0.25;
  static const maxSpeed = 3.0;
  static const skipStep = Duration(seconds: 10);

  final AudioEngine _engine;
  final MusicLibrary _library;
  final UserData _userData;
  final AppSettings _settings;
  final SongTagCache _tags;
  final JsonStore _queueStore;
  final JsonStore _positionStore;
  final SleepTimer sleepTimer;
  final PlayQueue _queue;
  final _tracker = PlayCountTracker();
  final _errors = StreamController<String?>.broadcast();

  late final StreamSubscription<EngineEvent> _events;
  Timer? _ticker;

  /// Runs while the volume is moving: song fades and the sleep timer's last seconds.
  Timer? _fader;
  Timer? _queueSave;
  Map<String, dynamic>? _savedQueue;
  Map<String, dynamic>? _savedPosition;
  DateTime _lastSnapshot = DateTime.now();
  bool _disposed = false;
  bool _restored = false;
  bool _ended = false;
  int _consecutiveErrors = 0;
  double _volume = 1;

  /// The song's ReplayGain volume; fades multiply it.
  double _gain = 1;

  /// What the user asked for; survives the moment a broken file makes the engine stop.
  bool _wantsPlay = false;
  bool _playing = false;
  bool _buffering = false;
  double _speed = 1;

  /// Updated several times a second while playing; kept apart so only what shows the time
  /// rebuilds that often.
  final position = ValueNotifier<Duration>(Duration.zero);

  bool get playing => _playing;
  bool get buffering => _buffering;
  double get speed => _speed;
  List<QueueEntry> get queue => _queue.entries;
  int? get queueIndex => _queue.index;
  QueueEntry? get currentEntry => _queue.currentEntry;
  Song? get current => _queue.current;
  bool get shuffle => _queue.shuffle;
  RepeatMode get repeatMode => _queue.repeatMode;

  /// Where the current queue came from: a [MediaSource] value.
  String get queueContext => _queue.context;

  /// Completes once the queue of the last run is back (or there was none).
  Future<void> get ready => _ready.future;
  final _ready = Completer<void>();

  /// Title of each song that could not be played.
  Stream<String?> get errors => _errors.stream;

  /// The current song's length: the engine's once known, else the library's.
  Duration get duration => _engine.duration ?? Duration(milliseconds: current?.durationMs ?? 0);

  /// Whether the current entry was started from [source] (and not queued by hand).
  bool isPlayingFrom(String source) => MediaId.indexIn(source, currentEntry?.mediaId) != null;

  // Starting playback

  /// Plays [songs] starting at [start]. [shuffle] null keeps the current shuffle setting.
  void playSongs(
    List<Song> songs, {
    int start = 0,
    bool? shuffle,
    String source = MediaSource.custom,
  }) {
    if (songs.isEmpty) return;
    if (shuffle != null) _queue.shuffle = shuffle;
    _queue.setSongs(songs, start, source);
    _queueChanged();
    _loadCurrent(play: true);
  }

  void shuffleSongs(List<Song> songs, {String source = MediaSource.custom}) {
    if (songs.isEmpty) return;
    final start = DateTime.now().microsecondsSinceEpoch % songs.length;
    playSongs(songs, start: start, shuffle: true, source: source);
  }

  void playQueueIndex(int index) {
    _queue.jumpTo(index);
    _loadCurrent(play: true);
  }

  // Queue edits

  void playNext(Song song) => _insert([song], next: true);
  void addToQueue(List<Song> songs) => _insert(songs, next: false);

  void _insert(List<Song> songs, {required bool next}) {
    final wasEmpty = _queue.isEmpty;
    if (!_queue.insert(songs, next: next)) return;
    _queueChanged();
    wasEmpty ? _loadCurrent(play: false) : _updateNext();
    notifyListeners();
  }

  void removeFromQueue(int index) {
    final removingCurrent = index == _queue.index;
    _queue.removeAt(index);
    if (_queue.isEmpty) return clearQueue();
    _queueChanged();
    removingCurrent ? _loadCurrent(play: _playing) : _updateNext();
    notifyListeners();
  }

  void moveInQueue(int from, int to) {
    _queue.move(from, to);
    _queueChanged();
    _updateNext();
    notifyListeners();
  }

  void clearQueue() {
    _queue.clear();
    _tracker.reset();
    _engine.stop();
    _setPlaying(false);
    position.value = Duration.zero;
    _queueChanged();
    notifyListeners();
  }

  void toggleShuffle() {
    _queue.setShuffle(!_queue.shuffle);
    _queueChanged();
    _updateNext();
    notifyListeners();
  }

  void cycleRepeatMode() {
    setRepeatMode(switch (_queue.repeatMode) {
      RepeatMode.off => RepeatMode.all,
      RepeatMode.all => RepeatMode.one,
      RepeatMode.one => RepeatMode.off,
    });
  }

  void setRepeatMode(RepeatMode mode) {
    _queue.repeatMode = mode;
    _updateNext();
    _savePosition();
    notifyListeners();
  }

  // Transport

  void togglePlayPause() => _playing ? pause() : play();

  void play() {
    if (current == null) return;
    _wantsPlay = true;
    if (_ended) {
      _loadCurrent(play: true);
    } else {
      _engine.play();
    }
  }

  void pause() {
    _wantsPlay = false;
    _engine.pause();
  }

  void next() {
    final index = _queue.skipNextIndex;
    if (index != null) _skipTo(index);
  }

  /// Back to the start of the song, or to the previous one within its first seconds.
  void previous() {
    final index = _queue.skipPreviousIndex;
    if (index == null || position.value > const Duration(seconds: 3)) {
      seek(Duration.zero);
    } else {
      _skipTo(index);
    }
  }

  void _skipTo(int index) {
    _queue.jumpTo(index);
    _loadCurrent(play: _playing || _ended);
  }

  void seek(Duration target) {
    if (current == null) return;
    final length = duration;
    var clean = target < Duration.zero ? Duration.zero : target;
    if (length > Duration.zero && clean > length) clean = length;
    if (_ended) return _loadCurrent(play: false, at: clean);
    position.value = clean;
    _engine.seek(clean);
    _savePosition();
    notifyListeners();
  }

  void forward() => seek(position.value + skipStep);
  void rewind() => seek(position.value - skipStep);

  void setSpeed(double value) {
    _speed = value.clamp(minSpeed, maxSpeed).toDouble();
    _engine.setSpeed(_speed);
    _savePosition();
    notifyListeners();
  }

  // Engine

  void _loadCurrent({required bool play, Duration at = Duration.zero}) {
    final song = current;
    if (song == null) return;
    _ended = false;
    _wantsPlay = play;
    position.value = at;
    _refreshGain();
    _tracker.start(song.durationMs, at.inMilliseconds);
    _engine.load(song, position: at, play: play);
    _updateNext();
    _setPlaying(play);
    _savePosition();
    notifyListeners();
  }

  void _updateNext() {
    if (current == null || _ended) return;
    final stopAfter = sleepTimer.mode == SleepTimerMode.endOfTrack;
    final index = stopAfter ? null : _queue.autoNextIndex;
    final next = index == null ? null : _queue.entries[index].song;
    _engine.setNext(next, crossfade: next == null ? Duration.zero : _crossfadeInto(next));
    if (next != null && _settings.replayGainMode != ReplayGainMode.off) {
      // So its volume is ready the moment it starts.
      unawaited(_tags.replayGain(next));
    }
  }

  Duration _crossfadeInto(Song next) {
    final song = current!;
    if (_settings.transitionMode != TransitionMode.crossfade) return Duration.zero;
    if (_queue.repeatMode == RepeatMode.one) return Duration.zero;
    final sameAlbum = isNextTrackOfAlbum(
      album: song.albumId,
      track: song.track,
      nextAlbum: next.albumId,
      nextTrack: next.track,
    );
    if (_settings.gaplessAlbums && sameAlbum) return Duration.zero;
    return Duration(seconds: _settings.transitionSeconds);
  }

  void _onEngineEvent(EngineEvent event) {
    switch (event) {
      case PlayingChanged(:final playing):
        _setPlaying(playing);
        if (!playing) _savePosition();
        notifyListeners();
      case BufferingChanged(:final buffering):
        if (buffering == _buffering) return;
        _buffering = buffering;
        notifyListeners();
      case DurationChanged():
        notifyListeners();
      case AdvancedToNext():
        final index = _queue.autoNextIndex;
        if (index == null) return;
        _queue.jumpTo(index);
        _consecutiveErrors = 0;
        position.value = Duration.zero;
        _refreshGain();
        _tracker.start(current!.durationMs, 0);
        _updateNext();
        _savePosition();
        notifyListeners();
      case Completed():
        if (current == null) return;
        _ended = true;
        _tracker.reset();
        _setPlaying(false);
        if (sleepTimer.mode == SleepTimerMode.endOfTrack) {
          sleepTimer.cancel();
          // Tomorrow's first press of Play goes on with the next song.
          final index = _queue.skipNextIndex;
          if (index != null) {
            _queue.jumpTo(index);
            _loadCurrent(play: false);
          }
        }
        notifyListeners();
      case PlaybackFailed(:final message):
        debugPrint('Cannot play ${current?.path}: $message');
        final play = _wantsPlay;
        _errors.add(current?.title);
        _consecutiveErrors++;
        final index = _queue.skipNextIndex;
        if (index != null && index != _queue.index && _consecutiveErrors < _maxConsecutiveErrors) {
          _queue.jumpTo(index);
          _loadCurrent(play: play);
        } else {
          _ended = true;
          _setPlaying(false);
          notifyListeners();
        }
    }
  }

  void _setPlaying(bool playing) {
    _playing = playing;
    if (playing) {
      _ticker ??= Timer.periodic(_tick, (_) => _onTick());
    } else {
      _ticker?.cancel();
      _ticker = null;
    }
    _updateFader();
  }

  void _updateFader() {
    final fading =
        _settings.transitionMode == TransitionMode.fade ||
        sleepTimer.mode == SleepTimerMode.counting;
    if (_playing && fading) {
      _fader ??= Timer.periodic(_fadeTick, (_) => _applyVolume());
    } else {
      _fader?.cancel();
      _fader = null;
    }
    _applyVolume();
  }

  void _onTick() {
    final now = _engine.position;
    position.value = now;
    if (now > Duration.zero) _consecutiveErrors = 0;
    final song = current;
    if (song != null && !song.isExternal && _tracker.onProgress(now.inMilliseconds)) {
      unawaited(_userData.recordListen(song));
    }
    if (sleepTimer.isExpired) {
      sleepTimer.cancel();
      pause();
    }
    if (DateTime.now().difference(_lastSnapshot) >= _snapshotEvery) _savePosition();
  }

  void _applyVolume() {
    var target = _gain;
    if (_playing) target *= sleepTimer.volumeFactor;
    if (_settings.transitionMode == TransitionMode.fade) {
      final at = _playing ? _engine.position : position.value;
      target *= fadeVolume(at, duration, Duration(seconds: _settings.transitionSeconds));
    }
    if (target == _volume) return;
    _volume = target;
    _engine.setVolume(target);
  }

  /// Sets [_gain] for the current song.
  void _refreshGain() {
    final song = current;
    final mode = _settings.replayGainMode;
    if (song == null || mode == ReplayGainMode.off) {
      _gain = 1;
      return _applyVolume();
    }
    final known = _tags.cached(song);
    if (known != null) {
      _gain = known.replayGain.volume(mode);
      return _applyVolume();
    }
    unawaited(
      _tags.replayGain(song).then((gain) {
        if (_disposed || current?.id != song.id) return;
        _gain = gain.volume(_settings.replayGainMode);
        _applyVolume();
      }),
    );
  }

  void _onSettings() {
    final sound = (
      _settings.transitionMode,
      _settings.transitionSeconds,
      _settings.gaplessAlbums,
      _settings.replayGainMode,
    );
    if (sound == _soundSettings) return;
    _soundSettings = sound;
    _refreshGain();
    _updateNext();
    _updateFader();
  }

  Object? _soundSettings;

  void _onSleepTimer() {
    _updateNext();
    _updateFader();
    notifyListeners();
  }

  /// Lets [edit] replace a song's file: closes the file if it is playing (Windows will not
  /// replace an open one), and carries on from the same place afterwards.
  Future<T> whileFileClosed<T>(Song song, Future<T> Function() edit) async {
    final playing = current?.id == song.id;
    final index = _queue.autoNextIndex;
    final following = index != null && _queue.entries[index].song.id == song.id;
    if (!playing && !following) return edit();
    final resume = _wantsPlay && !_ended;
    final at = position.value;
    if (playing) {
      await _engine.stop();
      _setPlaying(false);
    } else {
      await _engine.setNext(null);
    }
    try {
      return await edit();
    } finally {
      if (playing && current?.id == song.id && !_playing) {
        _loadCurrent(play: resume, at: at);
      } else {
        _updateNext();
      }
    }
  }

  // Saving and restoring

  void _onLibrary() {
    if (!_library.loaded) return;
    if (_library.allSongs.isEmpty) return _markReady();
    if (!_restored) {
      _restored = true;
      _restore();
      _markReady();
    } else if (!_queue.isEmpty) {
      _queue.refreshSongs(_library.songById);
      notifyListeners();
    }
  }

  void _markReady() {
    if (!_ready.isCompleted) _ready.complete();
  }

  /// Reads the saved state; the queue itself returns once the library knows its songs.
  Future<void> loadSaved() async {
    _savedQueue = await _queueStore.read();
    _savedPosition = await _positionStore.read();
    final saved = _savedPosition?['speed'];
    if (saved is num && saved != 1) setSpeed(saved.toDouble());
  }

  void _restore() {
    final saved = _savedQueue;
    final place = _savedPosition;
    _savedQueue = _savedPosition = null;
    if (saved == null || !_queue.isEmpty) return;
    try {
      final ids = (saved['mediaIds'] as List).cast<String>();
      final savedOrder = (saved['sourceOrder'] as List).cast<int>();
      final savedIndex = place?['index'] as int? ?? 0;
      final entries = <QueueEntry>[];
      final order = <int>[];
      int? index;
      var sameSong = false;
      for (final (i, id) in ids.indexed) {
        final song = _library.songById(MediaId.songId(id) ?? 0);
        if (song == null) continue; // Deleted since.
        if (index == null && i >= savedIndex) {
          index = entries.length;
          sameSong = i == savedIndex;
        }
        entries.add(QueueEntry(id, song));
        if (savedOrder.length == ids.length) order.add(savedOrder[i]);
      }
      _queue.restore(
        entries,
        order: order,
        index: index ?? 0,
        shuffle: saved['shuffle'] as bool? ?? false,
        repeatMode: RepeatMode.values.asNameMap()[place?['repeatMode']] ?? RepeatMode.all,
        context: saved['context'] as String? ?? MediaSource.songs,
      );
      final ms = sameSong ? place!['positionMs'] as int? ?? 0 : 0;
      // Always paused: music should not burst out when the app is opened.
      _loadCurrent(play: false, at: Duration(milliseconds: ms));
      notifyListeners();
    } catch (error) {
      debugPrint('Could not restore the queue: $error');
    }
  }

  void _queueChanged() {
    _restored = true;
    _queueSave?.cancel();
    _queueSave = Timer(const Duration(milliseconds: 500), _saveQueue);
  }

  Future<void> _saveQueue() {
    _queueSave?.cancel();
    _queueSave = null;
    return _queueStore.write({
      'mediaIds': [for (final entry in _queue.entries) entry.mediaId],
      'sourceOrder': _queue.sourceOrder,
      'context': _queue.context,
      'shuffle': _queue.shuffle,
    });
  }

  Future<void> _savePosition() async {
    _lastSnapshot = DateTime.now();
    if (!_restored) return; // Keep what was saved until it has been used.
    return _positionStore.write({
      'index': _queue.index ?? 0,
      'positionMs': position.value.inMilliseconds,
      'repeatMode': _queue.repeatMode.name,
      'speed': _speed,
    });
  }

  /// Writes everything now; call before the app closes.
  Future<void> flush() async {
    if (_queueSave != null) await _saveQueue();
    await _savePosition();
  }

  @override
  void dispose() {
    _disposed = true;
    _ticker?.cancel();
    _fader?.cancel();
    _queueSave?.cancel();
    _events.cancel();
    sleepTimer.removeListener(_onSleepTimer);
    _library.removeListener(_onLibrary);
    _settings.removeListener(_onSettings);
    _errors.close();
    position.dispose();
    unawaited(_engine.dispose());
    super.dispose();
  }
}
