import 'dart:async';
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:path/path.dart' as p;

import '../data/library/folder_scanner.dart';
import '../data/models/song.dart';
import '../data/user_data.dart';
import '../l10n/l10n.dart';
import 'media_browser.dart';
import 'play_queue.dart';
import 'player_controller.dart';

/// Connects the player to the system: the Android notification, lock screen, headset buttons
/// and playback service, "Now Playing" on macOS and the media controls of Windows. Media keys
/// work through it too, also while BMusic is in the background.
class MediaSession extends BaseAudioHandler with SeekHandler {
  MediaSession._(this._player, this._userData, this._browser, this._cacheDir) {
    _player.addListener(_update);
    _userData.addListener(_update);
    _update();
  }

  static const _favouriteAction = 'toggle_favourite';
  static const _shuffleAction = 'toggle_shuffle';

  final PlayerController _player;
  final UserData _userData;
  final MediaBrowser _browser;
  final String _cacheDir;
  (int, int)? _publishedItem;

  /// Text for the notification buttons, in the app's language.
  L10n l10n = const L10n('en');

  static bool get isSupported => Platform.isAndroid || Platform.isMacOS || Platform.isWindows;

  static Future<MediaSession> start(
    PlayerController player,
    UserData userData,
    MediaBrowser browser,
    String cacheDir,
  ) => AudioService.init(
    builder: () => MediaSession._(player, userData, browser, cacheDir),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'io.bsoft.bmusic.playback',
      androidNotificationChannelName: 'Playback',
      androidNotificationIcon: 'drawable/ic_notification',
      androidNotificationOngoing: true,
    ),
  );

  void _update() {
    final song = _player.current;
    _publishItem(song);
    final favourite = _userData.isFavourite(song?.id);
    playbackState.add(
      PlaybackState(
        controls: [
          if (Platform.isAndroid)
            MediaControl.custom(
              androidIcon: favourite ? 'drawable/ic_favourite_on' : 'drawable/ic_favourite_off',
              label: favourite ? l10n.removeFromFavourites : l10n.addToFavourites,
              name: _favouriteAction,
            ),
          MediaControl.skipToPrevious,
          _player.playing ? MediaControl.pause : MediaControl.play,
          MediaControl.skipToNext,
          if (Platform.isAndroid)
            MediaControl.custom(
              androidIcon: _player.shuffle ? 'drawable/ic_shuffle_on' : 'drawable/ic_shuffle_off',
              label: _player.shuffle ? l10n.cdShuffleOn : l10n.cdShuffleOff,
              name: _shuffleAction,
            ),
        ],
        androidCompactActionIndices: Platform.isAndroid ? const [1, 2, 3] : const [0, 1, 2],
        systemActions: const {
          MediaAction.seek,
          MediaAction.playFromMediaId,
          MediaAction.playFromSearch,
        },
        processingState: song == null
            ? AudioProcessingState.idle
            : _player.buffering
            ? AudioProcessingState.buffering
            : AudioProcessingState.ready,
        playing: _player.playing,
        updatePosition: _player.position.value,
        speed: _player.speed,
        shuffleMode: _player.shuffle ? AudioServiceShuffleMode.all : AudioServiceShuffleMode.none,
        repeatMode: switch (_player.repeatMode) {
          RepeatMode.off => AudioServiceRepeatMode.none,
          RepeatMode.one => AudioServiceRepeatMode.one,
          RepeatMode.all => AudioServiceRepeatMode.all,
        },
      ),
    );
  }

  void _publishItem(Song? song) {
    if (song == null) {
      _publishedItem = null;
      mediaItem.add(null);
      return;
    }
    final version = (song.hashCode ^ song.title.hashCode, _player.duration.inMilliseconds);
    if (version == _publishedItem) return;
    _publishedItem = version;
    final item = MediaItem(
      id: '${song.id}',
      title: song.title,
      artist: song.artist == unknownArtist ? l10n.unknownArtist : song.artist,
      album: song.album,
      duration: _player.duration,
      artUri: Platform.isAndroid && song.albumId > 0 && !song.isExternal
          ? Uri.parse('content://media/external/audio/albumart/${song.albumId}')
          : null,
      extras: song.isExternal
          ? null
          : {'loadThumbnailUri': 'content://media/external/audio/media/${song.id}'},
    );
    mediaItem.add(item);
    if (!Platform.isAndroid) unawaited(_addArtwork(song, item, version));
  }

  /// Windows and macOS take cover art as a file.
  Future<void> _addArtwork(Song song, MediaItem item, (int, int) version) async {
    try {
      final file = File(p.join(_cacheDir, 'now_playing_${song.id}.img'));
      if (!await file.exists()) {
        final bytes = await FolderScanner.artwork(song.path);
        if (bytes == null) return;
        await file.writeAsBytes(bytes);
      }
      if (_publishedItem == version) mediaItem.add(item.copyWith(artUri: file.uri));
    } on FileSystemException {
      // The song simply shows without a cover.
    }
  }

  @override
  Future<void> play() async {
    if (_player.current == null) await _browser.resume();
    _player.play();
  }

  @override
  Future<void> pause() async => _player.pause();

  @override
  Future<void> stop() async {
    _player.pause();
    await _player.flush();
    await super.stop();
  }

  @override
  Future<void> seek(Duration position) async => _player.seek(position);

  @override
  Future<void> skipToNext() async => _player.next();

  @override
  Future<void> skipToPrevious() async => _player.previous();

  @override
  Future<List<MediaItem>> getChildren(String parentMediaId, [Map<String, dynamic>? options]) =>
      _browser.children(parentMediaId, l10n);

  @override
  Future<void> playFromMediaId(String mediaId, [Map<String, dynamic>? extras]) =>
      _browser.play(mediaId);

  @override
  Future<List<MediaItem>> search(String query, [Map<String, dynamic>? extras]) =>
      _browser.search(query, l10n);

  @override
  Future<void> playFromSearch(String query, [Map<String, dynamic>? extras]) =>
      _browser.playFromSearch(query);

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    if ((shuffleMode != AudioServiceShuffleMode.none) != _player.shuffle) _player.toggleShuffle();
  }

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async =>
      _player.setRepeatMode(switch (repeatMode) {
        AudioServiceRepeatMode.none => RepeatMode.off,
        AudioServiceRepeatMode.one => RepeatMode.one,
        _ => RepeatMode.all,
      });

  @override
  Future<dynamic> customAction(String name, [Map<String, dynamic>? extras]) async {
    if (name == _shuffleAction) _player.toggleShuffle();
    final song = _player.current;
    if (name == _favouriteAction && song != null) await _userData.toggleFavourite(song);
  }
}
