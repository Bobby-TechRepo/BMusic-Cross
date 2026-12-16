import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app_services.dart';
import '../../data/models/media_source.dart';
import '../../data/models/song.dart';
import '../../data/source_songs.dart';
import '../../l10n/l10n.dart';
import '../app_shell.dart';
import '../app_shell_controller.dart';
import '../components/design_kit.dart';
import '../components/detail_kit.dart';
import '../components/sheets.dart';
import '../pages/playlist_option.dart';
import '../playlist_actions.dart';
import '../theme/app_icons.dart';
import '../theme/theme.dart';

/// A built-in playlist, or one of the user's. Long-press (or Edit in the menu) selects songs
/// to play, queue or remove; the user's own playlists can then also be reordered.
class PlaylistScreen extends StatefulWidget {
  const PlaylistScreen({super.key, required this.route});

  final PlaylistRoute route;

  @override
  State<PlaylistScreen> createState() => _PlaylistScreenState();
}

class _PlaylistScreenState extends State<PlaylistScreen> {
  late final AppServices _services = AppScope.of(context);
  PlaylistOption? get _option => widget.route.option;
  int? get _id => widget.route.id;

  List<Song> _songs = const [];
  Map<int, int> _playCounts = const {};
  bool _editing = false;
  final _selected = <int>{};
  int _loads = 0;

  String get _source => _option?.source ?? MediaSource.playlist(_id!);

  @override
  void initState() {
    super.initState();
    _services.library.addListener(_load);
    _services.userData.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    _services.library.removeListener(_load);
    _services.userData.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final library = _services.library;
    final data = _services.userData;
    final load = ++_loads;
    final songs = switch (_option) {
      null => await loadPlaylistSongs(_services, _id!),
      final option => await songsOfSource(option.source, library, data),
    };
    if (!mounted || load != _loads) return;
    setState(() {
      _songs = songs;
      _playCounts = _option == PlaylistOption.mostPlayed || _option == PlaylistOption.rediscover
          ? {for (final count in data.playCounts) count.song: count.played}
          : const {};
    });
  }

  void _startEditing([Song? first]) => setState(() {
    _editing = true;
    _selected.clear();
    if (first != null) _selected.add(first.id);
  });

  void _stopEditing() => setState(() {
    _editing = false;
    _selected.clear();
  });

  void _toggle(Song song) => setState(() {
    if (!_selected.remove(song.id)) _selected.add(song.id);
  });

  void _remove(Iterable<int> ids) {
    final id = _id;
    if (id != null) {
      unawaited(_services.userData.removeFromPlaylist(id, ids));
    } else if (_option == PlaylistOption.favourites) {
      unawaited(_services.userData.removeFavourites(ids));
    }
  }

