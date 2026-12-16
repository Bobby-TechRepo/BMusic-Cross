import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:audio_metadata_reader/audio_metadata_reader.dart';
import 'package:path/path.dart' as p;

import '../../utils/hash.dart';
import '../models/song.dart';
import '../tags/audio_tags.dart';
import '../tags/tag_file.dart';

/// Finds songs in folders and reads their tags. Everything runs in a background isolate.
///
/// Results are kept in an index file, so later scans only open files that are new or changed.
abstract final class FolderScanner {
  static const audioExtensions = {
    '.mp3', '.m4a', '.m4b', '.aac', '.flac', '.ogg', '.oga', '.opus', '.wav', //
    '.wma', '.aif', '.aiff', '.aifc', '.alac', '.ape', '.wv', '.mka', '.mp2',
  };

  /// 2: tags and lengths are read by this app's own code. Older entries are read again.
  static const _indexVersion = 2;
  static const _coverNames = ['cover', 'folder', 'front', 'album', 'albumart'];
  static const _coverExtensions = ['.jpg', '.jpeg', '.png', '.webp'];

  /// The songs of the last scan that are inside [roots], without touching the files.
  static Future<List<Song>?> readIndex(String indexPath, List<String> roots) => Isolate.run(() {
    final index = _loadIndex(indexPath);
    if (index.isEmpty) return null;
    return [
      for (final entry in index.values)
        if (roots.any((root) => _isInside(root, entry['path'] as String))) _toSong(entry),
    ];
  });

  static Future<List<Song>> scan(
    String indexPath,
    List<String> roots, {
    void Function(int filesSeen)? onProgress,
  }) async {
    final progress = ReceivePort();
    final subscription = progress.listen((count) => onProgress?.call(count as int));
    try {
      return await _scanInBackground(indexPath, roots, progress.sendPort);
    } finally {
      await subscription.cancel();
      progress.close();
    }
  }

  /// Separate from [scan] because a closure sent to an isolate takes everything around it
  /// along, and [scan]'s onProgress leads to objects that cannot be sent.
  static Future<List<Song>> _scanInBackground(
    String indexPath,
    List<String> roots,
    SendPort port,
  ) => Isolate.run(() => _scan(indexPath, roots, port));

  /// The picture inside the file, or else a cover image next to it.
  static Future<Uint8List?> artwork(String path) => Isolate.run(() {
    final picture = _embeddedPicture(path);
    if (picture != null && picture.isNotEmpty) return picture;
    try {
      final images = <String, File>{
        for (final file in Directory(p.dirname(path)).listSync().whereType<File>())
          p.basename(file.path).toLowerCase(): file,
      };
      for (final name in _coverNames) {
        for (final extension in _coverExtensions) {
          final file = images['$name$extension'];
          if (file != null) return file.readAsBytesSync();
        }
      }
    } on FileSystemException {
      // The folder is gone.
    }
    return null;
  });

  static Uint8List? _embeddedPicture(String path) {
    try {
      final known = readSongSync(path);
      if (known != null) return known.tags.picture?.bytes;
      final pictures = readMetadata(File(path), getImage: true).pictures;
      final front = pictures.where((pic) => pic.pictureType == PictureType.coverFront);
      return (front.firstOrNull ?? pictures.firstOrNull)?.bytes;
    } catch (_) {
      return null; // Unreadable tags: a cover file may still be there.
    }
  }

  static List<Song> _scan(String indexPath, List<String> roots, SendPort progress) {
    final index = _loadIndex(indexPath);
    final found = <String, Map<String, dynamic>>{};
    var changed = false;
    var lastReport = DateTime.now();

    void visit(Directory directory) {
      final List<FileSystemEntity> entries;
      try {
        entries = directory.listSync(followLinks: false);
      } on FileSystemException {
        return; // No permission, or removed meanwhile.
      }
      for (final entity in entries) {
        final name = p.basename(entity.path);
        if (name.startsWith('.') || name.startsWith(r'$')) continue;
        if (entity is Directory) {
          visit(entity);
        } else if (entity is File && audioExtensions.contains(p.extension(name).toLowerCase())) {
          if (found.containsKey(entity.path)) continue;
          final stat = entity.statSync();
          if (stat.type != FileSystemEntityType.file) continue;
          final old = index[entity.path];
          final modified = stat.modified.millisecondsSinceEpoch;
          if (old != null && old['size'] == stat.size && old['modified'] == modified) {
            found[entity.path] = old;
          } else {
            found[entity.path] = _readFile(entity, stat, old);
            changed = true;
          }
          final now = DateTime.now();
          if (now.difference(lastReport).inMilliseconds > 150) {
            lastReport = now;
            progress.send(found.length);
          }
        }
      }
    }

    final missing = <String>[];
    for (final root in roots) {
      final directory = Directory(root);
      directory.existsSync() ? visit(directory) : missing.add(root);
    }
    // Remember the songs of an unplugged drive, so plugging it back in is quick.
    final kept = {
      for (final entry in index.entries)
        if (missing.any((root) => _isInside(root, entry.key))) entry.key: entry.value,
    };
    if (changed || found.length + kept.length != index.length) {
      _saveIndex(indexPath, [...found.values, ...kept.values]);
    }
    return found.values.map(_toSong).toList();
  }

