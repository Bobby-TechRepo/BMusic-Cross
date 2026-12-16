import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart' as mobile;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'data/app_settings.dart';
import 'data/backup/backup.dart';
import 'data/json_store.dart';
import 'data/library/artwork.dart';
import 'data/library/folder_library_source.dart';
import 'data/library/library_source.dart';
import 'data/library/music_library.dart';
import 'data/lyrics/lyrics_repository.dart';
import 'data/playlists/playlist_transfer.dart';
import 'data/tags/song_tags.dart';
import 'data/tags/tag_editor.dart';
import 'data/user_data.dart';
import 'platform/android_extras.dart';
import 'platform/crash_reporter.dart';
import 'platform/desktop.dart';
import 'playback/audio_engine.dart';
import 'playback/just_audio_engine.dart';
import 'playback/media_browser.dart';
import 'playback/media_kit_engine.dart';
import 'playback/media_session.dart';
import 'playback/player_controller.dart';
import 'playback/sound_settings.dart';
import 'playback/transition_engine.dart';

/// Everything that lives as long as the app does.
class AppServices {
  AppServices({
    required this.settings,
    required this.library,
    required this.userData,
    required this.player,
    required this.sound,
    required this.tags,
    required String directory,
    required String workDirectory,
    this.mediaSession,
    this.crashReporter,
  }) : artwork = ArtworkLoader(library.source),
       transfer = PlaylistTransfer(library, userData),
       lyrics = LyricsRepository(
         p.join(directory, 'lyrics'),
         tags,
         readSidecars: !Platform.isAndroid,
       ) {
    library.addListener(artwork.reset);
    backup = BackupManager(library, userData, lyrics);
    tagEditor = TagEditor(
      library: library,
      player: player,
      tags: tags,
      artwork: artwork,
      workDirectory: workDirectory,
    );
    android = Platform.isAndroid ? AndroidExtras(this) : null;
  }

  final AppSettings settings;
  final MusicLibrary library;
  final UserData userData;
  final PlayerController player;

  /// The equalizer and sound effects.
  final SoundSettings sound;
  final SongTagCache tags;
  final ArtworkLoader artwork;
  final PlaylistTransfer transfer;
  final LyricsRepository lyrics;
  late final BackupManager backup;
  late final TagEditor tagEditor;

  /// Null on Windows and Linux.
  final MediaSession? mediaSession;
  final CrashReporter? crashReporter;

  /// Null everywhere but on Android.
  late final AndroidExtras? android;

  /// The folder-based library; null on Android, where MediaStore finds the music.
  FolderLibrarySource? get folders {
    final source = library.source;
    return source is FolderLibrarySource ? source : null;
  }

  static Future<AppServices> create() async {
    final directory = (await getApplicationSupportDirectory()).path;
    await Directory(directory).create(recursive: true);
    JsonStore store(String name) => JsonStore(File(p.join(directory, name)));
    final crashReporter = CrashReporter(File(p.join(directory, 'last_crash.txt')))..install();

    final settings = AppSettings(store('settings.json'));
    await settings.load();

    final LibrarySource source = isDesktop
        ? FolderLibrarySource(
            settings,
            p.join(directory, 'library_index.json'),
            systemFolder: await systemMusicFolder(),
          )
        : AndroidLibrarySource();
    final library = MusicLibrary(source, settings);

    final ffi = Platform.isWindows || Platform.isLinux;
    final userData = await UserData.open(
      ffi ? databaseFactoryFfi : mobile.databaseFactory,
      p.join(directory, 'user_data.db'),
    );

    final tags = SongTagCache();
    final AudioEngine engine = TransitionEngine(
      isDesktop ? MediaKitEngine.new : JustAudioEngine.new,
    );
    final sound = SoundSettings(store('equalizer.json'), engine);
    await sound.load();
    final player = PlayerController(
      engine: engine,
      library: library,
      userData: userData,
      settings: settings,
      tags: tags,
      queueStore: store('playback_queue.json'),
      positionStore: store('playback_position.json'),
    );
    await player.loadSaved();

    final cache = (await getTemporaryDirectory()).path;
    return AppServices(
      settings: settings,
      library: library,
      userData: userData,
      player: player,
      sound: sound,
      tags: tags,
      directory: directory,
      workDirectory: cache,
      mediaSession: MediaSession.isSupported
          ? await MediaSession.start(
              player,
              userData,
              MediaBrowser(library, userData, player),
              cache,
            )
          : null,
      crashReporter: crashReporter,
    );
  }
}

/// Gives every screen access to the [AppServices].
class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.services, required super.child});

  final AppServices services;

  static AppServices of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.services;

  @override
  bool updateShouldNotify(AppScope oldWidget) => oldWidget.services != services;
}
