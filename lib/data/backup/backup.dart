import 'dart:convert';

import '../../utils/text.dart';
import '../library/music_library.dart';
import '../lyrics/lyrics_repository.dart';
import '../models/song.dart';
import '../user_data.dart';

/// What a restore changed, for the message shown afterwards.
class RestoreResult {
  const RestoreResult({
    this.favourites = 0,
    this.playlists = 0,
    this.playlistSongs = 0,
    this.lyrics = 0,
    this.missingSongs = 0,
  });

  final int favourites;
  final int playlists;
  final int playlistSongs;
  final int lyrics;

  /// Songs in the backup that are not on this device.
  final int missingSongs;
}

class BackupFile {
  const BackupFile(this.text, {required this.favourites, required this.playlists});

  final String text;
  final int favourites;
  final int playlists;
}

/// Saves and restores favourites, playlists, play counts, listening history and imported
/// lyrics. The file format is the original Android app's, so its backups can be restored here.
///
/// Restoring only adds: nothing is deleted, a playlist of the same name gains the missing
/// songs, and the higher play count wins.
class BackupManager {
  BackupManager(this._library, this._userData, this._lyrics);

  static const _version = 1;

  final MusicLibrary _library;
  final UserData _userData;
  final LyricsRepository _lyrics;

  static String suggestedFileName(DateTime now) =>
      'BMusic-backup-${now.toIso8601String().substring(0, 10)}.json';

  Future<BackupFile> export({DateTime? now}) async {
    final lyrics = await _lyrics.allImported();
    final favourites = _library.songsById(_userData.favourites);
    final playlists = _userData.playlists;
    final json = {
      'version': _version,
      'createdAt': (now ?? DateTime.now()).millisecondsSinceEpoch,
      'favourites': favourites.map(_describe).toList(),
      'playlists': [
        for (final playlist in playlists)
          {
            'name': playlist.name,
            'songs': [
              for (final song in await _userData.playlistSongs(playlist.id))
                _describe(_library.songById(song.id) ?? song),
            ],
          },
      ],
      'playCounts': [
        for (final count in _userData.playCounts)
          if (_library.songById(count.song) case final song?)
            {'song': _describe(song), 'played': count.played, 'lastPlayed': count.lastPlayed},
      ],
      'listens': [
        for (final event in await _userData.listenEvents())
          {'song': _describe(event.song), 'at': event.at},
      ],
      'lyrics': [
        for (final MapEntry(key: id, value: text) in lyrics.entries)
          if (_library.songById(id) case final song?) {'song': _describe(song), 'lrc': text},
      ],
    };
    return BackupFile(
      const JsonEncoder.withIndent('  ').convert(json),
      favourites: favourites.length,
      playlists: playlists.length,
    );
  }

  static Map<String, Object> _describe(Song song) => {
    'id': song.id,
    'title': song.title,
    'artist': song.artist,
    'album': song.album,
    'durationMs': song.durationMs,
  };

  /// Throws a [FormatException] when [text] is not a BMusic backup.
  Future<RestoreResult> restore(String text) async {
    final json = jsonDecode(text);
    if (json is! Map<String, dynamic> || json['version'] is! int) {
      throw const FormatException('Not a BMusic backup');
    }
    final matcher = SongMatcher(_library.allSongs);
    final missing = <String>{};

    /// The entries of one list whose song is on this device.
    Iterable<(Song, Map<String, dynamic>)> entries(
      Object? list, [
      Object? Function(Map<String, dynamic> entry)? songOf,
    ]) sync* {
      for (final entry in (list as List? ?? const []).whereType<Map<String, dynamic>>()) {
        final saved = songOf == null ? entry : songOf(entry);
        if (saved is! Map<String, dynamic>) continue;
        final song = matcher.match(saved);
        if (song == null) {
          missing.add('${saved['id']}|${saved['title']}');
        } else {
          yield (song, entry);
        }
      }
    }

    Object? nested(Map<String, dynamic> entry) => entry['song'];

    final favourites = [
      for (final (song, _) in entries(json['favourites']))
        if (!_userData.isFavourite(song.id)) song,
    ];
    await _userData.addFavourites(favourites);

    var created = 0;
    var playlistSongs = 0;
    for (final saved
        in (json['playlists'] as List? ?? const []).whereType<Map<String, dynamic>>()) {
      final name = '${saved['name'] ?? ''}'.trim();
      if (name.isEmpty) continue;
      final songs = [for (final (song, _) in entries(saved['songs'])) song];
      final same = _userData.playlists
          .where((playlist) => playlist.name.toLowerCase() == name.toLowerCase())
          .firstOrNull;
      final before = same?.count ?? 0;
      if (same == null) created++;
      final id = same?.id ?? await _userData.createPlaylist(name);
      await _userData.addToPlaylist(id, songs);
      playlistSongs += (_userData.playlistById(id)?.count ?? 0) - before;
    }

    int number(Object? value) => value is num ? value.toInt() : 0;
    await _userData.mergePlayCounts({
      for (final (song, entry) in entries(json['playCounts'], nested))
        song: PlayCount(
          song: song.id,
          played: number(entry['played']),
          lastPlayed: number(entry['lastPlayed']),
        ),
    });
    await _userData.addListenEvents([
      for (final (song, entry) in entries(json['listens'], nested))
        ListenEvent(song, number(entry['at'])),
    ]);

    var lyrics = 0;
    for (final (song, entry) in entries(json['lyrics'], nested)) {
      if (await _lyrics.import(song, '${entry['lrc'] ?? ''}', overwrite: false)) lyrics++;
    }
    return RestoreResult(
      favourites: favourites.length,
      playlists: created,
      playlistSongs: playlistSongs,
      lyrics: lyrics,
      missingSongs: missing.length,
    );
  }
}

/// Finds backed-up songs in this library. The same ID only counts when the title matches too,
/// because IDs differ between devices. Otherwise title and artist must match, preferring a
/// length within three seconds.
class SongMatcher {
  SongMatcher(Iterable<Song> library) {
    for (final song in library) {
      _byId[song.id] = song;
      (_byName[_key(song.title, song.artist)] ??= []).add(song);
    }
  }

  final _byId = <int, Song>{};
  final _byName = <String, List<Song>>{};

  static String _key(Object? title, Object? artist) =>
      '${foldText('${title ?? ''}').trim()}\u0000${foldText('${artist ?? ''}').trim()}';

  Song? match(Map<String, dynamic> saved) {
    final same = _byId[saved['id']];
    if (same != null && _key(same.title, '') == _key(saved['title'], '')) return same;
    final found = _byName[_key(saved['title'], saved['artist'])];
    if (found == null) return null;
    final length = saved['durationMs'];
    return found
            .where((s) => length is int && length > 0 && (s.durationMs - length).abs() <= 3000)
            .firstOrNull ??
        found.first;
  }
}
