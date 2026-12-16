import 'dart:convert';
import 'dart:typed_data';

import '../lyrics/lyrics.dart';
import 'audio_tags.dart';
import 'bytes.dart';

class _Frame {
  _Frame(this.id, this.data, {Uint8List? stored, this.flags = 0}) : stored = stored ?? data;

  final String id;

  /// The frame's plain content; null when it is compressed or encrypted.
  final Uint8List? data;

  /// The content as it is in the file, written back untouched.
  final Uint8List? stored;
  final int flags;
}

/// An ID3v2 tag: at the start of MP3 files, and inside WAV files.
class Id3Tag {
  Id3Tag._(this._major, this._frames, this.length);

  /// For a file that has none yet.
  Id3Tag.create() : _major = 3, _frames = [], length = 0;

  static const _padding = 1024;

  /// Text frames by their name in [AudioTags.text]. The first is written; all are read.
  static const _textFrames = {
    'TIT2': 'TITLE',
    'TPE1': 'ARTIST',
    'TALB': 'ALBUM',
    'TPE2': 'ALBUMARTIST',
    'TCON': 'GENRE',
    'TDRC': 'DATE',
    'TYER': 'DATE',
    'TRCK': 'TRACKNUMBER',
    'TPOS': 'DISCNUMBER',
  };

  /// The three-letter names of ID3v2.2, which is rewritten as 2.3.
  static const _oldNames = {
    'TT2': 'TIT2', 'TP1': 'TPE1', 'TAL': 'TALB', 'TP2': 'TPE2', 'TCO': 'TCON', 'TYE': 'TYER', //
    'TRK': 'TRCK', 'TPA': 'TPOS', 'ULT': 'USLT', 'SLT': 'SYLT', 'TXX': 'TXXX', 'TCM': 'TCOM',
    'TT1': 'TIT1', 'TT3': 'TIT3', 'TP3': 'TPE3', 'TP4': 'TPE4', 'TBP': 'TBPM', 'TEN': 'TENC',
    'TCP': 'TCMP', 'TS2': 'TSO2', 'TSA': 'TSOA', 'TSP': 'TSOP', 'TST': 'TSOT', 'COM': 'COMM',
    'TCR': 'TCOP', 'TPB': 'TPUB', 'TRC': 'TSRC', 'TSS': 'TSSE', 'PIC': 'APIC',
  };

  final int _major;
  final List<_Frame> _frames;

  /// Bytes the tag takes up in the file it was read from.
  final int length;

  /// The whole size of the tag starting with these ten bytes, or null when it is not one.
  static int? lengthOf(Uint8List header) {
    if (header.length < 10 || !header.startsWith('ID3')) return null;
    if (header[3] < 2 || header[3] > 4) return null;
    final footer = header[3] == 4 && header[5] & 0x10 != 0 ? 10 : 0;
    return 10 + header.synchsafe(6) + footer;
  }

  static Id3Tag parse(Uint8List bytes) {
    final length = lengthOf(bytes);
    if (length == null) throw const TagException('Not an ID3 tag');
    final major = bytes[3];
    final flags = bytes[5];
    var tag = bytes.view(10, 10 + bytes.synchsafe(6));
    if (major < 4 && flags & 0x80 != 0) tag = _removeUnsync(tag);
    var at = 0;
    if (major >= 3 && flags & 0x40 != 0) at = major == 3 ? 4 + tag.u32(0) : tag.synchsafe(0);

    final frames = <_Frame>[];
    final nameLength = major == 2 ? 3 : 4;
    final headerLength = major == 2 ? 6 : 10;
    while (at + headerLength <= tag.length && tag[at] != 0) {
      var id = tag.latin(at, at + nameLength);
      var size = switch (major) {
        2 => tag.u24(at + 3),
        3 => tag.u32(at + 4),
        _ => tag.synchsafe(at + 4),
      };
      // Old iTunes versions wrote ordinary numbers into 2.4 tags.
      if (major == 4 && !_frameEndsWell(tag, at + 10 + size)) {
        final plain = tag.u32(at + 4);
        if (_frameEndsWell(tag, at + 10 + plain)) size = plain;
      }
      final start = at + headerLength;
      if (size <= 0 || start + size > tag.length) break;
      final frameFlags = major == 2 ? 0 : tag.u16(at + 8);
      final stored = tag.view(start, start + size);
      at = start + size;
      var data = _plain(stored, frameFlags, major);
      if (major == 2) {
        final name = _oldNames[id];
        if (name == null) continue;
        id = name;
        if (name == 'APIC') data = _newerPicture(data!);
        frames.add(_Frame(id, data));
      } else {
        frames.add(_Frame(id, data, stored: stored, flags: frameFlags));
      }
    }
    return Id3Tag._(major == 2 ? 3 : major, frames, length);
  }

