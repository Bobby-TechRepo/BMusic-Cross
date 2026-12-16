import 'package:material_ui/material_ui.dart';

import '../../data/models/song.dart';
import '../../data/user_data.dart';
import '../../l10n/l10n.dart';
import '../theme/app_icons.dart';
import '../theme/theme.dart';
import 'design_kit.dart';

/// A square cover with the album's name below.
class AlbumTile extends StatelessWidget {
  const AlbumTile({super.key, required this.album, required this.onTap, this.onDark = false});

  final Album album;
  final VoidCallback onTap;
  final bool onDark;

  /// Height of the text below the cover.
  static double textHeight(BuildContext context) => 18 + MediaQuery.textScalerOf(context).scale(42);

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final c = context.colors;
    final muted = Colors.white.withValues(alpha: 0.68);
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: LayoutBuilder(
          builder: (context, constraints) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ArtworkThumb(
                song: album.songs.first,
                size: constraints.maxWidth,
                radius: 16,
                placeholder: AppIcons.msAlbum,
                background: onDark ? Colors.white.withValues(alpha: 0.10) : null,
                foreground: onDark ? Colors.white.withValues(alpha: 0.6) : null,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
                child: Text(
                  album.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w500,
                    color: onDark ? Colors.white : c.onSurface,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 2, 4, 0),
                child: Text(
                  l10n.songRowSubtitle(
                    displayArtist(l10n, album.artist),
                    l10n.searchSongsCount(album.songCount),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.bodySmall?.copyWith(
                    color: onDark ? muted : c.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A list row with something on the left, two lines of text, and something on the right.
class LibraryRow extends StatelessWidget {
  const LibraryRow({
    super.key,
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
    this.onMenu,
    this.padding = const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    this.margin = const EdgeInsets.symmetric(horizontal: 8),
  });

  final Widget leading;
  final InlineSpan title;
  final String subtitle;
  final VoidCallback onTap;
  final Widget? trailing;
  final VoidCallback? onMenu;
  final EdgeInsets padding;
  final EdgeInsets margin;

  @override
  Widget build(BuildContext context) => Padding(
    padding: margin,
    child: Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onSecondaryTap: onMenu,
        child: Padding(
          padding: padding,
          child: Row(
            children: [
              leading,
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text.rich(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.bodyMedium?.copyWith(
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
        ),
      ),
    ),
  );
}

/// The arrow at the end of rows that open something.
class RowChevron extends StatelessWidget {
  const RowChevron({super.key});

  @override
  Widget build(BuildContext context) =>
      AppIcon(AppIcons.msChevronRight, color: context.colors.onSurfaceVariant);
}

class ArtistRow extends StatelessWidget {
  const ArtistRow({super.key, required this.artist, required this.onTap});

  final Artist artist;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    return LibraryRow(
      leading: ArtistAvatar(artist, size: 56),
      title: TextSpan(text: displayArtist(l10n, artist.name)),
      subtitle: l10n.songRowSubtitle(
        l10n.searchAlbumsCount(artist.albumCount),
        l10n.searchSongsCount(artist.songCount),
      ),
      padding: const EdgeInsets.all(8),
      trailing: const RowChevron(),
      onTap: onTap,
    );
  }
}

class ArtistTile extends StatelessWidget {
  const ArtistTile({super.key, required this.artist, required this.onTap});

  final Artist artist;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            spacing: 4,
            children: [
              ArtistAvatar(artist, size: 144),
              const SizedBox(height: 2),
              Text(
                displayArtist(l10n, artist.name),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.titleSmall,
              ),
              Text(
                l10n.searchSongsCount(artist.songCount),
                maxLines: 1,
                style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PlaylistRow extends StatelessWidget {
  const PlaylistRow({super.key, required this.playlist, required this.onTap, required this.onMenu});

  final Playlist playlist;
  final VoidCallback onTap;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    return LibraryRow(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.symmetric(vertical: 6),
      leading: const IconTile(AppIcons.msQueueMusic, size: 56),
      title: TextSpan(text: playlist.name),
      subtitle: l10n.songRowSubtitle(
        l10n.searchSongsCount(playlist.count),
        totalDurationText(l10n, playlist.durationMs),
      ),
      trailing: AppIconButton(
        icon: AppIcons.msMoreVert,
        label: l10n.cdPlaylistOptions,
        color: context.colors.onSurfaceVariant,
        onPressed: onMenu,
      ),
      onTap: onTap,
      onMenu: onMenu,
    );
  }
}
