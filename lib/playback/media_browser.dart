import 'package:audio_service/audio_service.dart';

import '../data/library/music_library.dart';
import '../data/models/library_search.dart';
import '../data/models/media_source.dart';
import '../data/models/song.dart';
import '../data/source_songs.dart';
import '../data/user_data.dart';
import '../l10n/l10n.dart';
import 'player_controller.dart';

/// The library as Android Auto, Bluetooth screens and voice assistants browse it.
class MediaBrowser {
  MediaBrowser(this._library, this._userData, this._player);

  static const _songs = 'browse_songs';
  static const _albums = 'browse_albums';
  static const _artists = 'browse_artists';
  static const _playlists = 'browse_playlists';

  final MusicLibrary _library;
  final UserData _userData;
  final PlayerController _player;

  /// Play was pressed before anything was loaded: bring back the last queue.
  Future<void> resume() => _loaded();

  /// These callers can be first to start the app, before any screen loaded the library.
  Future<void> _loaded() async {
    await _library.start();
    await _player.ready;
  }

  Future<List<MediaItem>> children(String parent, L10n l10n) async {
    await _loaded();
    MediaItem list(String source, String name, {String? subtitle, Song? cover}) => MediaItem(
      id: source,
      title: name,
      artist: subtitle,
      playable: false,
      artUri: _cover(cover),
    );
    switch (parent) {
      case AudioService.browsableRootId:
        return [
          list(_songs, l10n.songsBrowsable),
          list(_albums, l10n.albumsBrowsable),
          list(_artists, l10n.artistsBrowsable),
          list(_playlists, l10n.playlistsBrowsable),
        ];
      case AudioService.recentRootId:
        final current = _player.current;
        return [if (current != null) _item(MediaSource.songs, 0, current, l10n)];
      case _songs:
        return _entries(MediaSource.songs, l10n);
      case _albums:
        return [
          for (final album in _library.albums)
            list(
              MediaSource.album(album.id),
              album.name,
              subtitle: _artist(album.artist, l10n),
              cover: album.songs.first,
            ),
        ];
      case _artists:
        return [
          for (final artist in _library.artists)
            list(MediaSource.artist(artist.id), _artist(artist.name, l10n)),
        ];
      case _playlists:
        return [
          list(MediaSource.favourites, l10n.playlistFavourites),
          list(MediaSource.recentlyAdded, l10n.playlistRecentlyAdded),
          list(MediaSource.mostPlayed, l10n.playlistMostPlayed),
          list(MediaSource.recentlyPlayed, l10n.playlistRecentlyPlayed),
          list(MediaSource.rediscover, l10n.playlistRediscover),
          list(MediaSource.neverPlayed, l10n.playlistNeverPlayed),
          for (final playlist in _userData.playlists)
            list(MediaSource.playlist(playlist.id), playlist.name),
        ];
      default:
        return _entries(parent, l10n);
    }
  }

  Future<List<MediaItem>> _entries(String source, L10n l10n) async => [
    for (final (i, song) in (await songsOfSource(source, _library, _userData)).indexed)
      _item(source, i, song, l10n),
  ];

  /// The ID says where the song was chosen, so picking it plays the rest of that list too.
  static MediaItem _item(String source, int index, Song song, L10n l10n) => MediaItem(
    id: MediaId.entry(source, index, song.id),
    title: song.title,
    artist: _artist(song.artist, l10n),
    album: song.album,
    duration: Duration(milliseconds: song.durationMs),
    artUri: _cover(song),
  );

  static String _artist(String name, L10n l10n) =>
      name == unknownArtist ? l10n.unknownArtist : name;

  static Uri? _cover(Song? song) => song == null || song.albumId <= 0
      ? null
      : Uri.parse('content://media/external/audio/albumart/${song.albumId}');

  Future<void> play(String mediaId) async {
    await _loaded();
    final songId = MediaId.songId(mediaId);
    final hash = mediaId.indexOf('#');
    final source = hash < 0 ? mediaId : mediaId.substring(0, hash);
    final songs = await songsOfSource(source, _library, _userData);
    final start = songs.indexWhere((song) => song.id == songId);
    if (songs.isEmpty) return;
    _player.playSongs(songs, start: start < 0 ? 0 : start, source: source);
  }

  Future<List<MediaItem>> search(String query, L10n l10n) async {
    await _loaded();
    return [
      for (final (i, song) in _find(query).songs.indexed) _item(MediaSource.songs, i, song, l10n),
    ];
  }

  SearchResults _find(String query) => LibrarySearch.search(
    query,
    songs: _library.songs,
    albums: _library.albums,
    artists: _library.artists,
    playlists: _userData.playlists,
  );

  /// "Play … on BMusic". Without a name, anything will do.
  Future<void> playFromSearch(String query) async {
    await _loaded();
    if (query.trim().isEmpty) {
      if (_player.current != null) return _player.play();
      return _player.shuffleSongs(_library.songs, source: MediaSource.songs);
    }
    final found = _find(query);
    if (found.artists.firstOrNull case final artist?) {
      return _player.shuffleSongs(artist.songs, source: MediaSource.artist(artist.id));
    }
    if (found.albums.firstOrNull case final album?) {
      return _player.playSongs(album.songs, shuffle: false, source: MediaSource.album(album.id));
    }
    if (found.playlists.firstOrNull case final playlist?) {
      return play(MediaSource.playlist(playlist.id));
    }
    _player.playSongs(found.songs);
  }
}
