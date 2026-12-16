import 'dart:convert';
import 'dart:typed_data';

import 'audio_tags.dart';
import 'bytes.dart';
import 'id3.dart';

/// One box of an MP4 file: a type and either child boxes or plain data.
class _Box {
  _Box(this.type, this.data, [this.children]);

  final String type;

  /// The content; for a box with [children], only what comes before them.
  Uint8List data;
  List<_Box>? children;

  static const _containers = {'moov', 'trak', 'mdia', 'minf', 'stbl', 'udta', 'ilst'};

  static List<_Box> parseAll(Uint8List bytes, {String parent = ''}) {
    final boxes = <_Box>[];
    var at = 0;
    while (at + 8 <= bytes.length) {
      final size = bytes.u32(at);
      // A few zero bytes may end a "udta" box.
      if (size == 0 && parent == 'udta') break;
      if (size < 8 || at + size > bytes.length) throw const TagException('Damaged MP4 file');
      boxes.add(_parse(bytes.latin(at + 4, at + 8), bytes.view(at + 8, at + size), parent));
      at += size;
    }
    return boxes;
  }

  static _Box _parse(String type, Uint8List data, String parent) {
    if (type == 'meta' && parent == 'udta') {
      // Four bytes of version and flags first, except in some QuickTime files.
      final skip = data.length >= 8 && data.startsWith('hdlr', 4) ? 0 : 4;
      return _Box(type, data.view(0, skip), parseAll(data.view(skip), parent: type));
    }
    // A track's own "udta" is not ours, and may hold anything.
    final ours = type != 'udta' || parent == 'moov';
    if ((_containers.contains(type) && ours) || parent == 'ilst') {
      return _Box(type, Uint8List(0), parseAll(data, parent: type));
    }
    return _Box(type, data);
  }

  _Box? child(String type) => children?.where((box) => box.type == type).firstOrNull;

  /// The child of that type, added when missing.
  _Box ensure(String type, _Box Function() create) {
    final found = child(type);
    if (found != null) return found;
    final box = create();
    children!.add(box);
    return box;
  }

  Uint8List build() {
    final body = joinBytes([data, for (final box in children ?? const <_Box>[]) box.build()]);
    return joinBytes([be32(body.length + 8), latin1.encode(type), body]);
  }

  Iterable<_Box> descendants() sync* {
    for (final box in children ?? const <_Box>[]) {
      yield box;
      yield* box.descendants();
    }
  }
}

/// The "moov" box of an MP4/M4A file, which holds the tags and the index of the audio.
class Mp4Movie {
  Mp4Movie.parse(Uint8List content)
    : _moov = _Box('moov', Uint8List(0), _Box.parseAll(content, parent: 'moov'));

  static const _items = {
    '©nam': 'TITLE',
    '©ART': 'ARTIST',
    '©alb': 'ALBUM',
    'aART': 'ALBUMARTIST',
    '©gen': 'GENRE',
    '©day': 'DATE',
    '©lyr': 'LYRICS',
  };

  final _Box _moov;

  _Box? get _list => _moov.child('udta')?.child('meta')?.child('ilst');

  AudioTags read() {
    final text = <String, String>{};
    TagPicture? picture;
    for (final item in _list?.children ?? const <_Box>[]) {
      final value = item.child('data')?.data;
      if (value == null || value.length < 8) continue;
      final content = value.view(8);
      String asText() => content.utf8Text(0, content.length);
      if (_items[item.type] case final key?) {
        final shown = key == 'LYRICS' ? asText() : asText().trim();
        if (shown.isNotEmpty) text.putIfAbsent(key, () => shown);
      } else if (item.type == 'gnre' && content.length >= 2) {
        final index = content.u16(0) - 1;
        if (index >= 0 && index < id3Genres.length) {
          text.putIfAbsent('GENRE', () => id3Genres[index]);
        }
      } else if ((item.type == 'trkn' || item.type == 'disk') && content.length >= 4) {
        final number = content.u16(2);
        final total = content.length >= 6 ? content.u16(4) : 0;
        if (number > 0) {
          text[item.type == 'trkn' ? 'TRACKNUMBER' : 'DISCNUMBER'] = total > 0
              ? '$number/$total'
              : '$number';
        }
      } else if (item.type == 'covr' && content.isNotEmpty) {
        final bytes = Uint8List.fromList(content);
        picture ??= TagPicture(bytes, TagPicture.mimeOf(bytes) ?? 'image/jpeg');
      } else if (item.type == '----') {
        // iTunes' own tags: "name" follows four bytes of version and flags.
        final name = item.child('name')?.data;
        if (name == null || name.length <= 4) continue;
        text.putIfAbsent(name.utf8Text(4, name.length).toUpperCase(), asText);
      }
    }
    return AudioTags(text: text, picture: picture);
  }

  void apply(TagEdit edit) {
    final meta = _moov
        .ensure('udta', () => _Box('udta', Uint8List(0), []))
        .ensure(
          'meta',
          () => _Box('meta', Uint8List(4), [
            _Box('hdlr', joinBytes([Uint8List(8), latin1.encode('mdirappl'), Uint8List(9)])),
          ]),
        );
    final items = meta.ensure('ilst', () => _Box('ilst', Uint8List(0), [])).children!;

    void replace(List<String> types, int kind, List<int>? content) {
      items.removeWhere((item) => types.contains(item.type));
      if (content == null) return;
      final data = joinBytes([be32(kind), be32(0), content]);
      items.add(_Box(types.first, Uint8List(0), [_Box('data', data)]));
    }

    for (final MapEntry(key: field, :value) in edit.text.entries) {
      if (field == TagField.track || field == TagField.disc) {
        final track = field == TagField.track;
        final numbers = value.split('/').map((part) => int.tryParse(part) ?? 0).toList();
        final total = numbers.length > 1 ? numbers[1] : 0;
        replace(
          [track ? 'trkn' : 'disk'],
          0,
          value.isEmpty
              ? null
              : [
                  0,
                  0,
                  numbers[0] >> 8,
                  numbers[0] & 255,
                  total >> 8,
                  total & 255,
                  if (track) ...[0, 0],
                ],
        );
        continue;
      }
      final type = _items.entries.firstWhere((entry) => entry.value == field.key).key;
      replace(
        [type, if (field == TagField.genre) 'gnre'],
        1, // UTF-8 text.
        value.isEmpty ? null : utf8.encode(value),
      );
    }
    if (edit.changePicture) {
      final picture = edit.picture;
      replace(['covr'], picture?.mimeType == 'image/png' ? 14 : 13, picture?.bytes);
    }
  }

  /// Moves the index when the audio moves by [offset] bytes. Audio before [from] stays put.
  void shiftAudio(int offset, {required int from}) {
    for (final box in _moov.descendants()) {
      if (box.type != 'stco' && box.type != 'co64') continue;
      final wide = box.type == 'co64';
      final step = wide ? 8 : 4;
      final data = Uint8List.fromList(box.data);
      for (var i = 0, at = 8; i < data.u32(4); i++, at += step) {
        final old = wide ? data.u64(at) : data.u32(at);
        if (old < from) continue;
        if (!wide && old + offset > 0xFFFFFFFF) throw const TagException('The file is too large');
        data.setAll(at, wide ? be64(old + offset) : be32(old + offset));
      }
      box.data = data;
    }
  }

  Uint8List build() => _moov.build();
}