  static bool _frameEndsWell(Uint8List tag, int end) {
    if (end >= tag.length - 10) return end <= tag.length;
    return tag[end] == 0 || _name.hasMatch(tag.latin(end, end + 4));
  }

  static final _name = RegExp(r'^[A-Z][A-Z0-9]{3}$');

  static Uint8List? _plain(Uint8List stored, int flags, int major) {
    var data = stored;
    if (major == 3) {
      if (flags & 0xC0 != 0) return null; // Compressed or encrypted.
      if (flags & 0x20 != 0) data = data.view(1); // Group ID.
    } else if (major == 4) {
      if (flags & 0x0C != 0) return null;
      if (flags & 0x40 != 0) data = data.view(1);
      if (flags & 0x01 != 0) data = data.view(4); // Data length.
      if (flags & 0x02 != 0) data = _removeUnsync(data);
    }
    return data;
  }

  /// Undoes "unsynchronisation": every FF 00 becomes FF.
  static Uint8List _removeUnsync(Uint8List data) {
    final out = BytesBuilder();
    for (var i = 0; i < data.length; i++) {
      out.addByte(data[i]);
      if (data[i] == 0xFF && i + 1 < data.length && data[i + 1] == 0) i++;
    }
    return out.takeBytes();
  }

  /// ID3v2.2 pictures name their format with three letters instead of a MIME type.
  static Uint8List _newerPicture(Uint8List data) {
    final format = data.latin(1, 4).toUpperCase();
    final mime = format == 'PNG' ? 'image/png' : 'image/jpeg';
    return joinBytes([
      [data[0]],
      latin1.encode(mime),
      const [0],
      data.view(4),
    ]);
  }

  // Reading

  AudioTags read() {
    final text = <String, String>{};
    SyncedLyrics? synced;
    final pictures = <(int, TagPicture)>[];
    for (final frame in _frames) {
      final data = frame.data;
      if (data == null || data.isEmpty) continue;
      try {
        final key = _textFrames[frame.id];
        if (key != null) {
          var value = _firstText(data, 1, data.length, data[0]);
          if (key == 'GENRE') value = _genre(value);
          if (value.isNotEmpty) text.putIfAbsent(key, () => value);
        } else if (frame.id == 'TXXX') {
          final end = _terminator(data, 1, data[0]);
          final name = _text(data, 1, end, data[0]).toUpperCase();
          final value = _firstText(data, end + _unit(data[0]), data.length, data[0]);
          text.putIfAbsent(name, () => value);
        } else if (frame.id == 'USLT') {
          final end = _terminator(data, 4, data[0]);
          final value = _text(data, end + _unit(data[0]), data.length, data[0]);
          if (value.trim().isNotEmpty) text.putIfAbsent('LYRICS', () => value);
        } else if (frame.id == 'SYLT') {
          synced ??= _synced(data);
        } else if (frame.id == 'APIC') {
          pictures.add(_picture(data));
        }
      } on RangeError {
        // A damaged frame; the others may be fine.
      }
    }
    // ID3v2.3 keeps the year and "DDMM" apart.
    final day = _frames.where((frame) => frame.id == 'TDAT').firstOrNull?.data;
    final year = text['DATE'] ?? '';
    if (day != null && day.isNotEmpty && year.length == 4) {
      final digits = _firstText(day, 1, day.length, day[0]);
      if (RegExp(r'^\d{4}$').hasMatch(digits)) {
        text['DATE'] = '$year-${digits.substring(2)}-${digits.substring(0, 2)}';
      }
    }
    final front = pictures.where((entry) => entry.$1 == 3).firstOrNull ?? pictures.firstOrNull;
    return AudioTags(text: text, syncedLyrics: synced, picture: front?.$2);
  }

