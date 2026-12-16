import 'dart:io';

import 'package:flutter/foundation.dart';

import '../app_info.dart';

/// Keeps the last crash in a file, so the user can choose to share it from Settings. Nothing is
/// ever sent by itself. On Android, crashes outside of Dart are written to the same file.
class CrashReporter {
  CrashReporter(this._file);

  /// Repeated stack frames can fill megabytes.
  static const maxLength = 32000;

  final File _file;

  void install() {
    final showError = FlutterError.onError;
    FlutterError.onError = (details) {
      showError?.call(details);
      // Pictures that fail to load and layouts that overflow are no crashes.
      final harmless =
          details.silent ||
          details.library == 'image resource service' ||
          details.library == 'rendering library';
      if (!harmless) _save(details.exception, details.stack);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      debugPrint('Uncaught: $error\n$stack');
      _save(error, stack);
      return true;
    };
  }

  void _save(Object error, StackTrace? stack) {
    try {
      _file.writeAsStringSync(format(error, stack, DateTime.now()));
    } on FileSystemException {
      // Reporting a problem must not cause another one.
    }
  }

  static String format(Object error, StackTrace? stack, DateTime time) {
    final text = [
      'BMusic crash report',
      'Time: ${time.toUtc().toIso8601String()}',
      'App: $appVersion (Flutter)',
      'System: ${Platform.operatingSystem} ${Platform.operatingSystemVersion}',
      '',
      '$error',
      '${stack ?? ''}'.trimRight(),
      '',
    ].join('\n');
    return text.length <= maxLength ? text : '${text.substring(0, maxLength)}\n… (truncated)\n';
  }

  /// The saved report, or null when nothing has crashed since the last [clear].
  String? get lastReport {
    try {
      return _file.existsSync() ? _file.readAsStringSync() : null;
    } on FileSystemException {
      return null;
    }
  }

  void clear() {
    try {
      if (_file.existsSync()) _file.deleteSync();
    } on FileSystemException {
      // It will be replaced by the next one.
    }
  }
}
