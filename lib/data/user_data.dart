import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:sqflite_common/sqlite_api.dart';

import 'listening_stats.dart';
import 'models/song.dart';

class Playlist {
  const Playlist({required this.id, required this.name, this.count = 0, this.durationMs = 0});

  final int id;
  final String name;
  final int count;
  final int durationMs;
}

class PlayCount {
  const PlayCount({required this.song, required this.played, required this.lastPlayed});

  final int song;
  final int played;

  /// Epoch milliseconds.
  final int lastPlayed;
}

/// One counted listen of a song, as it was tagged then.
class ListenEvent {
  const ListenEvent(this.song, this.at);

  final Song song;

  /// Epoch milliseconds.
  final int at;
}

/// Playlists, favourites, play counts and listening history, in a database with the same
/// tables as the Android app's. The small lists every screen needs are kept in memory.
class UserData extends ChangeNotifier {
  UserData._(this._db);

  final Database _db;

  List<int> _favourites = const [];
  Set<int> _favouriteSet = const {};
  List<Playlist> _playlists = const [];
  List<PlayCount> _playCounts = const [];
  bool _disposed = false;

  /// Favourite song IDs, by title.
  List<int> get favourites => _favourites;
  List<Playlist> get playlists => _playlists;
  List<PlayCount> get playCounts => _playCounts;

  bool isFavourite(int? songId) => songId != null && _favouriteSet.contains(songId);

  /// Play counts, most played first.
  List<PlayCount> get mostPlayed => [..._playCounts]..sort((a, b) => b.played.compareTo(a.played));

  /// The 20 songs played last, newest first.
  List<PlayCount> get lastPlayed {
    final sorted = [..._playCounts]..sort((a, b) => b.lastPlayed.compareTo(a.lastPlayed));
    return sorted.take(20).toList();
  }

