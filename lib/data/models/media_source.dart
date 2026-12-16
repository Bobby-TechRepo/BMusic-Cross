/// Where a queue came from, as the stable text written into saved queues. These values match
/// the Android app's and must never change.
abstract final class MediaSource {
  static const songs = 'songs';
  static const recentlyPlayed = 'recently_played';
  static const recentlyAdded = 'recently_added';
  static const mostPlayed = 'most_played';
  static const favourites = 'favourites';
  static const rediscover = 'rediscover';
  static const neverPlayed = 'never_played';

  /// A list the UI supplied directly (search results, a selection).
  static const custom = 'custom';

  static String album(int id) => 'album_$id';
  static String artist(int id) => 'artist_$id';
  static String playlist(int id) => 'playlist_$id';
  static String folder(String key) => 'folder_$key';
}

/// IDs of queue entries: `<source>#<index>|<songId>`, or `queued_<token>|<songId>` for songs
/// added with "Play next" and "Add to queue".
abstract final class MediaId {
  static String entry(String source, int index, int songId) => '$source#$index|$songId';
  static String queued(int token, int songId) => 'queued_$token|$songId';

  /// The song an entry points at, or null when the ID is not a queue entry.
  static int? songId(String mediaId) {
    final bar = mediaId.lastIndexOf('|');
    final id = int.tryParse(bar < 0 ? mediaId : mediaId.substring(bar + 1));
    return id != null && id > 0 ? id : null;
  }

  /// The entry's position in [source], or null when it came from somewhere else.
  static int? indexIn(String source, String? mediaId) {
    if (mediaId == null || !mediaId.startsWith('$source#')) return null;
    return int.tryParse(mediaId.substring(source.length + 1).split('|').first);
  }
}
