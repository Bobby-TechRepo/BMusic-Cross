import '../user_data.dart';
import 'song.dart';

/// Rules behind the "Rediscover" and "Never played" built-in playlists.
abstract final class SmartPlaylists {
  static const minPlays = 3;
  static const idleDays = 30;
  static const maxSongs = 100;

  /// Songs played often but not lately: most played first, then the longest forgotten.
  static List<int> rediscover(Iterable<PlayCount> counts, int nowMs) {
    final cutoff = nowMs - const Duration(days: idleDays).inMilliseconds;
    final found =
        counts
            .where((c) => c.played >= minPlays && c.lastPlayed > 0 && c.lastPlayed <= cutoff)
            .toList()
          ..sort((a, b) {
            final order = b.played.compareTo(a.played);
            return order != 0 ? order : a.lastPlayed.compareTo(b.lastPlayed);
          });
    return found.take(maxSongs).map((c) => c.song).toList();
  }

  /// Library songs that were never counted as played, newest first.
  static List<Song> neverPlayed(Iterable<Song> library, Iterable<PlayCount> counts) {
    final played = {
      for (final count in counts)
        if (count.played > 0) count.song,
    };
    final found = library.where((song) => !played.contains(song.id)).toList()
      ..sort((a, b) => b.dateAdded.compareTo(a.dateAdded));
    return found.take(maxSongs).toList();
  }
}