  void _reorder(int from, int to) {
    final songs = [..._songs];
    songs.insert(to, songs.removeAt(from));
    setState(() => _songs = songs);
    unawaited(_services.userData.reorderPlaylist(_id!, [for (final song in songs) song.id]));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final shell = AppShell.of(context);
    final player = _services.player;
    final playlist = _id == null ? null : _services.userData.playlistById(_id!);
    final title = _option?.title(l10n) ?? playlist?.name ?? '';
    final image = _option?.image ?? PlaylistOption.rediscover.image;
    final canReorder = _editing && _id != null;
    final canAdd = _id != null || _option == PlaylistOption.favourites;

    return PopScope(
      canPop: !_editing,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _stopEditing();
      },
      child: ListenableBuilder(
        listenable: player,
        builder: (context, _) {
          final playingHere = player.isPlayingFrom(_source);
          return DetailPage(
            title: _editing ? l10n.selectedCount(_selected.length) : title,
            alwaysShowTitle: _editing,
            fallback: image,
            onBack: _editing ? _stopEditing : null,
            actions: _editing
                ? [
                    TextButton(
                      onPressed: _stopEditing,
                      style: TextButton.styleFrom(foregroundColor: Colors.white),
                      child: Text(l10n.done),
                    ),
                  ]
                : [
                    if (canAdd)
                      DetailBarAction(
                        icon: AppIcons.msPlaylistAdd,
                        label: l10n.addSongs,
                        onTap: () => shell.open(AddSongsRoute(_id)),
                      ),
                    if (playlist != null)
                      DetailBarAction(
                        icon: AppIcons.msMoreVert,
                        label: l10n.cdPlaylistOptions,
                        onTap: () => openPlaylistMenu(
                          context,
                          playlist,
                          fromList: false,
                          onEdit: _startEditing,
                          onDeleted: () => Navigator.maybePop(context),
                        ),
                      ),
                  ],
            bottomBar: _editing ? _selectionBar(context, l10n) : null,
            slivers: [
              if (canReorder)
                SliverPadding(padding: EdgeInsets.only(top: DetailPage.topInset(context) + 8))
              else
                SliverToBoxAdapter(
                  child: DetailHeader(
                    artwork: PlaylistArtwork(songs: _songs, image: image),
                    title: title,
                    songs: _songs,
                    playing: playingHere && player.playing,
                    onPlay: () => playingHere
                        ? player.togglePlayPause()
                        : player.playSongs(_songs, shuffle: false, source: _source),
                    onShuffle: () => player.shuffleSongs(_songs, source: _source),
                  ),
                ),
              if (_songs.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
                    child: Text(
                      l10n.playlistEmptyHint,
                      textAlign: TextAlign.center,
                      style: context.text.bodyMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.7),
                      ),
                    ),
                  ),
                )
              else if (canReorder)
                SliverReorderableList(
                  itemCount: _songs.length,
                  onReorderItem: _reorder,
                  itemBuilder: (context, index) => DetailRow(
                    key: ValueKey(_songs[index].id),
                    child: darkSongRow(
                      context,
                      song: _songs[index],
                      selectionMode: true,
                      selected: _selected.contains(_songs[index].id),
                      dragIndex: index,
                      onTap: () => _toggle(_songs[index]),
                    ),
                  ),
                )
              else
                SliverList.builder(
                  itemCount: _songs.length,
                  itemBuilder: (context, index) => DetailRow(child: _row(context, index)),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _row(BuildContext context, int index) {
    final song = _songs[index];
    final player = _services.player;
    return darkSongRow(
      context,
      song: song,
      selectionMode: _editing,
      selected: _selected.contains(song.id),
      current: player.current?.id == song.id,
      playing: player.playing,
      playCount: _playCounts[song.id],
      onMenu: _editing
          ? null
          : () => showSongMenu(
              context,
              song,
              onRemove: _id == null ? null : () => _remove([song.id]),
            ),
      onLongPress: _editing ? null : () => _startEditing(song),
      onTap: () =>
          _editing ? _toggle(song) : player.playSongs(_songs, start: index, source: _source),
    );
  }

  Widget _selectionBar(BuildContext context, L10n l10n) {
    final chosen = _songs.where((song) => _selected.contains(song.id)).toList();
    void finish(VoidCallback action) {
      action();
      _stopEditing();
    }

    Widget item(String icon, String label, VoidCallback onTap, {bool enabled = true}) {
      final color = Colors.white.withValues(alpha: enabled ? 1 : 0.38);
      return Flexible(
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [
                AppIcon(icon, color: color),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.labelMedium?.copyWith(color: color),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Material(
      color: const Color(0xF2202227),
      elevation: 12,
      borderRadius: BorderRadius.circular(28),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            item(
              AppIcons.msCheckCircleFill1,
              l10n.selectAll,
              () => setState(() => _selected.addAll(_songs.map((song) => song.id))),
            ),
            item(
              AppIcons.msPlayArrowFill1,
              l10n.play,
              () => finish(() => _services.player.playSongs(chosen, shuffle: false)),
              enabled: chosen.isNotEmpty,
            ),
            item(
              AppIcons.msPlaylistPlay,
              l10n.addToQueue,
              () => finish(() => _services.player.addToQueue(chosen)),
              enabled: chosen.isNotEmpty,
            ),
            if (_id != null || _option == PlaylistOption.favourites)
              item(
                AppIcons.msDelete,
                l10n.remove,
                () => finish(() => _remove([for (final song in chosen) song.id])),
                enabled: chosen.isNotEmpty,
              ),
          ],
        ),
      ),
    );
  }
}
