import '../../utils/text.dart';
import '../user_data.dart';
import 'song.dart';

/// What a library search found, best matches first in each group.
class SearchResults {
  const SearchResults({
    this.songs = const [],
    this.albums = const [],
    this.artists = const [],
    this.playlists = const [],
  });

  final List<Song> songs;
  final List<Album> albums;
  final List<Artist> artists;
  final List<Playlist> playlists;

  bool get isEmpty => songs.isEmpty && albums.isEmpty && artists.isEmpty && playlists.isEmpty;
}

/// Search over the loaded library. Ignores case and accents; every word must match some
/// field. Names starting with the query rank first, then names with a word starting with it.
abstract final class LibrarySearch {
  static final _spaces = RegExp(r'\s+');

  static SearchResults search(
    String query, {
    required List<Song> songs,
    required List<Album> albums,
    required List<Artist> artists,
    required List<Playlist> playlists,
    int limit = 50,
  }) {
    final needle = foldText(query).trim();
    final terms = needle.split(_spaces).where((term) => term.isNotEmpty).toList();
    if (terms.isEmpty) return const SearchResults();

    bool matches(List<String> fields) {
      final folded = fields.map(foldText).toList();
      return terms.every((term) => folded.any((field) => field.contains(term)));
    }

    int rank(String name) {
      final folded = foldText(name);
      if (folded.startsWith(needle)) return 0;
      return folded.split(_spaces).any((word) => word.startsWith(terms.first)) ? 1 : 2;
    }

    List<T> find<T>(List<T> items, List<String> Function(T) fields, String Function(T) name) {
      final groups = <List<T>>[[], [], []];
      for (final item in items) {
        if (matches(fields(item))) groups[rank(name(item))].add(item);
      }
      return groups.expand((group) => group).take(limit).toList();
    }

    return SearchResults(
      songs: find(songs, (s) => [s.title, s.artist, s.album], (s) => s.title),
      albums: find(albums, (a) => [a.name, a.artist], (a) => a.name),
      artists: find(artists, (a) => [a.name], (a) => a.name),
      playlists: find(playlists, (p) => [p.name], (p) => p.name),
    );
  }
}