  static Future<UserData> open(DatabaseFactory factory, String path) async {
    final db = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(version: 1, onCreate: (db, _) => _create(db)),
    );
    final data = UserData._(db);
    await data._reloadAll();
    return data;
  }

  static Future<void> _create(Database db) async {
    final batch = db.batch()
      ..execute(
        'CREATE TABLE favourites (song INTEGER PRIMARY KEY NOT NULL, title TEXT NOT NULL, '
        'favourite INTEGER NOT NULL DEFAULT 1)',
      )
      ..execute(
        'CREATE TABLE player_counter (song INTEGER PRIMARY KEY NOT NULL, title TEXT NOT NULL, '
        'played INTEGER NOT NULL, last_played INTEGER NOT NULL)',
      )
      ..execute(
        'CREATE TABLE playlists (id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, '
        'title TEXT NOT NULL, duration INTEGER, count INTEGER NOT NULL DEFAULT 0, '
        'checked INTEGER NOT NULL DEFAULT 0)',
      )
      ..execute(
        'CREATE TABLE playlist_songs (id INTEGER NOT NULL, title TEXT NOT NULL, '
        'display_name TEXT NOT NULL, artist TEXT NOT NULL, album TEXT NOT NULL, '
        'duration INTEGER NOT NULL, playlist INTEGER NOT NULL, '
        'album_id INTEGER NOT NULL DEFAULT -1, position INTEGER NOT NULL DEFAULT 0, '
        'PRIMARY KEY (id, playlist))',
      )
      ..execute(
        'CREATE TABLE listen_events (id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, '
        'song INTEGER NOT NULL, title TEXT NOT NULL, artist TEXT NOT NULL, album TEXT NOT NULL, '
        'listened_at INTEGER NOT NULL, duration_ms INTEGER NOT NULL)',
      )
      ..execute('CREATE INDEX index_listen_events_listened_at ON listen_events (listened_at)');
    await batch.commit(noResult: true);
  }

  Future<void> _reloadAll() async {
    await _loadFavourites();
    await _loadPlaylists();
    await _loadPlayCounts();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> close() => _db.close();

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  // Favourites

  Future<void> _loadFavourites() async {
    final rows = await _db.query('favourites', columns: ['song'], orderBy: 'title ASC');
    _favourites = [for (final row in rows) row['song']! as int];
    _favouriteSet = _favourites.toSet();
  }

  Future<void> toggleFavourite(Song song) async {
    if (isFavourite(song.id)) {
      await removeFavourites([song.id]);
    } else {
      await addFavourites([song]);
    }
  }

  Future<void> addFavourites(Iterable<Song> songs) async {
    final batch = _db.batch();
    for (final song in songs) {
      batch.insert('favourites', {
        'song': song.id,
        'title': song.title,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    await batch.commit(noResult: true);
    await _loadFavourites();
    _notify();
  }

  Future<void> removeFavourites(Iterable<int> songIds) async {
    final batch = _db.batch();
    for (final id in songIds) {
      batch.delete('favourites', where: 'song = ?', whereArgs: [id]);
    }
    await batch.commit(noResult: true);
    await _loadFavourites();
    _notify();
  }

  // Play counts and history

  Future<void> _loadPlayCounts() async {
    final rows = await _db.query('player_counter');
    _playCounts = [
      for (final row in rows)
        PlayCount(
          song: row['song']! as int,
          played: row['played']! as int,
          lastPlayed: row['last_played']! as int,
        ),
    ];
  }

  /// Records one counted listen.
  Future<void> recordListen(Song song, {int? atMs}) async {
    final now = atMs ?? DateTime.now().millisecondsSinceEpoch;
    await _db.transaction((txn) async {
      final updated = await txn.rawUpdate(
        'UPDATE player_counter SET played = played + 1, last_played = ? WHERE song = ?',
        [now, song.id],
      );
      if (updated == 0) {
        await txn.insert('player_counter', {
          'song': song.id,
          'title': song.title,
          'played': 1,
          'last_played': now,
        });
      }
      await txn.insert('listen_events', {
        'song': song.id,
        'title': song.title,
        'artist': song.artist,
        'album': song.album,
        'listened_at': now,
        'duration_ms': song.durationMs,
      });
    });
    await _loadPlayCounts();
    _notify();
  }

  /// Every counted listen, oldest first.
  Future<List<ListenEvent>> listenEvents() async => [
    for (final row in await _db.query('listen_events', orderBy: 'listened_at ASC'))
      ListenEvent(
        Song(
          id: row['song']! as int,
          displayName: row['title']! as String,
          title: row['title']! as String,
          artist: row['artist']! as String,
          album: row['album']! as String,
          durationMs: row['duration_ms']! as int,
        ),
        row['listened_at']! as int,
      ),
  ];

  /// Adds listens from a backup; ones that are already here are skipped. Returns how many were
  /// new.
  Future<int> addListenEvents(Iterable<ListenEvent> events) async {
    final known = {
      for (final row in await _db.query('listen_events', columns: ['song', 'listened_at']))
        (row['song']! as int, row['listened_at']! as int),
    };
    final batch = _db.batch();
    var added = 0;
    for (final ListenEvent(:song, :at) in events) {
      if (!known.add((song.id, at))) continue;
      batch.insert('listen_events', {
        'song': song.id,
        'title': song.title,
        'artist': song.artist,
        'album': song.album,
        'listened_at': at,
        'duration_ms': song.durationMs,
      });
      added++;
    }
    await batch.commit(noResult: true);
    return added;
  }

  /// Raises play counts to those of a backup; never lowers one. Returns how many changed.
  Future<int> mergePlayCounts(Map<Song, PlayCount> counts) async {
    final known = {for (final count in _playCounts) count.song: count};
    final batch = _db.batch();
    var changed = 0;
    for (final MapEntry(key: song, value: saved) in counts.entries) {
      final old = known[song.id];
      if (old != null && saved.played <= old.played && saved.lastPlayed <= old.lastPlayed) {
        continue;
      }
      batch.insert('player_counter', {
        'song': song.id,
        'title': song.title,
        'played': max(saved.played, old?.played ?? 0),
        'last_played': max(saved.lastPlayed, old?.lastPlayed ?? 0),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      changed++;
    }
    await batch.commit(noResult: true);
    await _loadPlayCounts();
    _notify();
    return changed;
  }

  Future<ListeningStats> stats(StatsPeriod period, {DateTime? now, int limit = 10}) async {
    final today = now ?? DateTime.now();
    final since = period.since(today).millisecondsSinceEpoch;
    Future<List<Map<String, Object?>>> query(String sql) =>
        _db.rawQuery(sql.replaceFirst('%', 'FROM listen_events WHERE listened_at >= ?'), [since]);

    final totals = (await query(
      'SELECT COUNT(*) AS plays, COUNT(DISTINCT song) AS songs, '
      'COALESCE(SUM(duration_ms), 0) AS time, MIN(listened_at) AS first %',
    )).single;
    final songs = await query(
      'SELECT song, title, artist, COUNT(*) AS plays, MAX(listened_at) AS latest % '
      'GROUP BY song ORDER BY plays DESC, latest DESC LIMIT $limit',
    );
    final artists = await query(
      'SELECT artist, COUNT(*) AS plays, MAX(listened_at) AS latest % '
      'GROUP BY artist ORDER BY plays DESC, latest DESC LIMIT ${limit ~/ 2}',
    );
    final times = [
      for (final row in await query('SELECT listened_at %'))
        DateTime.fromMillisecondsSinceEpoch(row['listened_at']! as int),
    ];
    var days = period.days ?? 0;
    if (totals['first'] case final int first when period.days == null) {
      final start = DateTime.fromMillisecondsSinceEpoch(first);
      days =
          DateTime.utc(
            today.year,
            today.month,
            today.day,
          ).difference(DateTime.utc(start.year, start.month, start.day)).inDays +
          1;
    }
    return ListeningStats(
      plays: totals['plays']! as int,
      distinctSongs: totals['songs']! as int,
      listenedMs: totals['time']! as int,
      days: days,
      topSongs: [
        for (final row in songs)
          SongPlays(
            song: row['song']! as int,
            title: row['title']! as String,
            artist: row['artist']! as String,
            plays: row['plays']! as int,
          ),
      ],
      topArtists: [
        for (final row in artists) ArtistPlays(row['artist']! as String, row['plays']! as int),
      ],
      activity: activityBuckets(period, times, today),
    );
  }

  // Playlists

  Future<void> _loadPlaylists() async {
    final rows = await _db.query('playlists', orderBy: 'id ASC');
    _playlists = [
      for (final row in rows)
        Playlist(
          id: row['id']! as int,
          name: row['title']! as String,
          count: row['count']! as int,
          durationMs: row['duration'] as int? ?? 0,
        ),
    ];
  }

  Playlist? playlistById(int id) => _playlists.where((p) => p.id == id).firstOrNull;

  /// Creates a playlist holding [songs], in order, and returns its ID.
  Future<int> createPlaylist(String name, [Iterable<Song> songs = const []]) async {
    final id = await _db.insert('playlists', {'title': name.trim(), 'duration': 0});
    await addToPlaylist(id, songs);
    return id;
  }

  Future<void> renamePlaylist(int id, String name) async {
    final clean = name.trim();
    if (clean.isEmpty) return;
    await _db.update('playlists', {'title': clean}, where: 'id = ?', whereArgs: [id]);
    await _loadPlaylists();
    _notify();
  }

  Future<void> deletePlaylist(int id) async {
    await _db.transaction((txn) async {
      await txn.delete('playlists', where: 'id = ?', whereArgs: [id]);
      await txn.delete('playlist_songs', where: 'playlist = ?', whereArgs: [id]);
    });
    await _loadPlaylists();
    _notify();
  }

  /// The playlist's songs as they were when added; prefer the live library's version.
  Future<List<Song>> playlistSongs(int id) async {
    final rows = await _db.query(
      'playlist_songs',
      where: 'playlist = ?',
      whereArgs: [id],
      orderBy: 'position ASC, rowid ASC',
    );
    return [
      for (final row in rows)
        Song(
          id: row['id']! as int,
          displayName: row['display_name']! as String,
          title: row['title']! as String,
          artist: row['artist']! as String,
          album: row['album']! as String,
          durationMs: row['duration']! as int,
          albumId: row['album_id']! as int,
        ),
    ];
  }

  /// Appends songs that are not in the playlist yet.
  Future<void> addToPlaylist(int id, Iterable<Song> songs) async {
    await _db.transaction((txn) async {
      final last = await txn.rawQuery(
        'SELECT COALESCE(MAX(position), -1) AS last FROM playlist_songs WHERE playlist = ?',
        [id],
      );
      var position = (last.first['last']! as int) + 1;
      final batch = txn.batch();
      for (final song in songs) {
        batch.insert('playlist_songs', {
          'id': song.id,
          'title': song.title,
          'display_name': song.displayName,
          'artist': song.artist,
          'album': song.album,
          'duration': song.durationMs,
          'playlist': id,
          'album_id': song.albumId,
          'position': position++,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
      await batch.commit(noResult: true);
      await _refreshDetails(txn, id);
    });
    await _loadPlaylists();
    _notify();
  }

  Future<void> removeFromPlaylist(int id, Iterable<int> songIds) async {
    await _db.transaction((txn) async {
      final batch = txn.batch();
      for (final song in songIds) {
        batch.delete('playlist_songs', where: 'playlist = ? AND id = ?', whereArgs: [id, song]);
      }
      await batch.commit(noResult: true);
      await _refreshDetails(txn, id);
    });
    await _loadPlaylists();
    _notify();
  }

  /// Saves a new order: [songIds] is the full playlist, first to last.
  Future<void> reorderPlaylist(int id, List<int> songIds) async {
    final batch = _db.batch();
    for (final (position, song) in songIds.indexed) {
      batch.update(
        'playlist_songs',
        {'position': position},
        where: 'playlist = ? AND id = ?',
        whereArgs: [id, song],
      );
    }
    await batch.commit(noResult: true);
    _notify();
  }

  Future<void> _refreshDetails(DatabaseExecutor db, int id) => db.rawUpdate(
    'UPDATE playlists SET '
    'count = (SELECT COUNT(*) FROM playlist_songs WHERE playlist = ?1), '
    'duration = (SELECT COALESCE(SUM(duration), 0) FROM playlist_songs WHERE playlist = ?1) '
    'WHERE id = ?1',
    [id],
  );
}
