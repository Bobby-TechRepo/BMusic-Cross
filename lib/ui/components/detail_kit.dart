import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../../data/models/song.dart';
import '../../l10n/l10n.dart';
import '../theme/app_icons.dart';
import '../theme/theme.dart';
import 'design_kit.dart';
import 'song_row.dart';

/// A blurred picture that fills the page: the song's cover, or [fallback].
class BlurredBackdrop extends StatelessWidget {
  const BlurredBackdrop({
    super.key,
    required this.song,
    required this.fallback,
    required this.overlay,
    this.blur = 28,
  });

  final Song? song;

  /// An image asset.
  final String fallback;

  /// Darkens the picture so that white text stays readable.
  final Widget overlay;
  final double blur;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: Color(0xFF101114)),
          ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: blur, sigmaY: blur, tileMode: TileMode.mirror),
            child: SongArtwork(
              song: song,
              size: 160,
              placeholder: Image(
                image: ResizeImage(AssetImage(fallback), width: 640),
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
              ),
            ),
          ),
          overlay,
        ],
      ),
    ),
  );
}

/// The page shared by albums, artists and playlists: a blurred backdrop, a large header that
/// scrolls away, and a top bar that then shows the title.
class DetailPage extends StatefulWidget {
  const DetailPage({
    super.key,
    required this.title,
    required this.fallback,
    required this.slivers,
    this.backdropSong,
    this.actions = const [],
    this.onBack,
    this.alwaysShowTitle = false,
    this.bottomBar,
  });

  final String title;
  final String fallback;
  final Song? backdropSong;
  final List<Widget> slivers;
  final List<Widget> actions;

  /// Replaces the normal "go back".
  final VoidCallback? onBack;
  final bool alwaysShowTitle;
  final Widget? bottomBar;

  static const barHeight = 64.0;

  static double topInset(BuildContext context) => MediaQuery.paddingOf(context).top + barHeight;

  @override
  State<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<DetailPage> {
  bool _scrolledAway = false;

  bool _onScroll(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return false;
    final away = notification.metrics.pixels > 260;
    if (away != _scrolledAway) setState(() => _scrolledAway = away);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final showTitle = _scrolledAway || widget.alwaysShowTitle;
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: BlurredBackdrop(
              song: widget.backdropSong,
              fallback: widget.fallback,
              overlay: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0, 0.45, 1],
                    colors: [Color(0x4D000000), Color(0x9E000000), Color(0xE0000000)],
                  ),
                ),
              ),
            ),
          ),
          NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: CustomScrollView(
              slivers: [
                ...widget.slivers,
                SliverPadding(
                  padding: EdgeInsets.only(
                    bottom:
                        MediaQuery.paddingOf(context).bottom +
                        (widget.bottomBar == null ? 24 : 120),
                  ),
                ),
              ],
            ),
          ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            color: showTitle ? const Color(0xE6151619) : Colors.transparent,
            height: DetailPage.topInset(context),
            padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top, left: 4, right: 4),
            child: Row(
              children: [
                AppIconButton(
                  icon: AppIcons.msArrowBack,
                  label: L10n.of(context).back,
                  color: Colors.white,
                  onPressed: widget.onBack ?? () => Navigator.maybePop(context),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 200),
                      opacity: showTitle ? 1 : 0,
                      child: Text(
                        widget.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.titleMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
                ...widget.actions,
              ],
            ),
          ),
          if (widget.bottomBar != null)
            Positioned(
              left: 16,
              right: 16,
              bottom: 16 + MediaQuery.paddingOf(context).bottom,
              child: widget.bottomBar!,
            ),
        ],
      ),
    );
  }
}

class DetailBarAction extends StatelessWidget {
  const DetailBarAction({super.key, required this.icon, required this.label, required this.onTap});

  final String icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) =>
      AppIconButton(icon: icon, label: label, color: Colors.white, onPressed: onTap);
}

/// Cover, title, details, and large Play and Shuffle buttons.
class DetailHeader extends StatelessWidget {
  const DetailHeader({
    super.key,
    required this.artwork,
    required this.title,
    required this.songs,
    required this.playing,
    required this.onPlay,
    required this.onShuffle,
    this.subtitle,
  });

  final Widget artwork;
  final String title;
  final String? subtitle;
  final List<Song> songs;