  static bool _isInside(String root, String path) => path == root || p.isWithin(root, path);

  static Map<String, dynamic> _readFile(File file, FileStat stat, Map<String, dynamic>? old) {
    final tags = _readTags(file);
    // For a copied file the modified time is the original's, while the "changed" time is when
    // it arrived here. Keep the first answer, so editing tags later does not make it new.
    final added = stat.modified.isAfter(stat.changed) ? stat.modified : stat.changed;
    return {
      'path': file.path,
      'size': stat.size,
      'modified': stat.modified.millisecondsSinceEpoch,
      'added': old?['added'] ?? added.millisecondsSinceEpoch ~/ 1000,
      ...tags,
    };
  }

  static Map<String, Object?> _readTags(File file) {
    try {
      final known = readSongSync(file.path);
      if (known != null) {
        final tags = known.tags;
        return {
          'title': _clean(tags[TagField.title]),
          'artist': _clean(tags[TagField.artist]),
          'album': _clean(tags[TagField.album]),
          'albumArtist': _clean(tags[TagField.albumArtist]),
          'track': _number(tags[TagField.disc]) * 1000 + _number(tags[TagField.track]),
          'duration': known.durationMs,
        };
      }
      // The rarer formats.
      final tags = readMetadata(file);
      return {
        'title': _clean(tags.title),
        'artist': _clean(tags.artist) ?? _clean(tags.performers.firstOrNull),
        'album': _clean(tags.album),
        'albumArtist': _clean(tags.albumArtist),
        'track': (tags.discNumber ?? 0) * 1000 + (tags.trackNumber ?? 0),
        'duration': tags.duration?.inMilliseconds ?? 0,
      };
    } catch (_) {
      // Unknown or damaged: the file name still identifies the song.
      return {'track': 0, 'duration': 0};
    }
  }

  /// "3" or "3/12".
  static int _number(String text) => int.tryParse(text.split('/').first.trim()) ?? 0;

  static String? _clean(String? text) {
    final clean = text?.replaceAll('\u0000', '').trim() ?? '';
    return clean.isEmpty ? null : clean;
  }

  static Song _toSong(Map<String, dynamic> entry) {
    final path = entry['path'] as String;
    final directory = p.dirname(path);
    final artist = entry['artist'] as String? ?? unknownArtist;
    // Like MediaStore, a song without an album tag belongs to its folder's "album".
    final album = entry['album'] as String? ?? p.basename(directory);
    final albumArtist = entry['albumArtist'] as String? ?? '';
    // Two different albums can share a name ("Greatest Hits"): the album artist tells them
    // apart, or the folder when there is none.
    final albumOwner = albumArtist.isEmpty ? directory : albumArtist.toLowerCase();
    return Song(
      id: stableId(path),
      displayName: p.basename(path),
      title: entry['title'] as String? ?? p.basenameWithoutExtension(path),
      artist: artist,
      album: album,
      durationMs: entry['duration'] as int,
      albumId: stableId('${album.toLowerCase()}\u0000$albumOwner'),
      artistId: stableId(artist.toLowerCase()),
      albumArtist: albumArtist,
      track: entry['track'] as int,
      dateAdded: entry['added'] as int,
      path: path,
    );
  }

  static Map<String, Map<String, dynamic>> _loadIndex(String indexPath) {
    try {
      final json = jsonDecode(File(indexPath).readAsStringSync()) as Map<String, dynamic>;
      // Only the dates songs were added still count in an older index.
      final outdated = json['version'] != _indexVersion;
      return {
        for (final entry in (json['files'] as List).cast<Map<String, dynamic>>())
          entry['path'] as String: {...entry, if (outdated) 'size': -1},
      };
    } catch (_) {
      return {}; // First run, or a damaged index: scan from scratch.
    }
  }

  static void _saveIndex(String indexPath, List<Map<String, dynamic>> files) {
    try {
      File('$indexPath.tmp')
        ..writeAsStringSync(jsonEncode({'version': _indexVersion, 'files': files}))
        ..renameSync(indexPath);
    } on FileSystemException {
      // Only costs time at the next start.
    }
  }
}
