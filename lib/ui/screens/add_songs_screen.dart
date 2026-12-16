import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app_services.dart';
import '../../data/models/song.dart';
import '../../data/models/song_sort.dart';
import '../../l10n/l10n.dart';
import '../../utils/text.dart';
import '../components/design_kit.dart';
import '../components/song_row.dart';
import '../pages/songs_page.dart';
import '../theme/app_icons.dart';
import '../theme/theme.dart';

/// Picks songs for a playlist, or for the favourites when [playlist] is null.
class AddSongsScreen extends StatefulWidget {
  const AddSongsScreen({super.key, required this.playlist});

  final int? playlist;

  @override
  State<AddSongsScreen> createState() => _AddSongsScreenState();
}

class _AddSongsScreenState extends State<AddSongsScreen> {
  late final AppServices _services = AppScope.of(context);
  late final List<Song> _all = sortedForDisplay(_services.library.songs, SongSort.title);
  late List<Song> _shown = _all;

  /// In the order they were chosen.
  final _selected = <int, Song>{};

  void _filter(String query) {
    final needle = foldText(query).trim();
    setState(() {
      _shown = needle.isEmpty
          ? _all
          : _all
                .where(
                  (song) =>
                      foldText(song.title).contains(needle) ||
                      foldText(song.artist).contains(needle) ||
                      foldText(song.album).contains(needle),
                )
                .toList();
    });
  }

  void _save() {
    final songs = _selected.values;
    final playlist = widget.playlist;
    unawaited(
      playlist == null
          ? _services.userData.addFavourites(songs)
          : _services.userData.addToPlaylist(playlist, songs),
    );
    Navigator.maybePop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: AppIconButton(
          icon: AppIcons.materialSymbolsArrowBackIosNewRounded,
          label: l10n.back,
          onPressed: () => Navigator.maybePop(context),
        ),
        title: Text(l10n.addSongs),
        actions: [
          AppIconButton(
            icon: AppIcons.fluentSave32Light,
            label: l10n.save,
            onPressed: _selected.isEmpty ? null : _save,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: TextField(
              onChanged: _filter,
              decoration: InputDecoration(
                hintText: l10n.filterSongList,
                prefixIcon: const Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: AppIcon(AppIcons.reiconMusicFilter),
                ),
                border: const OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(28)),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: Text(
              l10n.selectedCount(_selected.length),
              style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: AlphabeticSongList(
              storageKey: 'add_songs',
              songs: _shown,
              letterOf: (song) => sectionLetter(song.title),
              itemBuilder: (_, index) {
                final song = _shown[index];
                return SongRow(
                  song: song,
                  selectionMode: true,
                  selected: _selected.containsKey(song.id),
                  onTap: () => setState(() {
                    if (_selected.remove(song.id) == null) _selected[song.id] = song;
                  }),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
