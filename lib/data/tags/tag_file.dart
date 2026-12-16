import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'audio_length.dart';
import 'audio_tags.dart';
import 'bytes.dart';
import 'id3.dart';
import 'mp4.dart';
import 'ogg.dart';
import 'vorbis.dart';

/// Largest block of tags read into memory; covers live in the same block.
const _maxBlock = 64 * 1024 * 1024;

/// File types whose tags can be changed.
const editableExtensions = {'mp3', 'flac', 'ogg', 'oga', 'opus', 'm4a', 'm4b', 'mp4', 'wav'};

bool canEditTags(String path) => editableExtensions.contains(path.split('.').last.toLowerCase());

/// Reads the tags of an audio file, going by its content rather than its name. Returns
/// [AudioTags.empty] for a type it does not know; throws when the file cannot be read.
Future<AudioTags> readTags(String path) => Isolate.run(() => _withFile(path, _read));

/// Tags and length together, for the library scanner (which has an isolate of its own). Null
/// for a type this code does not know.
({AudioTags tags, int durationMs})? readSongSync(String path) => _withFile(path, (file) {
  final (kind, start) = _kindOf(file);
  if (kind == null) return null;
  AudioTags tags;
  try {
    tags = _read(file);
  } on TagException {
    tags = AudioTags.empty; // The audio may be fine all the same.
  } on RangeError {
    tags = AudioTags.empty;
  }
  int? length;
  try {
    length = _lengthOf(file, kind, start);
  } on TagException {
    // Unknown.
  } on RangeError {
    // Unknown.
  }
  return (tags: tags, durationMs: length ?? 0);
});

int? _lengthOf(RandomAccessFile file, _Kind kind, int start) {
  final size = file.lengthSync();
  switch (kind) {
    case _Kind.mp3:
      final audio = Id3Tag.lengthOf(file.takeAt(0, 10)) ?? 0;
      file.setPositionSync(audio);
      return mpegLength(file.readSync(128 * 1024), size - audio);
    case _Kind.flac:
      return flacLength(file.takeAt(start + 8, 34));
    case _Kind.ogg:
      final header = file.takeAt(0, 27);
      final pieces = file.take(header[26]);
      final packet = file.take(pieces.fold(0, (sum, piece) => sum + piece));
      // One page is at most 65 KB.
      final from = size > 1 << 17 ? size - (1 << 17) : 0;
      return oggLength(file.takeAt(from, size - from), packet, header.u32le(14));
    case _Kind.mp4:
      final moov = _topBoxes(file).where((box) => box.type == 'moov').firstOrNull;
      if (moov == null) return null;
      final content = file.takeAt(moov.content, moov.end - moov.content);
      return content.startsWith('mvhd', 4) ? mp4Length(content.view(8)) : null;
    case _Kind.wav:
      final chunks = _wavChunks(file);
      final format = chunks.where((chunk) => chunk.id == 'fmt ').firstOrNull;
      final data = chunks.where((chunk) => chunk.id == 'data').firstOrNull;
      if (format == null || data == null) return null;
      return samplesLength(data.size, file.takeAt(format.start + 8, 16).u32le(8));
  }
}

/// Writes a copy of [source] with [edit] applied to [target], and checks it by reading it back.
/// The audio is copied as it is.
Future<void> writeTags(String source, String target, TagEdit edit) => Isolate.run(() {
  _withFile(source, (file) {
    final out = File(target).openSync(mode: FileMode.write);
    try {
      _write(file, out, edit);
      out.flushSync();
    } finally {
      out.closeSync();
    }
  });
  final written = _withFile(target, _read);
  for (final MapEntry(key: field, :value) in edit.text.entries) {
    final found = written[field].replaceAll('\r\n', '\n').trim();
    final wanted = value.replaceAll('\r\n', '\n').trim();
    // Some formats cannot hold a year and month without a day.
    final yearOnly = field == TagField.year && found.length == 4 && wanted.startsWith(found);
    if (found != wanted && !yearOnly) {
      throw TagException('The ${field.name} was not saved correctly');
    }
  }
  if (edit.changePicture && written.picture?.bytes.length != edit.picture?.bytes.length) {
    throw const TagException('The picture was not saved correctly');
  }
});

