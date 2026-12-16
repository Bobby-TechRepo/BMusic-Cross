import '../../utils/text.dart';
import 'song.dart';

/// Ways the Songs tab can be ordered. Names are saved in settings; do not rename.
enum SongSort {
  title('TITLE'),
  artist('ARTIST'),
  album('ALBUM'),
  dateAdded('DATE_ADDED'),
  duration('DURATION');

  const SongSort(this.storedName);

  final String storedName;

  /// True when an A-Z index makes sense for this order.
  bool get alphabetical => this == title || this == artist || this == album;

  /// The text whose first letter heads each A-Z section.
  String indexText(Song song) => switch (this) {
    SongSort.artist => song.artist,
    SongSort.album => song.album,
    _ => song.title,
  };

  static SongSort fromName(String? name) =>
      values.firstWhere((sort) => sort.storedName == name, orElse: () => title);
}

/// Sorts songs ignoring case and accents, with ties broken by title. Newest first for
/// [SongSort.dateAdded], longest first for [SongSort.duration].
List<Song> sortedForDisplay(Iterable<Song> songs, SongSort sort) {
  // Folding is the expensive part, so do it once per song rather than once per comparison.
  final keyed = [
    for (final song in songs)
      (
        song: song,
        title: foldText(song.title),
        key: switch (sort) {
          SongSort.artist => foldText(song.artist),
          SongSort.album => foldText(song.album),
          _ => '',
        },
      ),
  ];
  keyed.sort((a, b) {
    var order = switch (sort) {
      SongSort.title => 0,
      SongSort.artist => a.key.compareTo(b.key),
      SongSort.album => a.key.compareTo(b.key),
      SongSort.dateAdded => b.song.dateAdded.compareTo(a.song.dateAdded),
      SongSort.duration => b.song.durationMs.compareTo(a.song.durationMs),
    };
    if (order == 0 && sort == SongSort.album) order = a.song.track.compareTo(b.song.track);
    if (order == 0) order = a.title.compareTo(b.title);
    return order;
  });
  return [for (final entry in keyed) entry.song];
}
