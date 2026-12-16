/// Lyrics for a song: timed lines or plain text.
sealed class Lyrics {
  const Lyrics();
}

class LyricLine {
  const LyricLine(this.timeMs, this.text);

  final int timeMs;

  /// Empty for an instrumental gap.
  final String text;
}

class SyncedLyrics extends Lyrics {
  const SyncedLyrics(this.lines);

  final List<LyricLine> lines;

  /// The line being sung: the last one that has started, or -1 before the first.
  int indexAt(int positionMs) {
    var low = 0;
    var high = lines.length;
    while (low < high) {
      final middle = (low + high) ~/ 2;
      lines[middle].timeMs <= positionMs ? low = middle + 1 : high = middle;
    }
    return low - 1;
  }
}

class PlainLyrics extends Lyrics {
  const PlainLyrics(this.text);

  final String text;
}

final _timeTag = RegExp(r'^\[(\d{1,3}):(\d{1,2})(?:[.:](\d{1,3}))?\]');
final _wordTag = RegExp(r'<\d{1,3}:\d{1,2}(?:[.:]\d{1,3})?>');
final _offsetTag = RegExp(r'^\[offset:\s*([+-]?\d+)\s*\]$', caseSensitive: false);
final _metaTag = RegExp(r'^\[[a-zA-Z#]+:.*\]$');

/// Reads LRC text: `[mm:ss.xx]` lines, several times per line, `[offset:±ms]`, and word timings
/// (removed). Text without any times becomes plain lyrics; null means there are none.
Lyrics? parseLyrics(String raw) {
  var offset = 0;
  final timed = <LyricLine>[];
  final plain = <String>[];
  for (final rawLine in raw.replaceFirst('﻿', '').split(RegExp(r'\r\n|\r|\n'))) {
    final line = rawLine.trim();
    if (_offsetTag.firstMatch(line) case final match?) {
      offset = int.tryParse(match[1]!) ?? 0;
      continue;
    }
    var rest = line;
    final times = <int>[];
    for (;;) {
      final match = _timeTag.firstMatch(rest);
      if (match == null) break;
      final fraction = match[3] ?? '';
      times.add(
        (int.parse(match[1]!) * 60 + int.parse(match[2]!)) * 1000 +
            int.parse(fraction.padRight(3, '0')),
      );
      rest = rest.substring(match.end).trimLeft();
    }
    if (times.isNotEmpty) {
      final text = rest.replaceAll(_wordTag, '').trim();
      timed.addAll([for (final time in times) LyricLine(time, text)]);
    } else if (!_metaTag.hasMatch(line)) {
      plain.add(rawLine.trimRight());
    }
  }
  if (timed.isNotEmpty) {
    // A positive offset shows the lyrics earlier.
    final lines = [
      for (final line in timed)
        LyricLine(line.timeMs > offset ? line.timeMs - offset : 0, line.text),
    ]..sort((a, b) => a.timeMs.compareTo(b.timeMs));
    return lines.any((line) => line.text.isNotEmpty) ? SyncedLyrics(lines) : null;
  }
  final text = plain.join('\n').trim();
  return text.isEmpty ? null : PlainLyrics(text);
}
