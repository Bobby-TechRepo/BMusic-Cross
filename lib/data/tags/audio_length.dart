import 'dart:typed_data';

import 'bytes.dart';

/// The length of an MPEG audio stream (MP3) in milliseconds. [start] is the first part of the
/// audio, [size] the number of bytes in all of it. Null when no audio is found.
int? mpegLength(Uint8List start, int size) {
  for (var at = 0; at + 4 <= start.length; at++) {
    final frame = _MpegFrame.parse(start, at);
    if (frame == null) continue;
    // Any two bytes can look like a frame; a real one is followed by another.
    final next = at + frame.size;
    if (next + 4 <= start.length && _MpegFrame.parse(start, next) == null) continue;

    final frames = _countedFrames(start, at, frame);
    if (frames != null && frames > 0) return frames * frame.samples * 1000 ~/ frame.sampleRate;
    return (size - at) * 8 ~/ frame.kilobits;
  }
  return null;
}

/// Encoders of variable bit rate store the number of frames in the first one.
int? _countedFrames(Uint8List data, int at, _MpegFrame frame) {
  final xing = at + 4 + frame.sideInfo;
  if (data.startsWith('Xing', xing) || data.startsWith('Info', xing)) {
    return data.length >= xing + 12 && data.u32(xing + 4) & 1 != 0 ? data.u32(xing + 8) : null;
  }
  final vbri = at + 36;
  return data.startsWith('VBRI', vbri) && data.length >= vbri + 18 ? data.u32(vbri + 14) : null;
}

class _MpegFrame {
  const _MpegFrame(this.kilobits, this.sampleRate, this.samples, this.size, this.sideInfo);

  static const _rates = {
    // Kilobits per second by layer, for MPEG 1 and for MPEG 2 and 2.5.
    (1, 1): [32, 64, 96, 128, 160, 192, 224, 256, 288, 320, 352, 384, 416, 448],
    (1, 2): [32, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320, 384],
    (1, 3): [32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320],
    (2, 1): [32, 48, 56, 64, 80, 96, 112, 128, 144, 160, 176, 192, 224, 256],
    (2, 2): [8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160],
    (2, 3): [8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160],
  };

  static _MpegFrame? parse(Uint8List data, int at) {
    if (data[at] != 0xFF || data[at + 1] & 0xE0 != 0xE0) return null;
    final version = data[at + 1] >> 3 & 3; // 3: MPEG 1, 2: MPEG 2, 0: MPEG 2.5.
    final layer = 4 - (data[at + 1] >> 1 & 3);
    final rateIndex = data[at + 2] >> 4;
    final sampleIndex = data[at + 2] >> 2 & 3;
    if (version == 1 || layer == 4 || rateIndex == 0 || rateIndex == 15 || sampleIndex == 3) {
      return null;
    }
    final first = version == 3;
    final kilobits = _rates[(first ? 1 : 2, layer)]![rateIndex - 1];
    final sampleRate =
        const [44100, 48000, 32000][sampleIndex] ~/ (first ? 1 : (version == 2 ? 2 : 4));
    final samples = layer == 1 ? 384 : (layer == 3 && !first ? 576 : 1152);
    final padding = (data[at + 2] >> 1 & 1) * (layer == 1 ? 4 : 1);
    final mono = data[at + 3] >> 6 == 3;
    return _MpegFrame(
      kilobits,
      sampleRate,
      samples,
      samples * kilobits * 125 ~/ sampleRate + padding,
      first ? (mono ? 17 : 32) : (mono ? 9 : 17),
    );
  }

  final int kilobits;
  final int sampleRate;

  /// Samples per channel in one frame.
  final int samples;
  final int size;

  /// Bytes between the header and the place for a frame count.
  final int sideInfo;
}

/// The length in milliseconds of [samples] at [rate] per second.
int? samplesLength(int samples, int rate) =>
    samples > 0 && rate > 0 ? (samples * 1000 / rate).round() : null;

/// From FLAC's first block, which describes the audio.
int? flacLength(Uint8List info) {
  final rate = info.u24(10) >> 4;
  final samples = (info[13] & 0x0F) << 32 | info.u32(14);
  return samplesLength(samples, rate);
}

/// From an MP4 file's "mvhd" box.
int? mp4Length(Uint8List header) {
  final wide = header[0] == 1;
  return wide
      ? samplesLength(header.u64(24), header.u32(20))
      : samplesLength(header.u32(16), header.u32(12));
}

/// From the last page of an Ogg file ([end] is the file's end) and its first packet.
int? oggLength(Uint8List end, Uint8List firstPacket, int serial) {
  final opus = firstPacket.startsWith('OpusHead');
  final rate = opus ? 48000 : firstPacket.u32le(12);
  final skip = opus ? firstPacket[10] | firstPacket[11] << 8 : 0;
  for (var at = end.length - 27; at >= 0; at--) {
    if (end[at] != 0x4F || !end.startsWith('OggS', at) || end.u32le(at + 14) != serial) continue;
    final position = end.u32le(at + 6) | end.u32le(at + 10) << 32;
    if (position > 0) return samplesLength(position - skip, rate);
  }
  return null;
}
