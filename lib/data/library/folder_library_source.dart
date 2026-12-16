import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import '../../platform/desktop.dart';
import '../app_settings.dart';
import '../models/song.dart';
import 'folder_scanner.dart';
import 'library_source.dart';

enum AddFolderResult { added, alreadyCovered, failed }

/// The desktop library: the system Music folder plus the folders chosen in Settings.
class FolderLibrarySource implements LibrarySource {
  FolderLibrarySource(this._settings, this._indexPath, {this.systemFolder});

  final AppSettings _settings;
  final String _indexPath;

  /// The user's Music folder; null when it could not be found.
  final String? systemFolder;

  final _changes = StreamController<void>.broadcast();
  final _watchers = <StreamSubscription<FileSystemEvent>>[];
  Timer? _debounce;
  List<String> _roots = const [];

  /// macOS permissions already opened in this run, by bookmark.
  final _openBookmarks = <String, String?>{};

  @override
  List<String> get roots => _roots;

  @override
  Stream<void> get changes => _changes.stream;

  @override
  Future<bool> hasPermission() async => true;

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<List<Song>?> cached() async {
    await _refreshRoots();
    return FolderScanner.readIndex(_indexPath, _roots);
  }

  @override
  Future<List<Song>> load({void Function(int filesSeen)? onProgress}) async {
    await _refreshRoots();
    final songs = await FolderScanner.scan(_indexPath, _roots, onProgress: onProgress);
    _watch();
    return songs;
  }

  @override
  Future<Uint8List?> artwork(Song song, int size) async =>
      song.path.isEmpty ? null : FolderScanner.artwork(song.path);

  /// Adds a music folder; the library then reloads through [changes].
  Future<AddFolderResult> addFolder(String path) async {
    final folder = p.normalize(path);
    if (!await Directory(folder).exists()) return AddFolderResult.failed;
    final locations = _settings.musicLocations;
    final current = [?systemFolder, for (final location in locations) location.path];
    if (current.any((root) => p.equals(root, folder) || p.isWithin(root, folder))) {
      return AddFolderResult.alreadyCovered;
    }
    String? bookmark;
    if (Platform.isMacOS) {
      try {
        bookmark = await MacFolderAccess.createBookmark(folder);
      } catch (_) {
        return AddFolderResult.failed;
      }
    }
    _settings.musicLocations = [
      // A new parent folder replaces the folders inside it.
      for (final location in locations)
        if (!p.isWithin(folder, location.path)) location,
      MusicLocation(folder, bookmark: bookmark),
    ];
    _changes.add(null);
    return AddFolderResult.added;
  }

  void removeFolder(MusicLocation location) {
    _settings.musicLocations = [
      for (final other in _settings.musicLocations)
        if (other.path != location.path) other,
    ];
    _changes.add(null);
  }

  Future<void> _refreshRoots() async {
    final roots = <String>[?systemFolder];
    for (final location in _settings.musicLocations) {
      final bookmark = location.bookmark;
      if (Platform.isMacOS && bookmark != null && !_openBookmarks.containsKey(bookmark)) {
        _openBookmarks[bookmark] = await MacFolderAccess.resolveBookmark(bookmark);
      }
      roots.add(_openBookmarks[bookmark] ?? location.path);
    }
    _roots = [
      for (final root in roots)
        if (!roots.any((other) => p.isWithin(other, root))) root,
    ];
  }

  /// Watches the folders so new and deleted files show up by themselves.
  void _watch() {
    _stopWatching();
    if (Platform.isLinux) return; // Linux cannot watch whole folder trees.
    for (final root in _roots) {
      final directory = Directory(root);
      if (!directory.existsSync()) continue;
      try {
        _watchers.add(
          directory.watch(recursive: true).listen((_) => _changedSoon(), onError: (_) {}),
        );
      } on FileSystemException {
        // Some network drives cannot be watched; "Scan for new music" still works.
      }
    }
  }

  void _changedSoon() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 2), () => _changes.add(null));
  }

  void _stopWatching() {
    for (final watcher in _watchers) {
      watcher.cancel();
    }
    _watchers.clear();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _stopWatching();
    _changes.close();
  }
}
