import '../../l10n/l10n.dart';
import '../theme/app_icons.dart';

/// The library tabs. Their order is saved in settings; add new ones at the end.
enum HomeTab {
  playlists(AppIcons.msQueueMusic, AppIcons.msQueueMusicFill1),
  songs(AppIcons.msMusicNote, AppIcons.msMusicNoteFill1),
  albums(AppIcons.msAlbum, AppIcons.msAlbumFill1),
  artists(AppIcons.msPerson, AppIcons.msPersonFill1),
  folders(AppIcons.msFolder, AppIcons.msFolderFill1);

  const HomeTab(this.icon, this.selectedIcon);

  final String icon;
  final String selectedIcon;

  String label(L10n l10n) => switch (this) {
    playlists => l10n.navPlaylists,
    songs => l10n.navSongs,
    albums => l10n.navAlbums,
    artists => l10n.navArtists,
    folders => l10n.navFolders,
  };
}