  /// This list is what is playing now, so Play becomes Pause.
  final bool playing;
  final VoidCallback onPlay;
  final VoidCallback onShuffle;

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final enabled = songs.isNotEmpty;
    final label = context.text.labelLarge?.copyWith(fontWeight: FontWeight.w600);
    ButtonStyle style(Color background, Color foreground) => FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(52),
      backgroundColor: background,
      foregroundColor: foreground,
      disabledBackgroundColor: Colors.white24,
      disabledForegroundColor: Colors.white54,
      textStyle: label,
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(24, DetailPage.topInset(context), 24, 12),
      child: Column(
        children: [
          artwork,
          const SizedBox(height: 20),
          Semantics(
            header: true,
            child: Text(
              title,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: context.text.headlineSmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          if (subtitle != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                subtitle!,
                maxLines: 1,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: context.text.titleMedium?.copyWith(
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              l10n.songRowSubtitle(
                l10n.searchSongsCount(songs.length),
                totalDurationText(l10n, totalDurationMs(songs)),
              ),
              textAlign: TextAlign.center,
              style: context.text.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.6)),
            ),
          ),
          const SizedBox(height: 20),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Row(
              spacing: 12,
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: enabled ? onPlay : null,
                    style: style(Colors.white, const Color(0xFF111111)),
                    icon: AppIcon(
                      playing ? AppIcons.msPauseFill1 : AppIcons.msPlayArrowFill1,
                      size: 22,
                      color: enabled ? const Color(0xFF111111) : Colors.white54,
                    ),
                    label: Text(playing ? l10n.detailPause : l10n.play),
                  ),
                ),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: enabled ? onShuffle : null,
                    style: style(Colors.white.withValues(alpha: 0.16), Colors.white),
                    icon: AppIcon(
                      AppIcons.msShuffle,
                      size: 20,
                      color: enabled ? Colors.white : Colors.white54,
                    ),
                    label: Text(l10n.shuffle),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A large cover for [DetailHeader].
class DetailArtwork extends StatelessWidget {
  const DetailArtwork({
    super.key,
    required this.song,
    required this.placeholder,
    this.round = false,
  });

  static const size = 208.0;

  final Song? song;
  final String placeholder;
  final bool round;

  @override
  Widget build(BuildContext context) => _ArtworkFrame(
    radius: round ? size / 2 : 24,
    child: SongArtwork(
      song: song,
      size: size,
      placeholder: Center(
        child: AppIcon(placeholder, size: size * 0.36, color: Colors.white.withValues(alpha: 0.7)),
      ),
    ),
  );
}

/// Up to four covers of a playlist's albums, or the playlist's picture when it is empty.
class PlaylistArtwork extends StatelessWidget {
  const PlaylistArtwork({super.key, required this.songs, required this.image});

  final List<Song> songs;
  final String image;

  @override
  Widget build(BuildContext context) {
    final covers = <Song>[];
    final albums = <int>{};
    for (final song in songs) {
      if (albums.add(song.albumId >= 0 ? song.albumId : -song.id)) covers.add(song);
      if (covers.length == 4) break;
    }
    Widget cover(Song song, double size) => ArtworkThumb(
      song: song,
      size: size,
      radius: 0,
      background: Colors.white.withValues(alpha: 0.08),
      foreground: Colors.white.withValues(alpha: 0.7),
    );
    const size = DetailArtwork.size;
    return _ArtworkFrame(
      radius: 24,
      child: switch (covers.length) {
        4 => Wrap(children: [for (final song in covers) cover(song, size / 2)]),
        > 0 => cover(covers.first, size),
        _ => Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              image,
              fit: BoxFit.cover,
              color: Colors.black38,
              colorBlendMode: BlendMode.darken,
            ),
            const Center(
              child: AppIcon(AppIcons.msQueueMusic, size: size * 0.36, color: Colors.white),
            ),
          ],
        ),
      },
    );
  }
}

class _ArtworkFrame extends StatelessWidget {
  const _ArtworkFrame({required this.radius, required this.child});

  final double radius;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: DetailArtwork.size,
    height: DetailArtwork.size,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: const Color(0xFF2A2B30),
      borderRadius: BorderRadius.circular(radius),
      boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 24, offset: Offset(0, 8))],
    ),
    child: child,
  );
}

class DetailSectionTitle extends StatelessWidget {
  const DetailSectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: context.text.titleMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
      ),
    ),
  );
}

/// Centres a list's rows on very wide pages.
class DetailRow extends StatelessWidget {
  const DetailRow({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 840), child: child),
  );
}

/// A [SongRow] on a dark backdrop.
SongRow darkSongRow(
  BuildContext context, {
  Key? key,
  required Song song,
  required VoidCallback onTap,
  bool current = false,
  bool playing = false,
  int? trackNumber,
  int? playCount,
  bool selectionMode = false,
  bool selected = false,
  int? dragIndex,
  VoidCallback? onMenu,
  VoidCallback? onLongPress,
}) => SongRow(
  key: key,
  song: song,
  colors: SongRowColors.onDark(context),
  current: current,
  playing: playing,
  trackNumber: trackNumber,
  playCount: playCount,
  selectionMode: selectionMode,
  selected: selected,
  dragIndex: dragIndex,
  onMenu: onMenu,
  onLongPress: onLongPress,
  onTap: onTap,
);
