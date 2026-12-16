import 'dart:convert';
import 'dart:typed_data';

import 'audio_tags.dart';
import 'bytes.dart';

/// The comments of FLAC, Ogg Vorbis and Opus files: "NAME=value" entries.
class VorbisComments {
  VorbisComments(this.vendor, this.entries);

  factory VorbisComments.parse(Uint8List data, [int start = 0]) {
    var at = start;
    String next() {
      final length = data.u32le(at);
      if (length < 0 || at + 4 + length > data.length) throw const TagException('Bad comments');
      final text = data.utf8Text(at + 4, at + 4 + length);
      at += 4 + length;
      return text;
    }

    final vendor = next();
    final count = data.u32le(at);
    at += 4;
    final entries = <(String, String)>[];
    for (var i = 0; i < count; i++) {
      final entry = next();
      final equals = entry.indexOf('=');
      if (equals > 0) entries.add((entry.substring(0, equals), entry.substring(equals + 1)));
    }
    return VorbisComments(vendor, entries);
  }

  static const pictureKey = 'METADATA_BLOCK_PICTURE';

  final String vendor;
  final List<(String, String)> entries;

  AudioTags read({TagPicture? picture}) {
    final text = <String, String>{};
    for (final (name, value) in entries) {
      final key = switch (name.toUpperCase()) {
        'ALBUM ARTIST' => 'ALBUMARTIST',
        'YEAR' => 'DATE',
        'TRACK' => 'TRACKNUMBER',
        'DISC' => 'DISCNUMBER',
        final other => other,
      };
      if (key == pictureKey) {
        try {
          picture ??= FlacPicture.parse(base64.decode(value.trim())).picture;
        } on FormatException {
          // Not base64 after all.
        } on RangeError {
          // Cut short.
        }
      } else if (value.trim().isNotEmpty) {
        text.putIfAbsent(key, () => key == 'LYRICS' ? value : value.trim());
      }
    }
    return AudioTags(text: text, picture: picture);
  }

  /// [inlinePicture]: Ogg keeps the cover among the comments, FLAC in a block of its own.
  void apply(TagEdit edit, {required bool inlinePicture}) {
    for (final MapEntry(key: field, :value) in edit.text.entries) {
      final names = switch (field) {
        TagField.albumArtist => const ['ALBUMARTIST', 'ALBUM ARTIST'],
        TagField.year => const ['DATE', 'YEAR'],
        TagField.track => const ['TRACKNUMBER', 'TRACK'],
        TagField.disc => const ['DISCNUMBER', 'DISC'],
        TagField.lyrics => const ['LYRICS', 'UNSYNCEDLYRICS', 'SYNCEDLYRICS'],
        _ => [field.key],
      };
      _remove(names);
      if (value.isNotEmpty) entries.add((field.key, value));
    }
    if (inlinePicture && edit.changePicture) {
      _remove(const [pictureKey, 'COVERART', 'COVERARTMIME']);
      if (edit.picture case final picture?) {
        entries.add((pictureKey, base64.encode(FlacPicture(3, picture).build())));
      }
    }
  }

  void _remove(List<String> names) =>
      entries.removeWhere((entry) => names.contains(entry.$1.toUpperCase()));

  Uint8List build() {
    List<int> sized(String text) {
      final bytes = utf8.encode(text);
      return [...le32(bytes.length), ...bytes];
    }

    return joinBytes([
      sized(vendor),
      le32(entries.length),
      for (final (name, value) in entries) sized('$name=$value'),
    ]);
  }
}

/// A cover in FLAC's layout, which Ogg files use as well.
class FlacPicture {
  const FlacPicture(this.type, this.picture);

  factory FlacPicture.parse(Uint8List data) {
    final mimeEnd = 8 + data.u32(4);
    final mime = data.latin(8, mimeEnd);
    final sizes = mimeEnd + 4 + data.u32(mimeEnd);
    final length = data.u32(sizes + 16);
    final bytes = Uint8List.fromList(data.view(sizes + 20, sizes + 20 + length));
    return FlacPicture(data.u32(0), TagPicture(bytes, TagPicture.mimeOf(bytes) ?? mime));
  }

  /// 3 is the front cover.
  final int type;
  final TagPicture picture;

  Uint8List build() => joinBytes([
    be32(type),
    be32(picture.mimeType.length),
    latin1.encode(picture.mimeType),
    be32(0), // No description.
    Uint8List(16), // Width, height and colours: "unknown".
    be32(picture.bytes.length),
    picture.bytes,
  ]);
}
