import 'dart:async';
import 'dart:io';

import 'package:bmusic/app_services.dart';
import 'package:bmusic/data/app_settings.dart';
import 'package:bmusic/data/json_store.dart';
import 'package:bmusic/data/library/library_source.dart';
import 'package:bmusic/data/library/music_library.dart';
import 'package:bmusic/data/models/song.dart';
import 'package:bmusic/data/tags/audio_tags.dart';
import 'package:bmusic/data/tags/song_tags.dart';
import 'package:bmusic/data/user_data.dart';
import 'package:bmusic/playback/audio_engine.dart';
import 'package:bmusic/playback/player_controller.dart';
import 'package:bmusic/playback/sound_settings.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Song song(
  int id, {
  String? title,
  String artist = 'Artist',
  String album = 'Album',
  int ms = 200000,
  int track = 0,
  int added = 0,
  String path = '',
}) => Song(
  id: id,
  displayName: path.isEmpty ? 'Song $id.mp3' : path.split('/').last,
  title: title ?? 'Song $id',
  artist: artist,
  album: album,
  durationMs: ms,
  albumId: album.hashCode,
  artistId: artist.hashCode,
  track: track,
  dateAdded: added,
  path: path,
);

class FakeSource implements LibrarySource {
  FakeSource(this.songs);

  List<Song> songs;
  bool granted = true;
  final _changes = StreamController<void>.broadcast();

  void change(List<Song> next) {
    songs = next;
    _changes.add(null);
  }

  @override
  Future<bool> hasPermission() async => granted;
  @override
  Future<bool> requestPermission() async => granted;
  @override
  Future<List<Song>?> cached() async => null;
  @override
  Future<List<Song>> load({void Function(int filesSeen)? onProgress}) async => songs;
  @override
  Stream<void> get changes => _changes.stream;
  @override
  List<String> get roots => const [];
  @override
  Future<Uint8List?> artwork(Song song, int size) async => null;
  @override
  void dispose() => _changes.close();
}

/// Records what the controller asks for; tests send the events a real engine would.
class FakeEngine implements AudioEngine {
  final _events = StreamController<EngineEvent>.broadcast(sync: true);
  Song? loaded;
  Song? next;
  bool playing = false;
  double volume = 1;
  double speed = 1;
  Duration crossfade = Duration.zero;
  SoundProfile sound = const SoundProfile();
  final loads = <int>[];

  void emit(EngineEvent event) => _events.add(event);

  /// The current song ends by itself.
  void finish() {
    final following = next;
    if (following == null) {
      playing = false;
      emit(const Completed());
    } else {
      loaded = following;
      next = null;
      position = Duration.zero;
      emit(const AdvancedToNext());
    }
  }

  @override
  Duration position = Duration.zero;
  @override
  Duration? duration;
  @override
  Stream<EngineEvent> get events => _events.stream;

  @override
  Future<void> load(Song song, {Duration position = Duration.zero, required bool play}) async {
    loaded = song;
    loads.add(song.id);
    this.position = position;
    playing = play;
  }

  @override
  Future<void> setNext(Song? song, {Duration crossfade = Duration.zero}) async {
    next = song;
    this.crossfade = crossfade;
  }

  @override
  final ValueNotifier<SoundSupport> soundSupport = ValueNotifier(SoundSupport.desktop);
  @override
  Future<void> setSound(SoundProfile profile) async => sound = profile;
  @override
  Future<void> play() async {
    playing = true;
    emit(const PlayingChanged(true));
  }

  @override
  Future<void> pause() async {
    playing = false;
    emit(const PlayingChanged(false));
  }

  @override
  Future<void> seek(Duration position) async => this.position = position;
  @override
  Future<void> stop() async => playing = false;
  @override
  Future<void> setVolume(double volume) async => this.volume = volume;
  @override
  Future<void> setSpeed(double speed) async => this.speed = speed;
  @override
  Future<void> dispose() => _events.close();
}

/// Widget tests run on a fake clock, where waiting for real files would never end.
class MemoryStore implements JsonStore {
  Map<String, dynamic>? _data;

  @override
  File get file => throw UnsupportedError('in memory');
  @override
  Future<Map<String, dynamic>?> read() async => _data;
  @override
  Future<void> write(Map<String, dynamic> data) async => _data = data;
}

/// The whole app behind the screens, on a fake library and engine.
class TestApp {
  TestApp._(this.directory, this.source, this.engine, this.services);

  final Directory directory;
  final FakeSource source;
  final FakeEngine engine;
  final AppServices services;

  PlayerController get player => services.player;
  UserData get userData => services.userData;

  /// Pass the [directory] of an earlier one to play "the app was restarted".
  static Future<TestApp> start(
    List<Song> songs, {
    Directory? directory,
    bool inMemory = false,
    Map<String, AudioTags> tags = const {},
  }) async {
    sqfliteFfiInit();
    final dir = directory ?? Directory.systemTemp.createTempSync('bmusic_test');
    JsonStore store(String name) =>
        inMemory ? MemoryStore() : JsonStore(File(p.join(dir.path, name)));
    final settings = AppSettings(store('settings.json'));
    await settings.load();
    final source = FakeSource(songs);
    final library = MusicLibrary(source, settings);
    final userData = await UserData.open(
      databaseFactoryFfiNoIsolate,
      p.join(dir.path, 'user_data.db'),
    );
    final engine = FakeEngine();
    final songTags = SongTagCache(read: (path) async => tags[path] ?? AudioTags.empty);
    final sound = SoundSettings(store('equalizer.json'), engine);
    await sound.load();
    final player = PlayerController(
      engine: engine,
      library: library,
      userData: userData,
      settings: settings,
      tags: songTags,
      queueStore: store('queue.json'),
      positionStore: store('position.json'),
    );
    await player.loadSaved();
    final services = AppServices(
      settings: settings,
      library: library,
      userData: userData,
      player: player,
      sound: sound,
      tags: songTags,
      directory: dir.path,
      workDirectory: dir.path,
    );
    await library.start();
    return TestApp._(dir, source, engine, services);
  }

  /// Saves and closes everything, as quitting does.
  Future<void> quit() async {
    await player.flush();
    player.dispose();
    services.library.dispose();
    await userData.close();
  }

  void deleteFiles() => directory.deleteSync(recursive: true);
}
