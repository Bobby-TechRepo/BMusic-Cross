import 'dart:typed_data';

import 'audio_tags.dart';
import 'bytes.dart';

/// One page of an Ogg file. Packets are cut into pieces of 255 bytes that fill the pages.
class OggPage {
  OggPage(this.header, this.pieces, this.body);

  /// The 27 bytes before the list of pieces.
  final Uint8List header;
  final Uint8List pieces;
  final Uint8List body;

  int get serial => header.u32le(14);
  int get sequence => header.u32le(18);
  bool get isFirst => header[5] & 2 != 0;

  /// The same page with another place in the stream.
  Uint8List numbered(int sequence) {
    final bytes = joinBytes([header, pieces, body]);
    bytes
      ..setAll(18, le32(sequence))
      ..setAll(22, const [0, 0, 0, 0]);
    return bytes..setAll(22, le32(_checksum(bytes)));
  }

  /// Spreads [packets] over new pages, which only hold headers (so their time is 0).
  static List<OggPage> pack(List<Uint8List> packets, int serial) {
    final sizes = <int>[];
    final starts = <int>{};
    for (final packet in packets) {
      starts.add(sizes.length);
      for (var left = packet.length; ; left -= 255) {
        sizes.add(left >= 255 ? 255 : left);
        if (left < 255) break;
      }
    }
    final body = joinBytes(packets);
    final pages = <OggPage>[];
    var at = 0;
    for (var first = 0; first < sizes.length; first += 255) {
      final pieces = Uint8List.fromList(sizes.skip(first).take(255).toList());
      final length = pieces.fold(0, (sum, size) => sum + size);
      final ends = pieces.any((size) => size < 255);
      final header = Uint8List(27)
        ..setAll(0, 'OggS'.codeUnits)
        ..[5] = starts.contains(first)
            ? 0
            : 1 // 1: carries on from the page before.
        ..setAll(6, ends ? Uint8List(8) : List.filled(8, 255))
        ..setAll(14, le32(serial))
        ..[26] = pieces.length;
      pages.add(OggPage(header, pieces, body.view(at, at + length)));
      at += length;
    }
    return pages;
  }

  static final _table = List.generate(256, (i) {
    var value = i << 24;
    for (var bit = 0; bit < 8; bit++) {
      value = value & 0x80000000 != 0 ? (value << 1) ^ 0x04C11DB7 : value << 1;
    }
    return value & 0xFFFFFFFF;
  });

  static int _checksum(Uint8List bytes) {
    var crc = 0;
    for (final byte in bytes) {
      crc = ((crc << 8) & 0xFFFFFFFF) ^ _table[(crc >> 24) ^ byte];
    }
    return crc;
  }
}

/// Puts packets back together from pages, until there are [wanted] of them.
class OggPackets {
  OggPackets(this.wanted);

  final int wanted;
  final packets = <Uint8List>[];
  var _open = BytesBuilder();

  bool get complete => packets.length >= wanted;

  /// Whether anything is left over after the last wanted packet.
  bool get clean => _open.isEmpty;

  void add(OggPage page) {
    var at = 0;
    for (final size in page.pieces) {
      _open.add(page.body.view(at, at + size));
      at += size;
      if (_open.length > 64 * 1024 * 1024) throw const TagException('Damaged Ogg file');
      if (size < 255) {
        packets.add(_open.takeBytes());
        _open = BytesBuilder();
      }
    }
  }
}