T _withFile<T>(String path, T Function(RandomAccessFile file) action) {
  final file = File(path).openSync();
  try {
    return action(file);
  } on RangeError {
    throw const TagException('The file is damaged');
  } finally {
    file.closeSync();
  }
}

extension on RandomAccessFile {
  Uint8List take(int count) {
    if (count < 0 || count > _maxBlock) throw const TagException('The file is damaged');
    final bytes = readSync(count);
    if (bytes.length < count) throw const TagException('The file ends too early');
    return bytes;
  }

  Uint8List takeAt(int position, int count) {
    setPositionSync(position);
    return take(count);
  }

  /// Copies from [from] up to [to] into [out].
  void copyInto(RandomAccessFile out, int from, int to) {
    setPositionSync(from);
    for (var left = to - from; left > 0;) {
      final chunk = readSync(left < 1 << 20 ? left : 1 << 20);
      if (chunk.isEmpty) throw const TagException('The file ends too early');
      out.writeFromSync(chunk);
      left -= chunk.length;
    }
  }
}

enum _Kind { mp3, flac, ogg, mp4, wav }

/// The file's type and where it starts; FLAC files may have an ID3 tag in front.
(_Kind?, int) _kindOf(RandomAccessFile file) {
  file.setPositionSync(0);
  final head = file.readSync(12);
  final id3 = Id3Tag.lengthOf(head);
  if (id3 != null) {
    file.setPositionSync(id3);
    return file.readSync(4).startsWith('fLaC') ? (_Kind.flac, id3) : (_Kind.mp3, 0);
  }
  if (head.startsWith('fLaC')) return (_Kind.flac, 0);
  if (head.startsWith('OggS')) return (_Kind.ogg, 0);
  if (head.startsWith('ftyp', 4)) return (_Kind.mp4, 0);
  if (head.startsWith('RIFF') && head.startsWith('WAVE', 8)) return (_Kind.wav, 0);
  // The start of an MPEG audio frame (layer 1 to 3): an MP3 without tags.
  final mpeg = head.length > 2 && head[0] == 0xFF && head[1] & 0xE0 == 0xE0 && head[1] & 6 != 0;
  return (mpeg ? _Kind.mp3 : null, 0);
}

AudioTags _read(RandomAccessFile file) {
  final (kind, start) = _kindOf(file);
  switch (kind) {
    case null:
      return AudioTags.empty;
    case _Kind.mp3:
      final length = Id3Tag.lengthOf(file.takeAt(0, 10));
      return length == null ? AudioTags.empty : Id3Tag.parse(file.takeAt(0, length)).read();
    case _Kind.flac:
      final flac = _Flac(file, start);
      final tags = flac.comments.read(picture: flac.cover);
      if (tags.text.isNotEmpty || start == 0) return tags;
      return Id3Tag.parse(file.takeAt(0, start)).read();
    case _Kind.ogg:
      return _Ogg(file).comments.read();
    case _Kind.mp4:
      final moov = _topBoxes(file).where((box) => box.type == 'moov').firstOrNull;
      if (moov == null) return AudioTags.empty;
      return Mp4Movie.parse(file.takeAt(moov.content, moov.end - moov.content)).read();
    case _Kind.wav:
      final chunk = _wavChunks(file).where((chunk) => chunk.isId3).firstOrNull;
      if (chunk != null) return Id3Tag.parse(file.takeAt(chunk.start + 8, chunk.size)).read();
      return _wavInfo(file);
  }
}

void _write(RandomAccessFile file, RandomAccessFile out, TagEdit edit) {
  final (kind, start) = _kindOf(file);
  switch (kind) {
    case null:
      throw const TagException('This type of file cannot be changed');
    case _Kind.mp3:
      _writeMp3(file, out, edit);
    case _Kind.flac:
      _Flac(file, start).write(out, edit);
    case _Kind.ogg:
      _Ogg(file).write(out, edit);
    case _Kind.mp4:
      _writeMp4(file, out, edit);
    case _Kind.wav:
      _writeWav(file, out, edit);
  }
}

// MP3

