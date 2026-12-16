import '../../data/models/media_source.dart';
import '../../l10n/l10n.dart';
import '../theme/app_icons.dart';

/// The built-in playlists.
enum PlaylistOption {
  favourites(MediaSource.favourites, 'favourites.jpg', AppIcons.msFavoriteFill1),
  recentlyAdded(MediaSource.recentlyAdded, 'recently_added.jpg', AppIcons.msNewReleases),
  mostPlayed(MediaSource.mostPlayed, 'most_played.jpg', AppIcons.msBarChart),
  recentlyPlayed(MediaSource.recentlyPlayed, 'recently_played.jpg', AppIcons.msHistory),
  rediscover(MediaSource.rediscover, 'playlist_bg.jpg', AppIcons.msAutoAwesome),
  neverPlayed(MediaSource.neverPlayed, 'album_bg.png', AppIcons.msExplore);

  const PlaylistOption(this.source, this._image, this.icon);

  final String source;
  final String _image;
  final String icon;

  String get image => 'assets/images/$_image';

  String title(L10n l10n) => switch (this) {
    favourites => l10n.playlistFavourites,
    recentlyAdded => l10n.playlistRecentlyAdded,
    mostPlayed => l10n.playlistMostPlayed,
    recentlyPlayed => l10n.playlistRecentlyPlayed,
    rediscover => l10n.playlistRediscover,
    neverPlayed => l10n.playlistNeverPlayed,
  };
}
