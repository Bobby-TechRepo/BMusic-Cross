import 'package:flutter/services.dart';

import '../data/models/song.dart';
import '../playback/sound_settings.dart';

/// The Android side of the app: the plugin in packages/bmusic_android.
abstract final class AndroidBridge {
  static const _methods = MethodChannel('bmusic/android');
  static const _libraryChanges = EventChannel('bmusic/library_changes');
  static const _effects = MethodChannel('bmusic/effects');
  static const _events = EventChannel('bmusic/events');

  static Future<int> sdkVersion() async => await _methods.invokeMethod<int>('sdkVersion') ?? 0;

  // Library

  static Future<bool> hasPermission() async =>
      await _methods.invokeMethod<bool>('hasPermission') ?? false;

  static Future<bool> requestPermission() async =>
      await _methods.invokeMethod<bool>('requestPermission') ?? false;

  static Future<void> openAppSettings() => _methods.invokeMethod('openAppSettings');

  static Future<List<Song>> querySongs() async {
    final rows = await _methods.invokeListMethod<Map<dynamic, dynamic>>('querySongs') ?? const [];
    return rows.map(Song.fromMap).toList();
  }

  /// The song's cover as image bytes, or null.
  static Future<Uint8List?> artwork(Song song, int size) =>
      _methods.invokeMethod<Uint8List>('artwork', {'id': song.id, 'uri': song.uri, 'size': size});

  /// Fires when MediaStore reports new, changed or deleted music.
  static Stream<void> get libraryChanges => _libraryChanges.receiveBroadcastStream();

  static Future<void> shareSong(Song song) => _methods.invokeMethod('shareSong', {
    'id': song.id,
    'title': song.title,
    'artist': song.artist,
  });

  static Future<void> shareText(String text, {required String subject, required String title}) =>
      _methods.invokeMethod('shareText', {'text': text, 'subject': subject, 'title': title});

  // Tag editing

  /// Shows Android's "Allow BMusic to modify this file?" dialog.
  static Future<bool> requestWrite(int songId) async =>
      await _methods.invokeMethod<bool>('requestWrite', {'id': songId}) ?? false;

  /// Replaces the song's content with the file at [path], after [requestWrite].
  static Future<void> replaceFile(Song song, String path) =>
      _methods.invokeMethod('replaceFile', {'id': song.id, 'songPath': song.path, 'path': path});

  // Sound effects

  static Future<SoundSupport> openEffects(int session) async {
    final map = await _effects.invokeMapMethod<String, dynamic>('open', {'session': session});
    if (map == null) return SoundSupport.none;
    return SoundSupport(
      bands: [
        for (final band in (map['bands'] as List).cast<Map<dynamic, dynamic>>())
          SoundBand(band['frequency'] as int, min: band['min'] as int, max: band['max'] as int),
      ],
      presets: [
        for (final preset in (map['presets'] as List).cast<Map<dynamic, dynamic>>())
          SoundPreset(preset['name'] as String, (preset['levels'] as List).cast<int>()),
      ],
      bassBoost: map['bassBoost'] as bool,
      virtualizer: map['virtualizer'] as bool,
      loudness: map['loudness'] as bool,
    );
  }

  static Future<void> applyEffects(int session, SoundProfile profile) =>
      _effects.invokeMethod('apply', {
        'session': session,
        'levels': profile.levels,
        'bassBoost': profile.bassBoost,
        'virtualizer': profile.virtualizer,
        'loudness': profile.loudness,
      });

  static Future<void> releaseEffects(int session) =>
      _effects.invokeMethod('release', {'session': session});

  // Extras

  /// The wallpaper's main colour, or null before Android 12.
  static Future<int?> wallpaperColor() => _methods.invokeMethod<int>('wallpaperColor');

  static Future<void> setShakeDetection(bool on) =>
      _methods.invokeMethod('setShakeDetection', {'on': on});

  static Future<void> updateWidget({
    String? title,
    String? artist,
    required bool playing,
    Uint8List? art,
    required Map<String, String> labels,
  }) => _methods.invokeMethod('updateWidget', {
    'title': title,
    'artist': artist,
    'playing': playing,
    'art': art,
    'labels': labels,
  });

  /// What happens outside the app's own screens: "shake", a widget button, or an opened file.
  static Stream<AndroidEvent> get events =>
      _events.receiveBroadcastStream().map((event) => AndroidEvent.fromMap(event as Map));
}

class AndroidEvent {
  const AndroidEvent(this.type, {this.file});

  AndroidEvent.fromMap(Map<dynamic, dynamic> map)
    : type = map['type'] as String,
      file = map['file'] == null ? null : Song.fromMap(map['file'] as Map);

  static const shake = 'shake';
  static const play = 'play';
  static const pause = 'pause';
  static const next = 'next';
  static const previous = 'previous';

  /// A music file was opened with BMusic from another app.
  static const open = 'open';

  final String type;

  /// The opened file. Its ID is MediaStore's when Android gave one, else 0.
  final Song? file;
}
