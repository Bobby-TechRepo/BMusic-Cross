import '../../utils/hash.dart';
import '../../utils/text.dart';
import 'song.dart';

/// Where a top-level folder lives, so the UI can label it ("Internal storage", "SD card").
enum VolumeKind { internal, external, other }

/// A folder of the music library, built from the songs' file paths.
class MusicFolder {
  MusicFolder({
    required this.path,
    required this.name,
    required this.folders,
    required this.songs,
    this.volume,
  }) : songCount = songs.length + folders.fold(0, (sum, folder) => sum + folder.songCount);

  /// Absolute path with forward slashes and no trailing slash; "" for the virtual root.
  final String path;
  final String name;

  /// Sub-folders with music somewhere below them, sorted by name.
  final List<MusicFolder> folders;

  /// The songs directly in this folder, sorted by file name.
  final List<Song> songs;

  /// All songs in this folder and below.
  final int songCount;

  /// Set on storage volumes and music-folder roots only.
  final VolumeKind? volume;

  /// Stable ID for saved queues (paths can contain any character).
  String get key => folderKey(path);

  /// This folder's songs, then each sub-folder's, depth first: the order folders play in.
  List<Song> allSongs() => [...songs, for (final folder in folders) ...folder.allSongs()];

  /// The folders from the root down to [target] (inclusive); empty when it is not here.
  List<MusicFolder> trail(String target) {
    if (path == target) return [this];
    for (final child in folders) {
      final below = child.trail(target);
      if (below.isNotEmpty) return [this, ...below];
    }
    return const [];
  }

  /// Like [trail], but falls back to the closest parent that still exists.
  List<MusicFolder> nearestTrail(String target) {
    var candidate = target;
    while (true) {
      final found = trail(candidate);
      if (found.isNotEmpty) return found;
      final slash = candidate.lastIndexOf('/');
      if (slash < 0) return [this];
      candidate = candidate.substring(0, slash);
    }
  }
}

/// Short, stable ID of a folder path.
String folderKey(String path) => BigInt.from(fnv1a(path)).toUnsigned(64).toRadixString(16);

class _Node {
  _Node(this.path, this.name, [this.volume]);

  final String path;
  final String name;
  final VolumeKind? volume;
  final folders = <String, _Node>{};
  final songs = <Song>[];

  MusicFolder freeze() {
    final children = folders.values.map((node) => node.freeze()).toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    String fileName(Song s) =>
        (s.displayName.isEmpty ? fileNameOf(s.path) : s.displayName).toLowerCase();
    final direct = [...songs]..sort((a, b) => fileName(a).compareTo(fileName(b)));
    return MusicFolder(path: path, name: name, folders: children, songs: direct, volume: volume);
  }
}

abstract final class FolderTree {
  static const rootPath = '';
  static final _emulated = RegExp(r'^/storage/emulated/\d+');
  static final _removable = RegExp(r'^/storage/[^/]+');

  /// The volume a directory is on. On desktop [roots] holds the chosen music folders, which
  /// play the part that storage volumes play on Android.
  static (String, VolumeKind) volumeOf(String directory, [List<String> roots = const []]) {
    String? best;
    for (final root in roots) {
      final inside = directory == root || directory.startsWith('$root/');
      if (inside && (best == null || root.length < best.length)) best = root;
    }
    if (best != null) return (best, VolumeKind.other);
    final emulated = _emulated.firstMatch(directory)?[0];
    if (emulated != null) return (emulated, VolumeKind.internal);
    final removable = _removable.firstMatch(directory)?[0];
    if (removable != null && removable != '/storage/self') return (removable, VolumeKind.external);
    return ('/', VolumeKind.other);
  }

  /// Builds the folder tree. The root's children are the volumes (or chosen music folders),
  /// or, when all music is in one of them, its folders directly.
  static MusicFolder build(Iterable<Song> songs, {List<String> roots = const []}) {
    final cleanRoots = [for (final root in roots) _clean(root)];
    final volumes = <String, _Node>{};
    for (final song in songs) {
      final path = song.path.replaceAll('\\', '/');
      final slash = path.lastIndexOf('/');
      if (slash <= 0) continue;
      final directory = path.substring(0, slash);
      final (volumeRoot, kind) = volumeOf(directory, cleanRoots);
      var node = volumes.putIfAbsent(volumeRoot, () {
        final name = volumeRoot.split('/').last;
        return _Node(volumeRoot, name.isEmpty ? '/' : name, kind);
      });
      for (final segment in directory.substring(volumeRoot.length).split('/')) {
        if (segment.isEmpty) continue;
        final childPath = node.path == '/' ? '/$segment' : '${node.path}/$segment';
        node = node.folders.putIfAbsent(segment, () => _Node(childPath, segment));
      }
      node.songs.add(song);
    }
    final frozen = volumes.values.map((node) => node.freeze()).toList();
    if (frozen.length == 1) {
      return MusicFolder(
        path: rootPath,
        name: '',
        folders: frozen.single.folders,
        songs: frozen.single.songs,
      );
    }
    frozen.sort((a, b) {
      final order = a.volume!.index.compareTo(b.volume!.index);
      return order != 0 ? order : a.path.compareTo(b.path);
    });
    return MusicFolder(path: rootPath, name: '', folders: frozen, songs: const []);
  }

  static String _clean(String path) {
    final slashed = path.replaceAll('\\', '/');
    return slashed.length > 1 && slashed.endsWith('/')
        ? slashed.substring(0, slashed.length - 1)
        : slashed;
  }
}
