import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../utils/text.dart';
import '../app_settings.dart';
import '../models/song.dart';
import 'library_source.dart';

/// The loaded music library and its state. Reloads itself when the source changes.
class MusicLibrary extends ChangeNotifier {
  MusicLibrary(this.source, this._settings) {
    _hideShort = _settings.hideShortSongs;
    _settings.addListener(_settingsChanged);
  }

  /// With "Hide short songs" on, songs shorter than this (ringtones, voice notes) are hidden.
  static const shortSongMs = 60000;
  static const recentlyAddedLimit = 10;

  final LibrarySource source;
  final AppSettings _settings;
  StreamSubscription<void>? _subscription;
  late bool _hideShort;
  bool _started = false;
  bool _loading = false;
  bool _reloadAgain = false;
  bool _disposed = false;

  bool loaded = false;
  bool permissionDenied = false;
  bool failed = false;

  /// Files seen so far by a running desktop scan; null when none is running.
  int? scanProgress;

  List<Song> _all = const [];
  Map<int, Song> _byId = const {};

  /// Every song, short ones included.
  List<Song> get allSongs => _all;

  /// The songs shown in lists.
  List<Song> songs = const [];
  List<Album> albums = const [];
  List<Artist> artists = const [];

  /// The most recently added songs, newest first.
  List<Song> recentlyAdded = const [];

  Map<int, Album> _albumsById = const {};
  Map<int, Artist> _artistsById = const {};

  Song? songById(int id) => _byId[id];
  Album? albumById(int id) => _albumsById[id];
  Artist? artistById(int id) => _artistsById[id];

  List<Song> songsById(Iterable<int> ids) => [for (final id in ids) ?_byId[id]];

  /// Asks for permission if needed, then loads.
  Future<void> start() async {
    if (_started && !permissionDenied && !failed) return;
    _started = true;
    final granted = await source.hasPermission() || await source.requestPermission();
    await _permissionKnown(granted);
  }

  /// Picks up permission granted in the system settings.
  Future<void> recheckPermission() async {
    if (permissionDenied && await source.hasPermission()) await _permissionKnown(true);
  }

  Future<void> _permissionKnown(bool granted) async {
    permissionDenied = !granted;
    if (!granted) {
      loaded = true;
      _notify();
      return;
    }
    _subscription ??= source.changes.listen((_) => reload());
    if (_all.isEmpty) {
      loaded = false;
      _notify();
      final cached = await source.cached();
      if (cached != null && cached.isNotEmpty) _install(cached);
    }
    await reload();
  }

  Future<void> reload() async {
    if (_loading) {
      _reloadAgain = true;
      return;
    }
    _loading = true;
    try {
      do {
        _reloadAgain = false;
        _install(
          await source.load(
            onProgress: (count) {
              scanProgress = count;
              _notify();
            },
          ),
        );
      } while (_reloadAgain);
      failed = false;
    } catch (error, stack) {
      debugPrint('Could not load the library: $error\n$stack');
      failed = _all.isEmpty;
      loaded = true;
    } finally {
      _loading = false;
      scanProgress = null;
      _notify();
    }
  }

  void _settingsChanged() {
    if (_settings.hideShortSongs == _hideShort) return;
    _hideShort = _settings.hideShortSongs;
    _filter();
    _notify();
  }

  void _install(List<Song> found) {
    _all = found;
    _byId = {for (final song in found) song.id: song};
    _filter();

    final newest = [...found]..sort((a, b) => b.dateAdded.compareTo(a.dateAdded));
    recentlyAdded = newest.take(recentlyAddedLimit).toList();

    final byAlbum = <int, List<Song>>{};
    final byArtist = <int, List<Song>>{};
    for (final song in found) {
      if (song.albumId != -1) (byAlbum[song.albumId] ??= []).add(song);
      if (song.artistId != -1) (byArtist[song.artistId] ??= []).add(song);
    }
    albums = _sortedByName([
      for (final MapEntry(key: id, value: songs) in byAlbum.entries)
        Album(
          id: id,
          name: songs.first.album,
          artist: _albumArtist(songs),
          songs: _albumOrder(songs),
        ),
    ], (album) => album.name);
    _albumsById = {for (final album in albums) album.id: album};
    artists = _sortedByName([
      for (final MapEntry(key: id, value: songs) in byArtist.entries)
        Artist(
          id: id,
          name: songs.first.artist,
          songs: _sortedByName(songs, (song) => song.title),
          albums: _sortedByName([
            for (final albumId in {for (final song in songs) song.albumId}) ?_albumsById[albumId],
          ], (album) => album.name),
        ),
    ], (artist) => artist.name);
    _artistsById = {for (final artist in artists) artist.id: artist};
    loaded = true;
    _notify();
  }

  void _filter() {
    // A song of unknown length (0) stays: hiding it would look like it was lost.
    songs = _hideShort
        ? _all.where((song) => song.durationMs <= 0 || song.durationMs >= shortSongMs).toList()
        : _all;
  }

  static String _albumArtist(List<Song> songs) {
    for (final song in songs) {
      if (song.albumArtist.isNotEmpty) return song.albumArtist;
    }
    return songs.first.artist;
  }

  static List<Song> _albumOrder(List<Song> songs) => [...songs]
    ..sort((a, b) {
      final order = a.track.compareTo(b.track);
      return order != 0 ? order : a.title.compareTo(b.title);
    });

  static List<T> _sortedByName<T>(List<T> items, String Function(T) name) {
    final keyed = [for (final item in items) (foldText(name(item)), item)]
      ..sort((a, b) => a.$1.compareTo(b.$1));
    return [for (final (_, item) in keyed) item];
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _settings.removeListener(_settingsChanged);
    _subscription?.cancel();
    source.dispose();
    super.dispose();
  }
}
