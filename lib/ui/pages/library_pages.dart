import 'package:material_ui/material_ui.dart';

import '../../app_services.dart';
import '../../data/models/folders.dart';
import '../../data/models/media_source.dart';
import '../../data/models/song.dart';
import '../../l10n/l10n.dart';
import '../app_shell.dart';
import '../app_shell_controller.dart';
import '../components/design_kit.dart';
import '../components/library_tiles.dart';
import '../components/sheets.dart';
import '../components/song_row.dart';
import '../theme/app_icons.dart';
import '../theme/theme.dart';

/// Below this width, pages use their phone grids.
const compactWidth = 600.0;

class AlbumsPage extends StatelessWidget {
  const AlbumsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final library = AppScope.of(context).library;
    final shell = AppShell.of(context);
    return ListenableBuilder(
      listenable: library,
      builder: (context, _) {
        final albums = library.albums;
        if (albums.isEmpty) return const EmptyLibrary();
        return LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth - 32;
            final columns = constraints.maxWidth < compactWidth ? 2 : (width / 194).floor();
            final tile = (width - 14 * (columns - 1)) / columns;
            return GridView.builder(
              key: const PageStorageKey('albums'),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                mainAxisExtent: tile + AlbumTile.textHeight(context),
              ),
              itemCount: albums.length,
              itemBuilder: (_, index) => AlbumTile(
                album: albums[index],
                onTap: () => shell.open(AlbumRoute(albums[index].id)),
              ),
            );
          },
        );
      },
    );
  }
}

class ArtistsPage extends StatelessWidget {
  const ArtistsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final library = AppScope.of(context).library;
    final shell = AppShell.of(context);
    return ListenableBuilder(
      listenable: library,
      builder: (context, _) {
        final artists = library.artists;
        if (artists.isEmpty) return const EmptyLibrary();
        return LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < compactWidth) {
              return ListView.builder(
                key: const PageStorageKey('artists'),
                padding: const EdgeInsets.only(top: 4, bottom: 24),
                itemCount: artists.length,
                prototypeItem: ArtistRow(artist: artists.first, onTap: () {}),
                itemBuilder: (_, index) => ArtistRow(
                  artist: artists[index],
                  onTap: () => shell.open(ArtistRoute(artists[index].id)),
                ),
              );
            }
            return GridView.builder(
              key: const PageStorageKey('artists_grid'),
              padding: const EdgeInsets.all(16),
              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 220,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                mainAxisExtent: 188 + MediaQuery.textScalerOf(context).scale(38),
              ),
              itemCount: artists.length,
              itemBuilder: (_, index) => ArtistTile(
                artist: artists[index],
                onTap: () => shell.open(ArtistRoute(artists[index].id)),
              ),
            );
          },
        );
      },
    );
  }
}

/// Browses the library by folder.
class FoldersPage extends StatefulWidget {
  const FoldersPage({super.key});

  @override
  State<FoldersPage> createState() => _FoldersPageState();
}

class _FoldersPageState extends State<FoldersPage> {
  List<Song>? _source;
  MusicFolder? _root;

  static String _title(L10n l10n, MusicFolder folder, {required bool isRoot}) {
    if (isRoot) return l10n.navFolders;
    return switch (folder.volume) {
      VolumeKind.internal => l10n.folderInternalStorage,
      VolumeKind.external => l10n.folderSdCard(folder.name),
      _ => folder.name,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final services = AppScope.of(context);
    final shell = AppShell.of(context);
    final player = services.player;
    return ListenableBuilder(
      listenable: Listenable.merge([services.library, player, shell.folderPath]),
      builder: (context, _) {
        final songs = services.library.songs;
        if (!identical(songs, _source)) {
          _source = songs;
          _root = FolderTree.build(songs, roots: services.library.source.roots);
        }
        final root = _root!;
        if (root.songCount == 0) return const EmptyLibrary();
        final trail = root.nearestTrail(shell.folderPath.value);
        final folder = trail.last;
        final folderSongs = folder.allSongs();
        final source = MediaSource.folder(folder.key);
        return PopScope(
          canPop: trail.length == 1,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) shell.folderPath.value = trail[trail.length - 2].path;
          },
          child: Column(
            children: [
              if (trail.length > 1) _breadcrumbs(context, l10n, trail, shell),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 12, 8),
                child: Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _title(l10n, folder, isRoot: trail.length == 1),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            l10n.searchSongsCount(folder.songCount),
                            style: context.text.bodySmall?.copyWith(
                              color: context.colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TonalIconButton(
                      icon: AppIcons.msShuffle,
                      label: l10n.shuffle,
                      onPressed: () => player.shuffleSongs(folderSongs, source: source),
                    ),
                    TonalIconButton(
                      icon: AppIcons.msPlayArrowFill1,
                      label: l10n.play,
                      onPressed: () =>
                          player.playSongs(folderSongs, shuffle: false, source: source),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  key: PageStorageKey('folder:${folder.path}'),
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: folder.folders.length + folder.songs.length,
                  itemBuilder: (context, index) {
                    if (index < folder.folders.length) {
                      return _folderRow(context, l10n, folder.folders[index], shell);
                    }
                    final position = index - folder.folders.length;
                    final song = folder.songs[position];
                    return SongRow(
                      song: song,
                      current: player.current?.id == song.id,
                      playing: player.playing,
                      onMenu: () => showSongMenu(context, song),
                      onTap: () => player.playSongs(folderSongs, start: position, source: source),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _folderRow(BuildContext context, L10n l10n, MusicFolder child, AppShellController shell) {
    final songs = l10n.searchSongsCount(child.songCount);
    return LibraryRow(
      leading: IconTile(switch (child.volume) {
        VolumeKind.internal => AppIcons.msSmartphone,
        VolumeKind.external => AppIcons.msSdCard,
        _ => AppIcons.msFolder,
      }),
      title: TextSpan(text: _title(l10n, child, isRoot: false)),
      subtitle: child.folders.isEmpty
          ? songs
          : l10n.songRowSubtitle(songs, l10n.folderCount(child.folders.length)),
      trailing: const RowChevron(),
      onTap: () => shell.folderPath.value = child.path,
    );
  }

  Widget _breadcrumbs(
    BuildContext context,
    L10n l10n,
    List<MusicFolder> trail,
    AppShellController shell,
  ) {
    final c = context.colors;
    return Align(
      alignment: Alignment.centerLeft,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        reverse: true,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        child: Row(
          children: [
            for (final (index, folder) in trail.indexed) ...[
              if (index > 0) AppIcon(AppIcons.msChevronRight, size: 18, color: c.onSurfaceVariant),
              TextButton(
                onPressed: index == trail.length - 1
                    ? null
                    : () => shell.folderPath.value = folder.path,
                style: TextButton.styleFrom(
                  disabledForegroundColor: c.onSurface,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: Row(
                  spacing: 4,
                  children: [
                    if (index == 0) const AppIcon(AppIcons.msHome, size: 18),
                    Text(_title(l10n, folder, isRoot: index == 0)),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
