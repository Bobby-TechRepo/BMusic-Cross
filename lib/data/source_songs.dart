import 'library/music_library.dart';
import 'models/folders.dart';
import 'models/media_source.dart';
import 'models/smart_playlists.dart';
import 'models/song.dart';
import 'user_data.dart';

/// The songs of any [MediaSource], in the order the app shows them.
Future<List<Song>> songsOfSource(String source, MusicLibrary library, UserData userData) async {
  List<Song> byCount(List<PlayCount> counts) => library.songsById(counts.map((c) => c.song));
  switch (source) {
    case MediaSource.songs:
      return library.songs;
    case MediaSource.recentlyAdded:
      return library.recentlyAdded;
    case MediaSource.recentlyPlayed:
      return byCount(userData.lastPlayed);
    case MediaSource.mostPlayed:
      return byCount(userData.mostPlayed);
    case MediaSource.favourites:
      return library.songsById(userData.favourites);
    case MediaSource.rediscover:
      final now = DateTime.now().millisecondsSinceEpoch;
      return library.songsById(SmartPlaylists.rediscover(userData.playCounts, now));
    case MediaSource.neverPlayed:
      return SmartPlaylists.neverPlayed(library.songs, userData.playCounts);
  }
  final separator = source.indexOf('_');
  if (separator < 0) return const [];
  final key = source.substring(separator + 1);
  final id = int.tryParse(key) ?? 0;
  switch (source.substring(0, separator)) {
    case 'album':
      return library.albumById(id)?.songs ?? const [];
    case 'artist':
      return library.artistById(id)?.songs ?? const [];
    case 'playlist':
      // Only songs that still exist: the saved copies cannot be played.
      return library.songsById([for (final song in await userData.playlistSongs(id)) song.id]);
    case 'folder':
      return _findFolder(FolderTree.build(library.songs), key)?.allSongs() ?? const [];
  }
  return const [];
}

MusicFolder? _findFolder(MusicFolder folder, String key) {
  if (folder.key == key) return folder;
  for (final child in folder.folders) {
    final found = _findFolder(child, key);
    if (found != null) return found;
  }
  return null;
}