  static SyncedLyrics? _synced(Uint8List data) {
    final encoding = data[0];
    // 2 = milliseconds. The other kind counts MPEG frames.
    if (data[4] != 2) return null;
    final unit = _unit(encoding);
    var at = _terminator(data, 6, encoding) + unit;
    final lines = <LyricLine>[];
    while (at < data.length) {
      final end = _terminator(data, at, encoding);
      if (end + unit + 4 > data.length) break;
      lines.add(LyricLine(data.u32(end + unit), _text(data, at, end, encoding).trim()));
      at = end + unit + 4;
    }
    if (!lines.any((line) => line.text.isNotEmpty)) return null;
    return SyncedLyrics(lines..sort((a, b) => a.timeMs.compareTo(b.timeMs)));
  }

  static (int, TagPicture) _picture(Uint8List data) {
    final mimeEnd = _terminator(data, 1, 0);
    final type = data[mimeEnd + 1];
    final start = _terminator(data, mimeEnd + 2, data[0]) + _unit(data[0]);
    final bytes = Uint8List.fromList(data.view(start));
    return (type, TagPicture(bytes, TagPicture.mimeOf(bytes) ?? data.latin(1, mimeEnd)));
  }

  static bool _wide(int encoding) => encoding == 1 || encoding == 2;
  static int _unit(int encoding) => _wide(encoding) ? 2 : 1;

  /// Where the text at [from] ends; the end of the data when it has no terminator.
  static int _terminator(Uint8List data, int from, int encoding) {
    final step = _unit(encoding);
    for (var i = from; i + step <= data.length; i += step) {
      if (data[i] == 0 && (step == 1 || data[i + 1] == 0)) return i;
    }
    return data.length;
  }

  static String _firstText(Uint8List data, int from, int to, int encoding) =>
      _text(data, from, _terminator(data, from, encoding), encoding).trim();

  static String _text(Uint8List data, int from, int to, int encoding) {
    if (from >= to) return '';
    if (!_wide(encoding)) {
      final text = encoding == 3 ? data.utf8Text(from, to) : data.latin(from, to);
      return text.replaceAll('\u0000', '');
    }
    var little = false;
    var start = from;
    if (encoding == 1 && to - from >= 2) {
      little = data[from] == 0xFF && data[from + 1] == 0xFE;
      if (little || (data[from] == 0xFE && data[from + 1] == 0xFF)) start += 2;
    }
    return String.fromCharCodes([
      for (var i = start; i + 1 < to; i += 2)
        little ? data[i] | data[i + 1] << 8 : data[i] << 8 | data[i + 1],
    ]).replaceAll('\u0000', '');
  }

  /// "(17)", "17" and "(17)Rock" are references to a fixed list.
  static String _genre(String value) {
    final match = RegExp(r'^\(?(\d{1,3})\)?(.*)$').firstMatch(value);
    if (match == null) return value;
    if (match[2]!.trim().isNotEmpty) return match[2]!.trim();
    final index = int.parse(match[1]!);
    return index < id3Genres.length ? id3Genres[index] : value;
  }

  // Writing