void _writeMp3(RandomAccessFile file, RandomAccessFile out, TagEdit edit) {
  final length = Id3Tag.lengthOf(file.takeAt(0, 10)) ?? 0;
  final tag = length == 0 ? Id3Tag.create() : Id3Tag.parse(file.takeAt(0, length));
  tag.apply(edit);
  out.writeFromSync(tag.build());
  final end = file.lengthSync();
  final old = end - length >= 128 ? file.takeAt(end - 128, 128) : Uint8List(0);
  if (!old.startsWith('TAG')) return file.copyInto(out, length, end);

  // An old ID3v1 tag at the end repeats the main fields; keep it in step.
  file.copyInto(out, length, end - 128);
  const places = {
    TagField.title: (3, 30),
    TagField.artist: (33, 30),
    TagField.album: (63, 30),
    TagField.year: (93, 4),
  };
  for (final MapEntry(key: field, :value) in edit.text.entries) {
    final place = places[field];
    if (place == null) continue;
    final (at, size) = place;
    final codes = [for (final unit in value.codeUnits.take(size)) unit < 256 ? unit : 63];
    old
      ..fillRange(at, at + size, 0)
      ..setAll(at, codes);
  }
  out.writeFromSync(old);
}

// FLAC

class _Flac {
  _Flac(this._file, this._start) {
    if (!_file.takeAt(_start, 4).startsWith('fLaC')) throw const TagException('Not a FLAC file');
    while (true) {
      final header = _file.take(4);
      _blocks.add((header[0] & 0x7F, _file.take(header.u24(1))));
      if (header[0] & 0x80 != 0) break;
    }
    _audio = _file.positionSync();
    final found = _blocks.where((block) => block.$1 == _commentType).firstOrNull;
    comments = found == null ? VorbisComments('BMusic', []) : VorbisComments.parse(found.$2);
  }

  static const _paddingType = 1;
  static const _commentType = 4;
  static const _pictureType = 6;

  final RandomAccessFile _file;
  final int _start;
  final _blocks = <(int, Uint8List)>[];
  late final int _audio;
  late final VorbisComments comments;

  TagPicture? get cover {
    final pictures = [
      for (final (type, data) in _blocks)
        if (type == _pictureType) FlacPicture.parse(data),
    ];
    return (pictures.where((p) => p.type == 3).firstOrNull ?? pictures.firstOrNull)?.picture;
  }

  void write(RandomAccessFile out, TagEdit edit) {
    comments.apply(edit, inlinePicture: false);
    final blocks = [
      // The first block describes the audio and must stay first.
      for (final (type, data) in _blocks)
        if (type != _paddingType &&
            type != _commentType &&
            !(type == _pictureType && edit.changePicture))
          (type, data),
      (_commentType, comments.build()),
      if (edit.changePicture && edit.picture != null)
        (_pictureType, FlacPicture(3, edit.picture!).build()),
      (_paddingType, Uint8List(4096)),
    ];
    _file.copyInto(out, 0, _start);
    out.writeFromSync(latin1.encode('fLaC'));
    for (final (i, (type, data)) in blocks.indexed) {
      if (data.length > 0xFFFFFF) throw const TagException('The picture is too large');
      out
        ..writeFromSync([type | (i == blocks.length - 1 ? 0x80 : 0), ...be24(data.length)])
        ..writeFromSync(data);
    }
    _file.copyInto(out, _audio, _file.lengthSync());
  }
}

// Ogg Vorbis and Opus

class _Ogg {
  _Ogg(this._file) {
    _file.setPositionSync(0);
    _first = _nextPage()!;
    final opus = _first.body.startsWith('OpusHead');
    if (!opus && !_first.body.startsWith('\x01vorbis')) {
      throw const TagException('Only Vorbis and Opus audio is supported');
    }
    // After the identification page: the comments, and for Vorbis the decoder's setup.
    final packets = OggPackets(opus ? 1 : 2);
    while (!packets.complete) {
      final page = _nextPage();
      if (page == null) throw const TagException('The file ends too early');
      if (page.serial != _first.serial) throw const TagException('Files with video cannot be read');
      packets.add(page);
      _headerPages++;
    }
    if (!packets.clean || packets.packets.length != packets.wanted) {
      throw const TagException('Unusual Ogg layout');
    }
    _audio = _file.positionSync();
    _packets = packets.packets;
    _prefix = opus ? 'OpusTags' : '\x03vorbis';
    if (!_packets.first.startsWith(_prefix)) throw const TagException('Damaged Ogg file');
    comments = VorbisComments.parse(_packets.first, _prefix.length);
  }

