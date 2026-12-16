import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:path/path.dart' as p;

import '../../platform/android_bridge.dart';
import '../../playback/player_controller.dart';
import '../library/artwork.dart';
import '../library/music_library.dart';
import '../models/song.dart';
import 'audio_tags.dart';
import 'song_tags.dart';
import 'tag_file.dart';

enum SaveTagsResult { saved, denied }

/// Changes the tags inside music files.
///
/// A save never edits the song in place: it writes a changed copy, checks the copy, and only
/// then puts it where the original was.
class TagEditor {
  TagEditor({
    required this._library,
    required this._player,
    required this._tags,
    required this._artwork,
    required this._workDirectory,
  });

  final MusicLibrary _library;
  final PlayerController _player;
  final SongTagCache _tags;
  final ArtworkLoader _artwork;

  /// For Android, where files are swapped through the system.
  final String _workDirectory;

  static bool canEdit(Song song) =>
      !song.isExternal && song.path.isNotEmpty && canEditTags(song.path);

  /// Android asks the user for each file, from version 11 on.
  static Future<bool> isSupported() async =>
      !Platform.isAndroid || await AndroidBridge.sdkVersion() >= 30;

  Future<AudioTags> read(Song song) => readTags(song.path);

  /// Throws when the file could not be changed; the original is untouched then.
  Future<SaveTagsResult> save(Song song, TagEdit edit) async {
    if (Platform.isAndroid) {
      if (!await AndroidBridge.requestWrite(song.id)) return SaveTagsResult.denied;
      final copy = p.join(_workDirectory, 'tag_edit${p.extension(song.path)}');
      try {
        await writeTags(song.path, copy, edit);
        await _player.whileFileClosed(song, () => AndroidBridge.replaceFile(song, copy));
      } finally {
        await _delete(copy);
      }
    } else {
      // In the same folder, so the swap is a rename and cannot stop half-way. The leading dot
      // keeps the scanner from picking it up.
      final copy = p.join(p.dirname(song.path), '.bmusic-${p.basename(song.path)}');
      try {
        await writeTags(song.path, copy, edit);
        await _player.whileFileClosed(song, () => _swap(copy, song.path));
      } finally {
        await _delete(copy);
      }
    }
    _tags.forget(song);
    _artwork.reset();
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
    await _library.reload();
    return SaveTagsResult.saved;
  }

  /// Another program (or the player, a moment ago) may still have the file open on Windows.
  static Future<void> _swap(String copy, String target) async {
    for (var attempt = 1; ; attempt++) {
      try {
        await File(copy).rename(target);
        return;
      } on FileSystemException {
        if (attempt == 5) rethrow;
        await Future<void>.delayed(Duration(milliseconds: 200 * attempt));
      }
    }
  }

  static Future<void> _delete(String path) async {
    final file = File(path);
    if (await file.exists()) await file.delete();
  }
}

/// Makes a picked image fit to be a cover: JPEG and PNG files are kept as they are unless they
/// are very large; anything else is converted. Null when it is not a picture.
Future<TagPicture?> prepareCover(Uint8List bytes) async {
  const maxSide = 1200;
  const maxBytes = 1500 * 1024;
  try {
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    final descriptor = await ui.ImageDescriptor.encoded(buffer);
    final (width, height) = (descriptor.width, descriptor.height);
    final known = TagPicture.detect(bytes);
    if (known != null && bytes.length <= maxBytes && width <= 3000 && height <= 3000) return known;
    final longest = width > height ? width : height;
    final scale = longest > maxSide ? maxSide / longest : 1.0;
    final codec = await descriptor.instantiateCodec(
      targetWidth: (width * scale).round(),
      targetHeight: (height * scale).round(),
    );
    final image = (await codec.getNextFrame()).image;
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return png == null ? null : TagPicture(png.buffer.asUint8List(), 'image/png');
  } catch (_) {
    return null;
  }
}
