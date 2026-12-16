import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

/// A small JSON file. Writes run one at a time, rapid saves collapse into the latest one, and
/// the old file stays intact until the new one is complete.
class JsonStore {
  JsonStore(this.file);

  final File file;
  Object? _pending;
  Future<void>? _writing;

  Future<Map<String, dynamic>?> read() async {
    try {
      if (!await file.exists()) return null;
      return jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    } catch (error) {
      debugPrint('Could not read ${file.path}: $error');
      return null;
    }
  }

  /// Saves [data]; completes once this or a newer value is on disk.
  Future<void> write(Map<String, dynamic> data) {
    _pending = data;
    return _writing ??= _drain();
  }

  Future<void> _drain() async {
    try {
      while (_pending != null) {
        final data = _pending;
        _pending = null;
        try {
          final temp = File('${file.path}.tmp');
          await temp.writeAsString(jsonEncode(data), flush: true);
          await temp.rename(file.path);
        } catch (error) {
          debugPrint('Could not save ${file.path}: $error');
        }
      }
    } finally {
      _writing = null;
    }
  }
}