  final RandomAccessFile _file;
  late final OggPage _first;
  late final List<Uint8List> _packets;
  late final String _prefix;
  late final int _audio;
  int _headerPages = 0;
  late final VorbisComments comments;

  OggPage? _nextPage() {
    final header = _file.readSync(27);
    if (header.isEmpty) return null;
    if (!header.startsWith('OggS') || header.length < 27) {
      throw const TagException('Damaged Ogg file');
    }
    final pieces = _file.take(header[26]);
    return OggPage(header, pieces, _file.take(pieces.fold(0, (sum, size) => sum + size)));
  }

  void write(RandomAccessFile out, TagEdit edit) {
    comments.apply(edit, inlinePicture: true);
    final packets = [
      joinBytes([
        latin1.encode(_prefix),
        comments.build(),
        if (_prefix != 'OpusTags') const [1], // Vorbis ends its comments with a set bit.
      ]),
      ..._packets.skip(1),
    ];
    final headers = OggPage.pack(packets, _first.serial);
    out.writeFromSync(_first.numbered(0));
    for (final (i, page) in headers.indexed) {
      out.writeFromSync(page.numbered(i + 1));
    }
    final shift = headers.length - _headerPages;
    if (shift == 0) return _file.copyInto(out, _audio, _file.lengthSync());
    // Pages are numbered, so the audio's must be too.
    _file.setPositionSync(_audio);
    var renumber = true;
    for (var page = _nextPage(); page != null; page = _nextPage()) {
      if (page.isFirst) renumber = false; // Another song joined on, with its own numbers.
      out.writeFromSync(page.numbered(renumber ? page.sequence + shift : page.sequence));
    }
  }
}

// MP4

class _TopBox {
  const _TopBox(this.type, this.start, this.content, this.end);

  final String type;
  final int start;
  final int content;
  final int end;
}

List<_TopBox> _topBoxes(RandomAccessFile file) {
  final length = file.lengthSync();
  final boxes = <_TopBox>[];
  for (var at = 0; at + 8 <= length;) {
    final header = file.takeAt(at, 8);
    var size = header.u32(0);
    var headerLength = 8;
    if (size == 1) {
      size = file.take(8).u64(0);
      headerLength = 16;
    } else if (size == 0) {
      size = length - at; // Up to the end of the file.
    }
    if (size < headerLength || at + size > length) throw const TagException('Damaged MP4 file');
    boxes.add(_TopBox(header.latin(4, 8), at, at + headerLength, at + size));
    at += size;
  }
  return boxes;
}

void _writeMp4(RandomAccessFile file, RandomAccessFile out, TagEdit edit) {
  final boxes = _topBoxes(file);
  if (boxes.any((box) => box.type == 'moof')) {
    throw const TagException('Streaming files cannot be changed');
  }
  final index = boxes.indexWhere((box) => box.type == 'moov');
  if (index < 0) throw const TagException('Damaged MP4 file');
  final moov = boxes[index];
  final movie = Mp4Movie.parse(file.takeAt(moov.content, moov.end - moov.content))..apply(edit);

  // Space reserved right after the index can take up the difference.
  final spare = index + 1 < boxes.length && const {'free', 'skip'}.contains(boxes[index + 1].type)
      ? boxes[index + 1]
      : null;
  final oldEnd = spare?.end ?? moov.end;
  var built = movie.build();
  final left = oldEnd - moov.start - built.length;
  final audioFollows = boxes.skip(index).any((box) => box.type == 'mdat');
  var padding = 0;
  if (!audioFollows) {
    padding = 0;
  } else if (left == 0 || left >= 8) {
    padding = left;
  } else {
    padding = 2048;
    movie.shiftAudio(built.length + padding - (oldEnd - moov.start), from: oldEnd);
    built = movie.build();
  }
  file.copyInto(out, 0, moov.start);
  out.writeFromSync(built);
  if (padding > 0) {
    out.writeFromSync(joinBytes([be32(padding), latin1.encode('free'), Uint8List(padding - 8)]));
  }
  file.copyInto(out, oldEnd, file.lengthSync());
}

// WAV

class _WavChunk {
  const _WavChunk(this.id, this.start, this.size);

  final String id;
  final int start;
  final int size;

