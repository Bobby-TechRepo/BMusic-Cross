import 'dart:typed_data';

import '../../platform/android_bridge.dart';
import '../models/song.dart';

/// Where the library's songs come from: MediaStore on Android, folders on desktop.
abstract interface class LibrarySource {
  Future<bool> hasPermission();
  Future<bool> requestPermission();

  /// The songs found last time, if that is quicker than a full [load]; null otherwise.
  Future<List<Song>?> cached();

  Future<List<Song>> load({void Function(int filesSeen)? onProgress});

  /// Fires when [load] would return something new.
  Stream<void> get changes;

  /// The folders that take the place of storage volumes in the Folders tab; empty on Android.
  List<String> get roots;

  Future<Uint8List?> artwork(Song song, int size);

  void dispose();
}

class AndroidLibrarySource implements LibrarySource {
  @override
  Future<bool> hasPermission() => AndroidBridge.hasPermission();

  @override
  Future<bool> requestPermission() => AndroidBridge.requestPermission();

  @override
  Future<List<Song>?> cached() async => null;

  @override
  Future<List<Song>> load({void Function(int filesSeen)? onProgress}) => AndroidBridge.querySongs();

  @override
  Stream<void> get changes => AndroidBridge.libraryChanges;

  @override
  List<String> get roots => const [];

  @override
  Future<Uint8List?> artwork(Song song, int size) => AndroidBridge.artwork(song, size);

  @override
  void dispose() {}
}
