import 'dart:convert';
import 'dart:typed_data';

import '../library/music_library.dart';
import '../user_data.dart';
import 'm3u.dart';

class M3uImportResult {
  const M3uImportResult(this.playlistName, this.added, this.missing);

  final String playlistName;
  final int added;
  final int missing;
}

/// Imports and exports playlists as M3U files.
class PlaylistTransfer {
  PlaylistTransfer(this._library, this._userData);

  final MusicLibrary _library;
  final UserData _userData;

  static String suggestedFileName(String playlistName) {
    final clean = playlistName.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_').trim();
    return '${clean.isEmpty ? 'playlist' : clean}.m3u8';
  }

  Future<String> exportM3u(int playlistId) async {
    final songs = await _userData.playlistSongs(playlistId);
    return M3u.format([
      for (final song in songs.map((s) => _library.songById(s.id) ?? s))
        M3uEntry(
          song.path.isEmpty ? song.displayName : song.path,
          title: song.title,
          artist: song.artist,
          durationMs: song.durationMs,
        ),
    ]);
  }

  /// Returns null when the file lists no songs at all.
  Future<M3uImportResult?> importM3u(Uint8List bytes, String suggestedName) async {
    final entries = M3u.parse(decodeText(bytes));
    if (entries.isEmpty) return null;
    final matcher = M3uMatcher(_library.allSongs);
    final matches = entries.map(matcher.match).toList();
    final songs = {for (final song in matches.nonNulls) song.id: song}.values.toList();
    final base = suggestedName.trim().isEmpty ? 'Imported playlist' : suggestedName.trim();
    final name = uniquePlaylistName(base, _userData.playlists.map((p) => p.name));
    if (songs.isNotEmpty) await _userData.createPlaylist(name, songs);
    return M3uImportResult(name, songs.length, matches.where((song) => song == null).length);
  }

  /// UTF-8 when it is valid, otherwise Latin-1, which older .m3u files use.
  static String decodeText(Uint8List bytes) {
    try {
      return utf8.decode(bytes);
    } on FormatException {
      return latin1.decode(bytes);
    }
  }
}