  void apply(TagEdit edit) {
    for (final MapEntry(key: field, :value) in edit.text.entries) {
      if (field == TagField.lyrics) {
        _remove(const ['USLT', 'SYLT']);
        if (value.isNotEmpty) {
          _add('USLT', [..._language, ..._encode('', end: true), ..._encode(value)], value);
        }
        continue;
      }
      _remove([
        for (final entry in _textFrames.entries)
          if (entry.value == field.key) entry.key,
      ]);
      if (field == TagField.year) _remove(const ['TDAT']);
      if (value.isEmpty) continue;
      if (field == TagField.year && _major == 3) {
        _addText('TYER', value.substring(0, 4));
        if (value.length == 10) {
          _addText('TDAT', value.substring(8) + value.substring(5, 7));
        }
      } else {
        final id = field == TagField.year
            ? 'TDRC'
            : _textFrames.entries.firstWhere((entry) => entry.value == field.key).key;
        _addText(id, value);
      }
    }
    if (edit.changePicture) {
      _remove(const ['APIC']);
      if (edit.picture case final picture?) {
        _frames.add(
          _Frame(
            'APIC',
            joinBytes([
              const [0],
              latin1.encode(picture.mimeType),
              const [0, 3, 0], // End of the type, "front cover", empty description.
              picture.bytes,
            ]),
          ),
        );
      }
    }
  }

  static final _language = latin1.encode('eng');

  void _remove(List<String> ids) => _frames.removeWhere((frame) => ids.contains(frame.id));

  void _addText(String id, String value) => _add(id, _encode(value), value);

  void _add(String id, List<int> content, String value) =>
      _frames.add(_Frame(id, Uint8List.fromList([_encoding, ...content])));

  /// UTF-8 in 2.4 tags; 2.3 only knows UTF-16 for all languages.
  int get _encoding => _major == 4 ? 3 : 1;

  List<int> _encode(String text, {bool end = false}) {
    if (_major == 4) return [...utf8.encode(text), if (end) 0];
    return [
      0xFF, 0xFE, //
      for (final unit in text.codeUnits) ...[unit & 255, unit >> 8],
      if (end) ...[0, 0],
    ];
  }

  Uint8List build() {
    final frames = [
      for (final frame in _frames) ...[
        latin1.encode(frame.id),
        _major == 4 ? synchsafe(frame.stored!.length) : be32(frame.stored!.length),
        [frame.flags >> 8, frame.flags & 255],
        frame.stored!,
      ],
    ];
    final size = frames.fold(0, (sum, part) => sum + part.length) + _padding;
    return joinBytes([
      latin1.encode('ID3'),
      [_major, 0, 0],
      synchsafe(size),
      ...frames,
      Uint8List(_padding),
    ]);
  }
}

/// The genre list shared by ID3 and MP4 (which counts from 1).
const id3Genres = [
  'Blues', 'Classic Rock', 'Country', 'Dance', 'Disco', 'Funk', 'Grunge', 'Hip-Hop', 'Jazz', //
  'Metal', 'New Age', 'Oldies', 'Other', 'Pop', 'R&B', 'Rap', 'Reggae', 'Rock', 'Techno',
  'Industrial', 'Alternative', 'Ska', 'Death Metal', 'Pranks', 'Soundtrack', 'Euro-Techno',
  'Ambient', 'Trip-Hop', 'Vocal', 'Jazz+Funk', 'Fusion', 'Trance', 'Classical', 'Instrumental',
  'Acid', 'House', 'Game', 'Sound Clip', 'Gospel', 'Noise', 'Alternative Rock', 'Bass', 'Soul',
  'Punk', 'Space', 'Meditative', 'Instrumental Pop', 'Instrumental Rock', 'Ethnic', 'Gothic',
  'Darkwave', 'Techno-Industrial', 'Electronic', 'Pop-Folk', 'Eurodance', 'Dream',
  'Southern Rock', 'Comedy', 'Cult', 'Gangsta', 'Top 40', 'Christian Rap', 'Pop/Funk', 'Jungle',
  'Native US', 'Cabaret', 'New Wave', 'Psychadelic', 'Rave', 'Showtunes', 'Trailer', 'Lo-Fi',
  'Tribal', 'Acid Punk', 'Acid Jazz', 'Polka', 'Retro', 'Musical', 'Rock & Roll', 'Hard Rock',
];
