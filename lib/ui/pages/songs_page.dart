import 'package:material_ui/material_ui.dart';

import '../../app_services.dart';
import '../../data/models/media_source.dart';
import '../../data/models/song.dart';
import '../../data/models/song_sort.dart';
import '../../l10n/l10n.dart';
import '../../platform/desktop.dart';
import '../../utils/text.dart';
import '../components/design_kit.dart';
import '../components/sheets.dart';
import '../components/song_row.dart';
import '../theme/app_icons.dart';
import '../theme/theme.dart';

/// The Songs tab: every song, sorted.
class SongsPage extends StatefulWidget {
  const SongsPage({super.key});

  @override
  State<SongsPage> createState() => _SongsPageState();
}

class _SongsPageState extends State<SongsPage> {
  List<Song>? _source;
  SongSort? _sort;
  List<Song> _sorted = const [];

  static String _label(L10n l10n, SongSort sort) => switch (sort) {
    SongSort.title => l10n.sortTitle,
    SongSort.artist => l10n.sortArtist,
    SongSort.album => l10n.sortAlbum,
    SongSort.dateAdded => l10n.sortDateAdded,
    SongSort.duration => l10n.sortDuration,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final services = AppScope.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([services.library, services.settings, services.player]),
      builder: (context, _) {
        final songs = services.library.songs;
        final sort = SongSort.fromName(services.settings.songSort);
        if (songs.isEmpty) return const EmptyLibrary();
        if (!identical(songs, _source) || sort != _sort) {
          _source = songs;
          _sort = sort;
          _sorted = sortedForDisplay(songs, sort);
        }
        final sorted = _sorted;
        final player = services.player;
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 12, 4),
              child: Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: Text(
                      l10n.songCount(songs.length),
                      style: context.text.titleSmall?.copyWith(
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  MenuAnchor(
                    builder: (context, menu, _) => ActionChip(
                      avatar: AppIcon(AppIcons.msSort, size: 18, color: context.colors.primary),
                      label: Text(_label(l10n, sort)),
                      tooltip: l10n.sortBy(_label(l10n, sort)),
                      shape: const StadiumBorder(),
                      onPressed: () => menu.isOpen ? menu.close() : menu.open(),
                    ),
                    menuChildren: [
                      for (final option in SongSort.values)
                        MenuItemButton(
                          onPressed: () => services.settings.songSort = option.storedName,
                          trailingIcon: option == sort
                              ? AppIcon(AppIcons.msCheck, color: context.colors.primary)
                              : null,
                          child: Text(_label(l10n, option)),
                        ),
                    ],
                  ),
                  TonalIconButton(
                    icon: AppIcons.msShuffle,
                    label: l10n.shuffle,
                    onPressed: () => player.shuffleSongs(sorted, source: MediaSource.songs),
                  ),
                ],
              ),
            ),
            Expanded(
              child: AlphabeticSongList(
                storageKey: 'songs',
                songs: sorted,
                letterOf: sort.alphabetical ? (song) => sectionLetter(sort.indexText(song)) : null,
                itemBuilder: (context, index) {
                  final song = sorted[index];
                  return SongRow(
                    song: song,
                    current: player.current?.id == song.id,
                    playing: player.playing,
                    onMenu: () => showSongMenu(context, song),
                    onTap: () => player.playSongs(sorted, start: index, source: MediaSource.songs),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

/// A long list of songs. On touch screens, dragging along the right edge jumps between
/// letters; on desktop the scroll bar does that job.
class AlphabeticSongList extends StatefulWidget {
  const AlphabeticSongList({
    super.key,
    required this.storageKey,
    required this.songs,
    required this.itemBuilder,
    this.letterOf,
  });

  final String storageKey;
  final List<Song> songs;
  final IndexedWidgetBuilder itemBuilder;

  /// The section each song is in; null for orders without letters.
  final String Function(Song)? letterOf;

  @override
  State<AlphabeticSongList> createState() => _AlphabeticSongListState();
}

class _AlphabeticSongListState extends State<AlphabeticSongList> {
  final _scroll = ScrollController();

  /// Letter and index of the first song of each section.
  List<(String, int)> _sections = const [];
  int? _dragged;

  @override
  void initState() {
    super.initState();
    _findSections();
  }

  @override
  void didUpdateWidget(AlphabeticSongList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.songs, widget.songs)) _findSections();
  }

  void _findSections() {
    final letterOf = widget.letterOf;
    final sections = <(String, int)>[];
    final seen = <String>{};
    if (letterOf != null && !isDesktop) {
      for (final (index, song) in widget.songs.indexed) {
        final letter = letterOf(song);
        if (seen.add(letter)) sections.add((letter, index));
      }
    }
    _sections = sections;
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _dragTo(double y, double height, double rowHeight) {
    final index = (y / height * _sections.length).floor().clamp(0, _sections.length - 1);
    if (index == _dragged) return;
    setState(() => _dragged = index);
    final offset = _sections[index].$2 * rowHeight;
    _scroll.jumpTo(offset.clamp(0, _scroll.position.maxScrollExtent));
  }

  @override
  Widget build(BuildContext context) {
    final rowHeight = SongRow.height(context);
    return LayoutBuilder(
      builder: (context, constraints) => Stack(
        children: [
          ListView.builder(
            key: PageStorageKey(widget.storageKey),
            controller: _scroll,
            padding: const EdgeInsets.only(bottom: 24),
            itemExtent: rowHeight,
            itemCount: widget.songs.length,
            itemBuilder: widget.itemBuilder,
          ),
          if (_sections.length > 1)
            Positioned(
              top: 0,
              bottom: 0,
              right: 0,
              width: 20,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onVerticalDragStart: (d) =>
                    _dragTo(d.localPosition.dy, constraints.maxHeight, rowHeight),
                onVerticalDragUpdate: (d) =>
                    _dragTo(d.localPosition.dy, constraints.maxHeight, rowHeight),
                onVerticalDragEnd: (_) => setState(() => _dragged = null),
                onVerticalDragCancel: () => setState(() => _dragged = null),
              ),
            ),
          if (_dragged case final index?)
            Positioned(
              right: 28,
              top: ((index + 0.5) / _sections.length * constraints.maxHeight - 24).clamp(
                0,
                constraints.maxHeight - 48,
              ),
              child: Container(
                width: 80,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: context.colors.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _sections[index].$1,
                  style: context.text.titleLarge?.copyWith(color: context.colors.onPrimary),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
