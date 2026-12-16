import '../../utils/text.dart';
import '../models/song.dart';

/// One song listed in an M3U file.
class M3uEntry {
  const M3uEntry(this.location, {this.title, this.artist, this.durationMs});

  final String location;
  final String? title;
  final String? artist;
  final int? durationMs;
}

abstract final class M3u {
  static const _streams = ['http://', 'https://', 'rtsp://', 'rtmp://', 'mms://'];

  static List<M3uEntry> parse(String text) {
    final entries = <M3uEntry>[];
    (int?, String?, String?)? info;
    for (final raw in text.replaceFirst('\uFEFF', '').split(RegExp(r'\r\n|\r|\n'))) {
      final line = raw.trim();
      final lower = line.toLowerCase();
      if (line.isEmpty) continue;
      if (lower.startsWith('#extinf:')) {
        info = _parseExtInf(line.substring(8));
      } else if (line.startsWith('#')) {
        continue; // #EXTM3U, #PLAYLIST and other directives.
      } else if (_streams.any(lower.startsWith)) {
        info = null; // Internet radio.
      } else {
        entries.add(
          M3uEntry(_decode(line), durationMs: info?.$1, artist: info?.$2, title: info?.$3),
        );
        info = null;
      }
    }
    return entries;
  }

  static String format(Iterable<M3uEntry> entries) {
    final out = StringBuffer('#EXTM3U\n');
    for (final entry in entries) {
      final ms = entry.durationMs ?? 0;
      final display = [
        entry.artist,
        entry.title,
      ].whereType<String>().where((part) => part.trim().isNotEmpty).join(' - ');
      out
        ..write('#EXTINF:${ms > 0 ? (ms + 500) ~/ 1000 : -1},${display.replaceAll('\n', ' ')}\n')
        ..write('${entry.location}\n');
    }
    return out.toString();
  }

  static (int?, String?, String?) _parseExtInf(String value) {
    final comma = value.indexOf(',');
    final length = (comma >= 0 ? value.substring(0, comma) : value).trim().split(' ').first;
    final seconds = double.tryParse(length);
    final ms = seconds != null && seconds > 0 ? (seconds * 1000).toInt() : null;
    final display = comma >= 0 ? value.substring(comma + 1).trim() : '';
    String? orNull(String text) => text.isEmpty ? null : text;
    final dash = display.indexOf(' - ');
    if (dash <= 0) return (ms, null, orNull(display));
    return (ms, display.substring(0, dash).trim(), orNull(display.substring(dash + 3).trim()));
  }

  static String _decode(String line) {
    if (!line.toLowerCase().startsWith('file:')) return line;
    var path = line.substring(5);
    if (path.startsWith('//')) path = path.substring(2);
    // file:///C:/Music -> C:/Music
    if (RegExp(r'^/[A-Za-z]:').hasMatch(path)) path = path.substring(1);
    try {
      return Uri.decodeComponent(path);
    } on ArgumentError {
      return path;
    }
  }
}

/// Finds library songs for M3U entries: by path, then file name, then title and artist.
class M3uMatcher {
  M3uMatcher(Iterable<Song> library) {
    for (final song in library) {
      if (song.path.isNotEmpty) _byPath[_pathKey(song.path)] = song;
      final name = fileNameOf(song.path.isEmpty ? song.displayName : song.path).toLowerCase();
      (_byName[name] ??= []).add(song);
      (_byTags[_tagKey(song.title, song.artist)] ??= []).add(song);
    }
  }

  static const _toleranceMs = 3000;

  final _byPath = <String, Song>{};
  final _byName = <String, List<Song>>{};
  final _byTags = <String, List<Song>>{};

  Song? match(M3uEntry entry) {
    final exact = _byPath[_pathKey(entry.location)];
    if (exact != null) return exact;
    final sameName = _byName[fileNameOf(entry.location).toLowerCase()] ?? const [];
    if (sameName.isNotEmpty) {
      return sameName.reduce(
        (a, b) => _sharedSegments(b.path, entry.location) > _sharedSegments(a.path, entry.location)
            ? b
            : a,
      );
    }
    final title = entry.title;
    if (title == null) return null;
    final candidates = _byTags[_tagKey(title, entry.artist ?? '')] ?? const [];
    final ms = entry.durationMs;
    return candidates
            .where((song) => ms != null && (song.durationMs - ms).abs() <= _toleranceMs)
            .firstOrNull ??
        candidates.firstOrNull;
  }

  static String _pathKey(String path) => path.replaceAll('\\', '/').toLowerCase();

  static String _tagKey(String title, String artist) =>
      '${foldText(title).trim()}\u0000${foldText(artist).trim()}';

  static int _sharedSegments(String a, String b) {
    List<String> segments(String path) =>
        _pathKey(path)
            .split('/')
            .where((s) => s.isNotEmpty && s != '.' && s != '..')
            .toList()
            .reversed
            .toList();
    final left = segments(a), right = segments(b);
    var count = 0;
    while (count < left.length && count < right.length && left[count] == right[count]) {
      count++;
    }
    return count;
  }
}

/// [base], or "[base] (2)", "[base] (3)"... when a playlist already has that name.
String uniquePlaylistName(String base, Iterable<String> existing) {
  final taken = existing.map((name) => name.toLowerCase()).toSet();
  if (!taken.contains(base.toLowerCase())) return base;
  var n = 2;
  while (taken.contains('$base ($n)'.toLowerCase())) {
    n++;
  }
  return '$base ($n)';
}
