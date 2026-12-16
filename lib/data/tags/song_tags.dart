import '../models/song.dart';
import 'audio_tags.dart';
import 'replay_gain.dart';
import 'tag_file.dart';

/// Tags of recently played songs, so the lyrics and the volume do not read the file twice.
class SongTagCache {
  SongTagCache({Future<AudioTags> Function(String path)? read}) : _read = read ?? readTags;

  static const _limit = 64;

  final Future<AudioTags> Function(String path) _read;
  final _tags = <int, AudioTags>{}; // In order of use, oldest first.
  final _loading = <int, Future<AudioTags>>{};

  AudioTags? cached(Song song) => _tags[song.id];

  /// The song's tags; empty ones when the file cannot be read.
  Future<AudioTags> load(Song song) async {
    final known = _tags.remove(song.id);
    if (known != null) return _tags[song.id] = known; // Now the most recently used.
    return _loading[song.id] ??= _open(song);
  }

  Future<AudioTags> _open(Song song) async {
    AudioTags tags;
    try {
      tags = song.path.isEmpty ? AudioTags.empty : await _read(song.path);
    } catch (_) {
      tags = AudioTags.empty;
    }
    // ignore: unawaited_futures
    _loading.remove(song.id);
    // Covers can be large and have a cache of their own.
    _tags[song.id] = tags = tags.withoutPicture();
    if (_tags.length > _limit) _tags.remove(_tags.keys.first);
    return tags;
  }

  Future<ReplayGain> replayGain(Song song) async => (await load(song)).replayGain;

  /// Call after the file's tags were changed.
  void forget(Song song) => _tags.remove(song.id);
}
