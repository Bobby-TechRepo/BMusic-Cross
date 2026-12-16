/// The value MediaStore uses for a missing artist; kept on every platform so saved data
/// means the same thing everywhere. Show it through `displayArtist`.
const unknownArtist = '<unknown>';

/// A song in the library.
class Song {
  const Song({
    required this.id,
    required this.displayName,
    required this.title,
    required this.artist,
    required this.album,
    required this.durationMs,
    this.albumId = -1,
    this.artistId = -1,
    this.albumArtist = '',
    this.track = 0,
    this.dateAdded = 0,
    this.path = '',
    this.uri,
  });

  /// MediaStore ID on Android, a hash of the file path on desktop.
  final int id;

  /// The file name.
  final String displayName;
  final String title;
  final String artist;
  final String album;

  /// Length in milliseconds; 0 when unknown.
  final int durationMs;
  final int albumId;
  final int artistId;

  /// The album's artist tag; empty when missing.
  final String albumArtist;

  /// Disc number * 1000 + track number; 0 when unknown.
  final int track;

  /// When the file was added, in seconds since the epoch; 0 when unknown.
  final int dateAdded;

  /// Absolute file path; empty when unknown.
  final String path;

  /// Set on a file opened from another Android app, which the library does not know.
  final String? uri;

  bool get isExternal => uri != null;

  factory Song.fromMap(Map<dynamic, dynamic> map) => Song(
    id: map['id'] as int,
    displayName: map['displayName'] as String,
    title: map['title'] as String,
    artist: map['artist'] as String,
    album: map['album'] as String,
    durationMs: map['duration'] as int,
    albumId: map['albumId'] as int? ?? -1,
    artistId: map['artistId'] as int? ?? -1,
    albumArtist: map['albumArtist'] as String? ?? '',
    track: map['track'] as int? ?? 0,
    dateAdded: map['dateAdded'] as int? ?? 0,
    path: map['path'] as String? ?? '',
    uri: map['uri'] as String?,
  );

  @override
  bool operator ==(Object other) =>
      other is Song &&
      other.id == id &&
      other.title == title &&
      other.artist == artist &&
      other.album == album &&
      other.durationMs == durationMs &&
      other.path == path;

  @override
  int get hashCode => id.hashCode;
}

class Album {
  const Album({required this.id, required this.name, required this.artist, required this.songs});

  final int id;
  final String name;
  final String artist;

  /// The album's songs in disc and track order.
  final List<Song> songs;

  int get songCount => songs.length;
}

class Artist {
  const Artist({required this.id, required this.name, required this.songs, required this.albums});

  final int id;
  final String name;
  final List<Song> songs;
  final List<Album> albums;

  int get songCount => songs.length;
  int get albumCount => albums.length;
}
