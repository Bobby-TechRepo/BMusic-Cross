import 'package:material_ui/material_ui.dart';

import '../../app_services.dart';
import '../../data/models/media_source.dart';
import '../../l10n/l10n.dart';
import '../app_shell.dart';
import '../app_shell_controller.dart';
import '../components/design_kit.dart';
import '../components/detail_kit.dart';
import '../components/library_tiles.dart';
import '../components/sheets.dart';
import '../theme/app_icons.dart';

class AlbumScreen extends StatelessWidget {
  const AlbumScreen({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final services = AppScope.of(context);
    final player = services.player;
    final source = MediaSource.album(id);
    return ListenableBuilder(
      listenable: Listenable.merge([services.library, player]),
      builder: (context, _) {
        final album = services.library.albumById(id);
        if (album == null) return const _Gone();
        final songs = album.songs;
        final playingHere = player.isPlayingFrom(source);
        return DetailPage(
          title: album.name,
          fallback: 'assets/images/album_bg.png',
          backdropSong: songs.first,
          slivers: [
            SliverToBoxAdapter(
              child: DetailHeader(
                artwork: DetailArtwork(song: songs.first, placeholder: AppIcons.msAlbum),
                title: album.name,
                subtitle: displayArtist(l10n, album.artist),
                songs: songs,
                playing: playingHere && player.playing,
                onPlay: () => playingHere
                    ? player.togglePlayPause()
                    : player.playSongs(songs, shuffle: false, source: source),
                onShuffle: () => player.shuffleSongs(songs, source: source),
              ),
            ),
            SliverList.builder(
              itemCount: songs.length,
              itemBuilder: (context, index) => DetailRow(
                child: darkSongRow(
                  context,
                  song: songs[index],
                  trackNumber: index + 1,
                  current: playingHere && player.current?.id == songs[index].id,
                  playing: player.playing,
                  onMenu: () => showSongMenu(context, songs[index]),
                  onTap: () => player.playSongs(songs, start: index, source: source),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class ArtistScreen extends StatelessWidget {
  const ArtistScreen({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final services = AppScope.of(context);
    final shell = AppShell.of(context);
    final player = services.player;
    final source = MediaSource.artist(id);
    return ListenableBuilder(
      listenable: Listenable.merge([services.library, player]),
      builder: (context, _) {
        final artist = services.library.artistById(id);
        if (artist == null) return const _Gone();
        final songs = artist.songs;
        final playingHere = player.isPlayingFrom(source);
        return DetailPage(
          title: displayArtist(l10n, artist.name),
          fallback: 'assets/images/artist_bg.png',
          backdropSong: songs.first,
          slivers: [
            SliverToBoxAdapter(
              child: DetailHeader(
                artwork: DetailArtwork(
                  song: songs.first,
                  placeholder: AppIcons.msPerson,
                  round: true,
                ),
                title: displayArtist(l10n, artist.name),
                songs: songs,
                playing: playingHere && player.playing,
                onPlay: () => playingHere
                    ? player.togglePlayPause()
                    : player.playSongs(songs, shuffle: false, source: source),
                onShuffle: () => player.shuffleSongs(songs, source: source),
              ),
            ),
            if (artist.albums.isNotEmpty) ...[
              SliverToBoxAdapter(child: DetailSectionTitle(l10n.searchFilterAlbums)),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 148 + AlbumTile.textHeight(context),
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: artist.albums.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 14),
                    itemBuilder: (_, index) => SizedBox(
                      width: 148,
                      child: AlbumTile(
                        album: artist.albums[index],
                        onDark: true,
                        onTap: () => shell.open(AlbumRoute(artist.albums[index].id)),
                      ),
                    ),
                  ),
                ),
              ),
            ],
            SliverToBoxAdapter(child: DetailSectionTitle(l10n.searchFilterSongs)),
            SliverList.builder(
              itemCount: songs.length,
              itemBuilder: (context, index) => DetailRow(
                child: darkSongRow(
                  context,
                  song: songs[index],
                  current: playingHere && player.current?.id == songs[index].id,
                  playing: player.playing,
                  onMenu: () => showSongMenu(context, songs[index]),
                  onTap: () => player.playSongs(songs, start: index, source: source),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// The album or artist left the library while its page was open.
class _Gone extends StatelessWidget {
  const _Gone();

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    return StatusScreen(
      icon: AppIcons.marketeqCaution,
      title: l10n.libraryEmptyTitle,
      body: l10n.errorUnexpected,
      primaryLabel: l10n.back,
      onPrimary: () => Navigator.maybePop(context),
    );
  }
}
