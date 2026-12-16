import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider_windows/path_provider_windows.dart';

bool get isDesktop => Platform.isWindows || Platform.isMacOS || Platform.isLinux;

/// FOLDERID_Music in the Windows API.
const _windowsMusicFolderId = '{4BD8D571-6D19-48D3-BE97-422220080E43}';

/// The user's own Music folder.
Future<String?> systemMusicFolder() async {
  if (Platform.isWindows) {
    // Asks Windows, so a Music folder moved to OneDrive or another drive is found too.
    try {
      // The analyzer sees the package's stub, whose result is never null; the real one can be.
      // ignore: unnecessary_nullable_for_final_variable_declarations
      final Object? path = await PathProviderWindows().getPath(_windowsMusicFolderId);
      if (path is String && path.isNotEmpty) return path;
    } catch (_) {
      // Fall through to the usual place.
    }
    final home = Platform.environment['USERPROFILE'];
    return home == null ? null : p.join(home, 'Music');
  }
  if (Platform.isMacOS) return MacFolderAccess.musicFolder();
  final home = Platform.environment['HOME'];
  if (home == null) return null;
  try {
    final result = await Process.run('xdg-user-dir', ['MUSIC']);
    final path = (result.stdout as String).trim();
    if (path.isNotEmpty && path != home) return path;
  } on ProcessException {
    // Not installed; use the default name.
  }
  return p.join(home, 'Music');
}

/// Opens the file manager with [path] selected.
Future<void> showInFileManager(String path) async {
  if (Platform.isWindows) {
    await Process.start('explorer.exe', ['/select,', path]);
  } else if (Platform.isMacOS) {
    await Process.start('open', ['-R', path]);
  } else {
    await Process.start('xdg-open', [p.dirname(path)]);
  }
}

/// macOS only lets a sandboxed app reopen a chosen folder after a restart through a
/// "security-scoped bookmark" (see FolderAccess.swift).
abstract final class MacFolderAccess {
  static const _channel = MethodChannel('bmusic/folder_access');

  static Future<String?> musicFolder() async {
    try {
      return await _channel.invokeMethod<String>('musicFolder');
    } on PlatformException {
      return null;
    }
  }

  /// Saves permission for a folder the user has just picked.
  static Future<String?> createBookmark(String path) =>
      _channel.invokeMethod<String>('createBookmark', path);

  /// Reopens a saved folder; returns its current path, or null when it is gone.
  static Future<String?> resolveBookmark(String bookmark) async {
    try {
      return await _channel.invokeMethod<String>('resolveBookmark', bookmark);
    } on PlatformException {
      return null;
    }
  }
}
