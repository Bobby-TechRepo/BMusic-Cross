import 'dart:convert';
import 'dart:typed_data';

/// Number and text access used by the tag formats. Reading past the end throws a [RangeError].
extension ByteReading on Uint8List {
  int u16(int at) => this[at] << 8 | this[at + 1];
  int u24(int at) => this[at] << 16 | this[at + 1] << 8 | this[at + 2];
  int u32(int at) => u16(at) << 16 | u16(at + 2);
  int u64(int at) => u32(at) << 32 | u32(at + 4);
  int u32le(int at) => this[at] | this[at + 1] << 8 | this[at + 2] << 16 | this[at + 3] << 24;

  /// ID3's 28-bit numbers: seven bits in each byte.
  int synchsafe(int at) =>
      (this[at] & 0x7F) << 21 |
      (this[at + 1] & 0x7F) << 14 |
      (this[at + 2] & 0x7F) << 7 |
      (this[at + 3] & 0x7F);

  String latin(int from, int to) => latin1.decode(Uint8List.sublistView(this, from, to));

  String utf8Text(int from, int to) =>
      utf8.decode(Uint8List.sublistView(this, from, to), allowMalformed: true);

  bool startsWith(String text, [int at = 0]) =>
      length >= at + text.length && latin(at, at + text.length) == text;

  Uint8List view(int from, [int? to]) => Uint8List.sublistView(this, from, to);
}

List<int> be24(int value) => [value >> 16 & 255, value >> 8 & 255, value & 255];
List<int> be32(int value) => [value >> 24 & 255, ...be24(value)];
List<int> be64(int value) => [...be32(value >> 32), ...be32(value)];
List<int> le32(int value) => be32(value).reversed.toList();
List<int> synchsafe(int value) => [
  value >> 21 & 127,
  value >> 14 & 127,
  value >> 7 & 127,
  value & 127,
];

Uint8List joinBytes(Iterable<List<int>> parts) {
  final builder = BytesBuilder(copy: false);
  parts.forEach(builder.add);
  return builder.takeBytes();
}