  /// Chunks are padded to an even length.
  int get end => start + 8 + size + (size & 1);
  bool get isId3 => id.toLowerCase() == 'id3 ';
}

List<_WavChunk> _wavChunks(RandomAccessFile file) {
  final length = file.lengthSync();
  final chunks = <_WavChunk>[];
  for (var at = 12; at + 8 <= length;) {
    final header = file.takeAt(at, 8);
    var size = header.u32le(4);
    // Recordings that were cut short often have a wrong size here.
    if (at + 8 + size > length) size = length - at - 8;
    chunks.add(_WavChunk(header.latin(0, 4), at, size));
    at = chunks.last.end;
  }
  return chunks;
}

const _infoNames = {
  'INAM': 'TITLE',
  'IART': 'ARTIST',
  'IPRD': 'ALBUM',
  'IGNR': 'GENRE',
  'ICRD': 'DATE',
  'ITRK': 'TRACKNUMBER',
};

/// The older kind of WAV tags: a list of short texts.
Uint8List? _infoList(RandomAccessFile file) {
  for (final chunk in _wavChunks(file)) {
    if (chunk.id != 'LIST' || chunk.size < 4) continue;
    final data = file.takeAt(chunk.start + 8, chunk.size);
    if (data.startsWith('INFO')) return data.view(4);
  }
  return null;
}

List<(String, Uint8List)> _infoItems(Uint8List? list) {
  final items = <(String, Uint8List)>[];
  if (list == null) return items;
  for (var at = 0; at + 8 <= list.length;) {
    final size = list.u32le(at + 4);
    if (at + 8 + size > list.length) break;
    items.add((list.latin(at, at + 4), list.view(at + 8, at + 8 + size)));
    at += 8 + size + (size & 1);
  }
  return items;
}

AudioTags _wavInfo(RandomAccessFile file) {
  final text = <String, String>{};
  for (final (id, data) in _infoItems(_infoList(file))) {
    final key = _infoNames[id];
    final value = data.utf8Text(0, data.length).replaceAll('\u0000', '').trim();
    if (key != null && value.isNotEmpty) text[key] = value;
  }
  return AudioTags(text: text);
}

void _writeWav(RandomAccessFile file, RandomAccessFile out, TagEdit edit) {
  final chunks = _wavChunks(file);
  final old = chunks.where((chunk) => chunk.isId3).firstOrNull;
  final info = _infoItems(_infoList(file));
  final Id3Tag tag;
  if (old != null) {
    tag = Id3Tag.parse(file.takeAt(old.start + 8, old.size));
  } else {
    // A first ID3 tag must not hide what the older list says.
    final known = _wavInfo(file);
    tag = Id3Tag.create()
      ..apply(
        TagEdit(
          text: {
            for (final field in TagField.values)
              if (known[field].isNotEmpty && tagProblem(field, known[field]) == null)
                field: known[field],
          },
        ),
      );
  }
  tag.apply(edit);

  List<int> chunk(String id, Uint8List data) => joinBytes([
    latin1.encode(id),
    le32(data.length),
    data,
    if (data.length.isOdd) const [0],
  ]);

  // Both kinds of tags, because other programs read either one.
  for (final MapEntry(key: id, value: key) in _infoNames.entries) {
    for (final MapEntry(key: field, :value) in edit.text.entries) {
      if (field.key != key) continue;
      info.removeWhere((item) => item.$1 == id);
      if (value.isEmpty) continue;
      final content = joinBytes([utf8.encode(value), Uint8List(1)]);
      info.add((id, content));
    }
  }
  file.copyInto(out, 0, 12);
  for (final part in chunks) {
    if (part.isId3) continue;
    if (part.id == 'LIST' && file.takeAt(part.start + 8, 4).startsWith('INFO')) continue;
    file.copyInto(out, part.start, part.start + 8 + part.size);
    if (part.size.isOdd) out.writeByteSync(0);
  }
  if (info.isNotEmpty) {
    final list = [for (final (id, data) in info) chunk(id, data)];
    out.writeFromSync(chunk('LIST', joinBytes([latin1.encode('INFO'), ...list])));
  }
  out.writeFromSync(chunk('id3 ', tag.build()));
  final size = out.positionSync() - 8;
  out
    ..setPositionSync(4)
    ..writeFromSync(le32(size));
}
