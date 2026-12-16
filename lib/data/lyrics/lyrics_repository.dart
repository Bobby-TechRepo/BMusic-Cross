import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import '../models/song.dart';
import '../tags/song_tags.dart';
import 'lyrics.dart';

class LyricsResult {
  const LyricsResult(this.lyrics, {this.imported = false});

  final Lyrics? lyrics;

  /// Whether they come from a file the user imported.
  final bool imported;
}

/// Finds a song's lyrics: an imported .lrc file first, then one lying next to the song (on
/// desktop; Android does not let apps read those), then the lyrics in the song's tags.
class LyricsRepository {
  LyricsRepository(this._directory, this._tags, {required this.readSidecars});

  static const maxFileBytes = 1024 * 1024;

  final String _directory;
  final SongTagCache _tags;
  final bool readSidecars;

  File _imported(int songId) => File(p.join(_directory, '$songId.lrc'));

  Future<LyricsResult> load(Song song) async {
    final imported = await _readFile(_imported(song.id));
    if (imported != null) return LyricsResult(imported, imported: true);
    if (readSidecars && song.path.isNotEmpty) {
      final beside = await _readFile(File('${p.withoutExtension(song.path)}.lrc'));
      if (beside != null) return LyricsResult(beside);
    }
    return LyricsResult((await _tags.load(song)).lyrics);
  }

  static Future<Lyrics?> _readFile(File file) async {
    try {
      if (!await file.exists() || await file.length() > maxFileBytes) return null;
      return parseLyrics(decodeLyrics(await file.readAsBytes()));
    } on FileSystemException {
      return null;
    }
  }

  /// Keeps [text] as the song's lyrics. False when it holds none, or when the song already has
  /// imported lyrics and [overwrite] is off.
  Future<bool> import(Song song, String text, {bool overwrite = true}) async {
    final file = _imported(song.id);
    if (!overwrite && await file.exists()) return false;
    if (parseLyrics(text) == null) return false;
    await Directory(_directory).create(recursive: true);
    await file.writeAsString(text, flush: true);
    return true;
  }

  Future<void> removeImported(Song song) async {
    final file = _imported(song.id);
    if (await file.exists()) await file.delete();
  }

  /// Every imported file as song ID and text, for backups.
  Future<Map<int, String>> allImported() async {
    final directory = Directory(_directory);
    if (!await directory.exists()) return const {};
    final found = <int, String>{};
    await for (final file in directory.list()) {
      final id = int.tryParse(p.basenameWithoutExtension(file.path));
      if (file is! File || id == null || p.extension(file.path) != '.lrc') continue;
      try {
        found[id] = await file.readAsString();
      } on FileSystemException {
        // Leave it out.
      }
    }
    return found;
  }
}

/// UTF-16 when the file says so, UTF-8 when it is valid, else Latin-1 like many old files.
String decodeLyrics(Uint8List bytes) {
  if (bytes.length >= 2) {
    final little = bytes[0] == 0xFF && bytes[1] == 0xFE;
    if (little || (bytes[0] == 0xFE && bytes[1] == 0xFF)) {
      return String.fromCharCodes([
        for (var i = 2; i + 1 < bytes.length; i += 2)
          little ? bytes[i] | bytes[i + 1] << 8 : bytes[i] << 8 | bytes[i + 1],
      ]);
    }
  }
  try {
    return utf8.decode(bytes);
  } on FormatException {
    return latin1.decode(bytes);
  }
}
