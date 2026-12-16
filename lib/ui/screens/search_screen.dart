import 'package:material_ui/material_ui.dart';

import '../../app_services.dart';
import '../../data/models/library_search.dart';
import '../../data/models/song.dart';
import '../../data/user_data.dart';
import '../../l10n/l10n.dart';
import '../../utils/text.dart';
import '../app_shell.dart';
import '../app_shell_controller.dart';
import '../components/design_kit.dart';
import '../components/library_tiles.dart';
import '../components/sheets.dart';
import '../theme/app_icons.dart';
import '../theme/theme.dart';

enum _Filter { all, songs, albums, artists, playlists }

/// Searches songs, albums, artists and playlists as you type.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  static const _preview = 4;

  late final AppServices _services = AppScope.of(context);
  late final AppShellController _shell = AppShell.of(context);
  final _query = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();
  _Filter _filter = _Filter.all;

  @override
  void dispose() {
    _query.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _changed() {
    setState(() {});
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _setFilter(_Filter filter) {
    _filter = filter;
    _changed();
  }

  void _remember() => _services.settings.addRecentSearch(_query.text);

  void _open(AppRoute route) {
    _remember();
    _shell.open(route);
  }

  void _openAlbum(Album album) => _open(AlbumRoute(album.id));
  void _openArtist(Artist artist) => _open(ArtistRoute(artist.id));

  void _play(List<Song> songs, int index) {
    _remember();
    _services.player.playSongs(songs, start: index);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _field(context, l10n),
            Expanded(
              child: ListenableBuilder(
                listenable: Listenable.merge([
                  _services.library,
                  _services.userData,
                  _services.settings,
                  _services.player,
                ]),
                builder: (context, _) => _body(context, l10n),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(BuildContext context, L10n l10n) {
    final c = context.colors;
    // In the wide layout the side rail is always there, so no back arrow is needed.
    final showBack = !_shell.wide;
    return Padding(
      padding: EdgeInsets.fromLTRB(showBack ? 4 : 16, 8, 16, 8),
      child: Row(
        children: [
          if (showBack)
            AppIconButton(
              icon: AppIcons.materialSymbolsArrowBackIosNewRounded,
              label: l10n.back,
              onPressed: () => Navigator.maybePop(context),
            ),
          Expanded(
            child: TextField(
              controller: _query,
              focusNode: _focus,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onChanged: (_) => _changed(),
              onSubmitted: (_) => _remember(),
              onTapOutside: (_) => _focus.unfocus(),
              decoration: InputDecoration(
                hintText: l10n.searchLibraryHint,
                hintMaxLines: 1,
                filled: true,
                fillColor: c.surfaceContainerHigh,
                border: const OutlineInputBorder(
                  borderSide: BorderSide.none,
                  borderRadius: BorderRadius.all(Radius.circular(28)),
                ),
                prefixIcon: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: AppIcon(AppIcons.msSearch, size: 22, color: c.onSurfaceVariant),
                ),
                suffixIcon: _query.text.isEmpty
                    ? null
                    : AppIconButton(
                        icon: AppIcons.msClose,
                        label: l10n.clearSearch,
                        iconSize: 20,
                        onPressed: () {
                          _query.clear();
                          _focus.requestFocus();
                          _changed();
                        },
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _body(BuildContext context, L10n l10n) {
    final query = _query.text;
    if (query.trim().isEmpty) {
      final recent = _services.settings.recentSearches;
      return recent.isEmpty
          ? SingleChildScrollView(
              child: EmptyState(
                icon: AppIcons.msSearch,
                title: l10n.searchEmptyTitle,
                message: l10n.searchEmptyMessage,
              ),
            )
          : _recent(context, l10n, recent);
    }
    final library = _services.library;
    final results = LibrarySearch.search(
      query,
      songs: library.songs,
      albums: library.albums,
      artists: library.artists,
      playlists: _services.userData.playlists,
    );
    if (results.isEmpty) {
      return SingleChildScrollView(
        child: EmptyState(
          icon: AppIcons.msSearch,
          title: l10n.searchNoResults(query.trim()),
          message: l10n.searchNoResultsHint,
        ),
      );
    }
    final counts = {
      _Filter.songs: results.songs.length,
      _Filter.albums: results.albums.length,
      _Filter.artists: results.artists.length,
      _Filter.playlists: results.playlists.length,
    };
    // The chosen group can run out of results while typing; show everything then.
    final filter = (counts[_filter] ?? 1) == 0 ? _Filter.all : _filter;
    return Column(
      children: [
        _filters(l10n, counts, filter),
        Expanded(
          child: ListView(
            controller: _scroll,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.only(bottom: 24),
            children: switch (filter) {
              _Filter.all => _everything(context, l10n, results, query),
              _Filter.songs => _songRows(context, l10n, results.songs, query),
              _Filter.albums => [
                for (final album in results.albums)
                  LibraryRow(
                    leading: ArtworkThumb(song: album.songs.first, size: 56),
                    title: highlightMatch(album.name, query, context.colors.primary),
                    subtitle: displayArtist(l10n, album.artist),
                    onTap: () => _openAlbum(album),
                  ),
              ],
              _Filter.artists => [
                for (final artist in results.artists)
                  LibraryRow(
                    leading: ArtistAvatar(artist, size: 56),
                    title: highlightMatch(
                      displayArtist(l10n, artist.name),
                      query,
                      context.colors.primary,
                    ),
                    subtitle:
                        '${l10n.searchSongsCount(artist.songCount)} · '
                        '${l10n.searchAlbumsCount(artist.albumCount)}',
                    onTap: () => _openArtist(artist),
                  ),
              ],
              _Filter.playlists => _playlistRows(context, l10n, results.playlists, query),
            },
          ),
        ),
      ],
    );
  }

  Widget _recent(BuildContext context, L10n l10n, List<String> recent) {
    final muted = context.colors.onSurfaceVariant;
    return ListView(
      children: [
        SectionHeader(
          l10n.searchRecent,
          action: l10n.searchClearHistory,
          onAction: _services.settings.clearRecentSearches,
        ),
        for (final text in recent)
          InkWell(
            onTap: () {
              _query.text = text;
              _changed();
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 8, 4),
              child: Row(
                children: [
                  AppIcon(AppIcons.msHistory, size: 22, color: muted),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        text,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.bodyLarge,
                      ),
                    ),
                  ),
                  AppIconButton(
                    icon: AppIcons.msClose,
                    label: l10n.cdRemoveRecentSearch(text),
                    color: muted,
                    iconSize: 20,
                    onPressed: () => _services.settings.removeRecentSearch(text),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _filters(L10n l10n, Map<_Filter, int> counts, _Filter selected) {
    String label(_Filter filter) => switch (filter) {
      _Filter.all => l10n.searchFilterAll,
      _Filter.songs => l10n.searchFilterSongs,
      _Filter.albums => l10n.searchFilterAlbums,
      _Filter.artists => l10n.searchFilterArtists,
      _Filter.playlists => l10n.searchFilterPlaylists,
    };
    return Align(
      alignment: Alignment.centerLeft,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Row(
          spacing: 8,
          children: [
            for (final filter in _Filter.values)
              if (counts[filter] != 0)
                FilterChip(
                  selected: filter == selected,
                  shape: const StadiumBorder(),
                  label: Text(
                    filter == _Filter.all
                        ? label(filter)
                        : l10n.searchFilterCount(label(filter), counts[filter]!),
                  ),
                  onSelected: (_) => _setFilter(filter),
                ),
          ],
        ),
      ),
    );
  }

  List<Widget> _everything(BuildContext context, L10n l10n, SearchResults results, String query) {
    Widget header(String title, int count, int shown, _Filter filter) => SectionHeader(
      title,
      action: count > shown ? l10n.searchSeeAll : null,
      onAction: () => _setFilter(filter),
    );
    return [
      if (_topResult(results, query) case final top?) ...[
        SectionHeader(l10n.searchTopResult),
        _TopResultCard(
          item: top,
          query: query,
          onTap: () => switch (top) {
            final Song song => _play(results.songs, results.songs.indexOf(song)),
            final Album album => _openAlbum(album),
            final Artist artist => _openArtist(artist),
            _ => null,
          },
        ),
      ],
      if (results.songs.isNotEmpty) ...[
        header(l10n.searchFilterSongs, results.songs.length, _preview, _Filter.songs),
        ..._songRows(context, l10n, results.songs, query, limit: _preview),
      ],
      if (results.albums.isNotEmpty) ...[
        header(l10n.searchFilterAlbums, results.albums.length, _preview, _Filter.albums),
        SizedBox(
          height: 136 + AlbumTile.textHeight(context),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: results.albums.take(12).length,
            separatorBuilder: (_, _) => const SizedBox(width: 14),
            itemBuilder: (_, index) => SizedBox(
              width: 136,
              child: AlbumTile(
                album: results.albums[index],
                onTap: () => _openAlbum(results.albums[index]),
              ),
            ),
          ),
        ),
      ],
      if (results.artists.isNotEmpty) ...[
        header(l10n.searchFilterArtists, results.artists.length, _preview, _Filter.artists),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 16,
            children: [
              for (final artist in results.artists.take(12))
                SizedBox(
                  width: 96,
                  child: InkWell(
                    onTap: () => _openArtist(artist),
                    borderRadius: BorderRadius.circular(16),
                    child: Column(
                      spacing: 8,
                      children: [
                        ArtistAvatar(artist, size: 88),
                        Text.rich(
                          highlightMatch(
                            displayArtist(l10n, artist.name),
                            query,
                            context.colors.primary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
      if (results.playlists.isNotEmpty) ...[
        header(l10n.searchFilterPlaylists, results.playlists.length, _preview, _Filter.playlists),
        ..._playlistRows(context, l10n, results.playlists.take(_preview), query),
      ],
    ];
  }

  /// An artist or album with exactly this name, else the best song, artist or album.
  static Object? _topResult(SearchResults results, String query) {
    final needle = foldText(query).trim();
    return results.artists.where((a) => foldText(a.name) == needle).firstOrNull ??
        results.albums.where((a) => foldText(a.name) == needle).firstOrNull ??
        results.songs.firstOrNull ??
        results.artists.firstOrNull ??
        results.albums.firstOrNull;
  }

  List<Widget> _songRows(
    BuildContext context,
    L10n l10n,
    List<Song> songs,
    String query, {
    int? limit,
  }) {
    final c = context.colors;
    final currentId = _services.player.current?.id;
    return [
      for (final (index, song) in songs.take(limit ?? songs.length).indexed)
        LibraryRow(
          leading: ArtworkThumb(song: song, size: 52),
          title: highlightMatch(song.title, query, c.primary),
          subtitle: l10n.searchSongDetail(displayArtist(l10n, song.artist), song.album),
          onTap: () => _play(songs, index),
          onMenu: () => showSongMenu(context, song),
          trailing: Row(
            children: [
              if (song.id == currentId)
                AppIcon(AppIcons.msGraphicEq, size: 20, color: c.primary, label: l10n.cdNowPlaying),
              AppIconButton(
                icon: AppIcons.msMoreVert,
                label: l10n.cdSongOptions,
                color: c.onSurfaceVariant,
                onPressed: () => showSongMenu(context, song),
              ),
            ],
          ),
        ),
    ];
  }

  List<Widget> _playlistRows(
    BuildContext context,
    L10n l10n,
    Iterable<Playlist> playlists,
    String query,
  ) => [
    for (final playlist in playlists)
      LibraryRow(
        leading: IconTile(
          AppIcons.msQueueMusic,
          radius: 10,
          background: context.colors.tertiaryContainer,
          foreground: context.colors.onTertiaryContainer,
        ),
        title: highlightMatch(playlist.name, query, context.colors.primary),
        subtitle: l10n.searchSongsCount(playlist.count),
        onTap: () => _open(PlaylistRoute.custom(playlist.id)),
      ),
  ];
}

/// A large card for the best match: a [Song], [Album] or [Artist].
class _TopResultCard extends StatelessWidget {
  const _TopResultCard({required this.item, required this.query, required this.onTap});

  final Object item;
  final String query;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final c = context.colors;
    final (title, kind, picture) = switch (item) {
      final Song song => (
        song.title,
        l10n.searchTypeSong(displayArtist(l10n, song.artist)),
        ArtworkThumb(song: song, size: 84, radius: 16),
      ),
      final Album album => (
        album.name,
        l10n.searchTypeAlbum(displayArtist(l10n, album.artist)),
        ArtworkThumb(song: album.songs.first, size: 84, radius: 16),
      ),
      final Artist artist => (
        displayArtist(l10n, artist.name),
        l10n.searchTypeArtist,
        ArtistAvatar(artist, size: 84) as Widget,
      ),
      _ => throw ArgumentError.value(item),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Material(
        color: c.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              spacing: 16,
              children: [
                picture,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 6,
                    children: [
                      Text.rich(
                        highlightMatch(title, query, c.primary),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.titleLarge?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: ShapeDecoration(
                          color: c.secondaryContainer,
                          shape: const StadiumBorder(),
                        ),
                        child: Text(
                          kind,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.labelMedium?.copyWith(color: c.onSecondaryContainer),
                        ),
                      ),
                    ],
                  ),
                ),
                if (item is Song)
                  IconButton.filled(
                    onPressed: onTap,
                    tooltip: l10n.play,
                    icon: AppIcon(AppIcons.msPlayCircle, color: c.onPrimary),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
