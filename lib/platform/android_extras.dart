import 'dart:async';

import 'package:flutter/foundation.dart';

import '../app_services.dart';
import '../data/models/folders.dart';
import '../data/models/media_source.dart';
import '../data/models/song.dart';
import '../l10n/l10n.dart';
import '../utils/hash.dart';
import 'android_bridge.dart';

/// What only the Android app has: the home screen widget, shake to skip, the wallpaper's
/// colour, and opening music files from other apps.
class AndroidExtras {
  AndroidExtras(this._services) {
    _services.player.addListener(_update);
    _services.settings.addListener(_updateShake);
    _events = AndroidBridge.events.listen(_onEvent);
    _update();
    unawaited(refreshWallpaper());
  }

  static const _widgetArtSize = 192;

  final AppServices _services;
  late final StreamSubscription<AndroidEvent> _events;

  /// The wallpaper's main colour; null when Android does not tell.
  final wallpaper = ValueNotifier<int?>(null);

  /// Counts up whenever the player should come on screen.
  final showPlayer = ValueNotifier<int>(0);

  L10n _l10n = const L10n('en');
  Object? _shown;
  bool _shaking = false;

  set l10n(L10n value) {
    if (value.languageCode == _l10n.languageCode) return;
    _l10n = value;
    _update();
  }

  Future<void> refreshWallpaper() async => wallpaper.value = await AndroidBridge.wallpaperColor();

  void _update() {
    _updateShake();
    final song = _services.player.current;
    final playing = _services.player.playing;
    final state = (song?.id, song?.title, song?.artist, playing, _l10n.languageCode);
    if (state == _shown) return;
    _shown = state;
    unawaited(_updateWidget(song, playing, state));
  }

  Future<void> _updateWidget(Song? song, bool playing, Object state) async {
    final art = song == null ? null : await _services.artwork.bytes(song, _widgetArtSize);
    if (_shown != state) return; // Something newer is on its way.
    final unknown = song?.artist == unknownArtist;
    await AndroidBridge.updateWidget(
      title: song?.title,
      artist: unknown ? _l10n.unknownArtist : song?.artist,
      playing: playing,
      art: art,
      labels: {
        'idle': _l10n.widgetIdle,
        'play': _l10n.cdPlay,
        'pause': _l10n.cdPause,
        'next': _l10n.cdNext,
        'previous': _l10n.cdPrevious,
      },
    );
  }

  /// The sensor only runs while it is needed, to spare the battery.
  void _updateShake() {
    final wanted = _services.settings.shakeToChange && _services.player.playing;
    if (wanted == _shaking) return;
    _shaking = wanted;
    unawaited(AndroidBridge.setShakeDetection(wanted));
  }

  Future<void> _onEvent(AndroidEvent event) async {
    final player = _services.player;
    if (event.type == AndroidEvent.shake) return player.next();
    // The widget and other apps can start BMusic, so the library may still be loading.
    await _services.library.start();
    await player.ready;
    switch (event.type) {
      case AndroidEvent.play:
        player.play();
      case AndroidEvent.pause:
        player.pause();
      case AndroidEvent.next:
        player.next();
      case AndroidEvent.previous:
        player.previous();
      case AndroidEvent.open:
        if (event.file case final file?) {
          playOpenedFile(_services, file);
          showPlayer.value++;
        }
    }
  }

  void dispose() {
    _services.player.removeListener(_update);
    _services.settings.removeListener(_updateShake);
    _events.cancel();
    wallpaper.dispose();
    showPlayer.dispose();
  }
}

/// Plays a file opened from another app: with the rest of its folder when it is in the library,
/// otherwise on its own.
void playOpenedFile(AppServices services, Song file) {
  final library = services.library;
  final song =
      library.songById(file.id) ??
      (file.path.isEmpty
          ? null
          : library.allSongs.where((song) => song.path == file.path).firstOrNull);
  if (song == null) {
    // A negative ID can never be one of the library's.
    final external = Song(
      id: -(fnv1a(file.uri ?? file.path) & 0x7FFFFFFF) - 1,
      displayName: file.displayName,
      title: file.title,
      artist: file.artist,
      album: file.album,
      durationMs: file.durationMs,
      path: file.path,
      uri: file.uri,
    );
    return services.player.playSongs([external], shuffle: false);
  }
  final path = song.path.replaceAll('\\', '/');
  final slash = path.lastIndexOf('/');
  final folder = slash <= 0
      ? null
      : FolderTree.build(library.allSongs).trail(path.substring(0, slash)).lastOrNull;
  final songs = folder?.allSongs() ?? [song];
  final start = songs.indexWhere((other) => other.id == song.id);
  services.player.playSongs(
    songs,
    start: start < 0 ? 0 : start,
    source: folder == null ? MediaSource.custom : MediaSource.folder(folder.key),
  );
}
