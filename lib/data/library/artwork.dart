import 'dart:async';
import 'dart:collection';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../models/song.dart';
import 'library_source.dart';

/// Loads cover art, a few files at a time, and remembers which songs have none.
class ArtworkLoader {
  ArtworkLoader(this._source);

  static const _parallel = 3;

  final LibrarySource _source;
  final _missing = <int>{};
  final _waiting = Queue<Completer<void>>();
  int _running = 0;

  bool isMissing(Song song) => _missing.contains(song.id);

  Future<Uint8List?> bytes(Song song, int size) async {
    if (isMissing(song)) return null;
    if (_running >= _parallel) {
      final turn = Completer<void>();
      // Newest first: those are the rows on screen after a quick scroll.
      _waiting.addFirst(turn);
      await turn.future;
    } else {
      _running++;
    }
    try {
      final bytes = await _source.artwork(song, size);
      if (bytes == null || bytes.isEmpty) {
        _missing.add(song.id);
        return null;
      }
      return bytes;
    } catch (_) {
      _missing.add(song.id);
      return null;
    } finally {
      _waiting.isEmpty ? _running-- : _waiting.removeFirst().complete();
    }
  }

  /// Forget missing covers; the files may have been given some.
  void reset() => _missing.clear();
}

/// A song's cover, decoded no larger than [size] pixels and kept in Flutter's image cache.
class ArtworkImage extends ImageProvider<ArtworkImage> {
  const ArtworkImage(this.loader, this.song, this.size);

  final ArtworkLoader loader;
  final Song song;
  final int size;

  @override
  Future<ArtworkImage> obtainKey(ImageConfiguration configuration) => SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(ArtworkImage key, ImageDecoderCallback decode) =>
      MultiFrameImageStreamCompleter(codec: _load(decode), scale: 1);

  Future<ui.Codec> _load(ImageDecoderCallback decode) async {
    final bytes = await loader.bytes(song, size);
    if (bytes == null) throw const ArtworkMissing();
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    return decode(
      buffer,
      getTargetSize: (width, height) {
        final shorter = width < height ? width : height;
        if (shorter <= size) return ui.TargetImageSize(width: width, height: height);
        final scale = size / shorter;
        return ui.TargetImageSize(width: (width * scale).round(), height: (height * scale).round());
      },
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ArtworkImage && other.song.id == song.id && other.size == size;

  @override
  int get hashCode => Object.hash(song.id, size);
}

class ArtworkMissing implements Exception {
  const ArtworkMissing();

  @override
  String toString() => 'This song has no cover art';
}
