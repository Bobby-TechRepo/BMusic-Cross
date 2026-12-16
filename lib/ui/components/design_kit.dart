import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../app_services.dart';
import '../../data/library/artwork.dart';
import '../../data/models/song.dart';
import '../../l10n/l10n.dart';
import '../../utils/hash.dart';
import '../theme/app_icons.dart';
import '../theme/theme.dart';

/// One of the app's SVG icons, sized and coloured like a normal [Icon].
class AppIcon extends StatelessWidget {
  const AppIcon(this.asset, {super.key, this.size, this.color, this.label});

  final String asset;
  final double? size;
  final Color? color;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final tint = color ?? theme.color ?? context.colors.onSurface;
    return SvgPicture.asset(
      asset,
      width: size ?? theme.size ?? 24,
      height: size ?? theme.size ?? 24,
      colorFilter: ColorFilter.mode(tint, BlendMode.srcIn),
      semanticsLabel: label,
      excludeFromSemantics: label == null,
    );
  }
}

/// The artist's name, or a translated "Unknown artist".
String displayArtist(L10n l10n, String artist) =>
    artist.isEmpty || artist == unknownArtist ? l10n.unknownArtist : artist;

/// "48 min", or "3h 12m" from an hour up.
String totalDurationText(L10n l10n, int ms) {
  final minutes = ms ~/ 60000;
  return minutes < 60
      ? l10n.statsMinutes(minutes)
      : l10n.statsHoursMinutes(minutes ~/ 60, minutes % 60);
}

int totalDurationMs(Iterable<Song> songs) => songs.fold(0, (sum, song) => sum + song.durationMs);

/// A song's cover that fills its parent, or [placeholder] until (or unless) there is one.
class SongArtwork extends StatelessWidget {
  const SongArtwork({super.key, required this.song, required this.size, required this.placeholder});

  final Song? song;

  /// Width on screen, which sets how large the picture is decoded.
  final double size;
  final Widget placeholder;

  @override
  Widget build(BuildContext context) {
    final song = this.song;
    if (song == null) return placeholder;
    final pixels = (size * MediaQuery.devicePixelRatioOf(context)).round();
    return Image(
      // A few fixed sizes, so the same cover is not decoded again for every widget.
      image: ArtworkImage(
        AppScope.of(context).artwork,
        song,
        const [160, 320, 640].firstWhere((step) => step >= pixels, orElse: () => 960),
      ),
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      gaplessPlayback: true,
      excludeFromSemantics: true,
      frameBuilder: (_, child, frame, _) => frame == null ? placeholder : child,
      errorBuilder: (_, _, _) => placeholder,
    );
  }
}

/// A small rounded cover with a tinted music note when there is none.
class ArtworkThumb extends StatelessWidget {
  const ArtworkThumb({
    super.key,
    required this.song,
    this.size = 48,
    this.radius = 10,
    this.placeholder = AppIcons.msMusicNote,
    this.background,
    this.foreground,
  });

  final Song? song;
  final double size;
  final double radius;
  final String placeholder;
  final Color? background;
  final Color? foreground;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: ColoredBox(
        color: background ?? context.colors.secondaryContainer,
        child: SongArtwork(
          song: song,
          size: size,
          placeholder: Center(
            child: AppIcon(
              placeholder,
              size: size * 0.5,
              color: foreground ?? context.colors.onSecondaryContainer,
            ),
          ),
        ),
      ),
    ),
  );
}

/// An icon on a rounded, tinted square.
class IconTile extends StatelessWidget {
  const IconTile(
    this.icon, {
    super.key,
    this.size = 52,
    this.radius = 14,
    this.iconSize = 24,
    this.background,
    this.foreground,
  });

  final String icon;
  final double size;
  final double radius;
  final double iconSize;
  final Color? background;
  final Color? foreground;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: background ?? context.colors.secondaryContainer,
      borderRadius: BorderRadius.circular(radius),
    ),
    child: AppIcon(icon, size: iconSize, color: foreground ?? context.colors.onSecondaryContainer),
  );
}

/// A round avatar with the first letter of [name]; a name always gets the same colour.
class InitialAvatar extends StatelessWidget {
  const InitialAvatar(this.name, {super.key, this.size = 48});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final palette = [
      (c.primaryContainer, c.onPrimaryContainer),
      (c.secondaryContainer, c.onSecondaryContainer),
      (c.tertiaryContainer, c.onTertiaryContainer),
    ];
    final (background, foreground) = palette[stableId(name) % palette.length];
    final clean = name.trim();
    final style = size >= 64 ? context.text.headlineSmall : context.text.titleMedium;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
      child: Text(
        clean.isEmpty ? '?' : clean.characters.first.toUpperCase(),
        style: style?.copyWith(color: foreground, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// The cover of one of the artist's songs in a circle, or their initial.
class ArtistAvatar extends StatelessWidget {
  const ArtistAvatar(this.artist, {super.key, required this.size});

  final Artist artist;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: ClipOval(
      child: SongArtwork(
        song: artist.songs.first,
        size: size,
        placeholder: InitialAvatar(displayArtist(L10n.of(context), artist.name), size: size),
      ),
    ),
  );
}

/// A section title with an optional action on the right ("See all", "Clear").
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action, this.onAction});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 20, 8, 6),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 40),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: context.text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          ),
          if (action != null) TextButton(onPressed: onAction, child: Text(action!)),
        ],
      ),
    ),
  );
}

/// Centred icon, title and message, for "nothing here yet".
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, required this.message});

  final String icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 48),
    child: Column(
      spacing: 12,
      children: [
        IconTile(icon, size: 88, radius: 44, iconSize: 40),
        Text(
          title,
          textAlign: TextAlign.center,
          style: context.text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        Text(
          message,
          textAlign: TextAlign.center,
          style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
        ),
      ],
    ),
  );
}

/// A full-page message with up to two buttons: permission, errors, an empty library.
class StatusScreen extends StatelessWidget {
  const StatusScreen({
    super.key,
    required this.title,
    required this.body,
    this.icon = AppIcons.solarMusicNotesBoldDuotone,
    this.primaryLabel,
    this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
  });

  final String title;
  final String body;
  final String icon;
  final String? primaryLabel;
  final VoidCallback? onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.surface,
    child: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            AppIcon(icon, size: 72, color: context.colors.primary),
            const SizedBox(height: 24),
            Text(title, style: context.text.headlineSmall, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            Text(
              body,
              textAlign: TextAlign.center,
              style: context.text.bodyLarge?.copyWith(color: context.colors.onSurfaceVariant),
            ),
            if (primaryLabel != null) ...[
              const SizedBox(height: 32),
              FilledButton(onPressed: onPrimary, child: Text(primaryLabel!)),
            ],
            if (secondaryLabel != null) ...[
              const SizedBox(height: 8),
              OutlinedButton(onPressed: onSecondary, child: Text(secondaryLabel!)),
            ],
          ],
        ),
      ),
    ),
  );
}

/// "No music found", with advice that fits the platform.
class EmptyLibrary extends StatelessWidget {
  const EmptyLibrary({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final desktop = AppScope.of(context).folders != null;
    return StatusScreen(
      title: l10n.libraryEmptyTitle,
      body: desktop ? l10n.libraryEmptyBodyDesktop : l10n.libraryEmptyBody,
    );
  }
}

/// A compact tonal button with an icon.
class TonalIconButton extends StatelessWidget {
  const TonalIconButton({super.key, required this.icon, required this.label, this.onPressed});

  final String icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => FilledButton.tonalIcon(
    onPressed: onPressed,
    style: FilledButton.styleFrom(padding: const EdgeInsets.only(left: 16, right: 20)),
    icon: AppIcon(icon, size: 18),
    label: Text(label),
  );
}

/// An icon button with a tooltip that doubles as its accessibility label.
class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.color,
    this.iconSize = 24,
  });

  final String icon;
  final String label;
  final VoidCallback? onPressed;
  final Color? color;
  final double iconSize;

  @override
  Widget build(BuildContext context) => IconButton(
    onPressed: onPressed,
    tooltip: label,
    color: color,
    icon: AppIcon(icon, size: iconSize),
  );
}

/// [text] with the part matching [query] in bold accent colour.
TextSpan highlightMatch(String text, String query, Color color) {
  final needle = query.trim();
  final start = needle.isEmpty ? -1 : text.toLowerCase().indexOf(needle.toLowerCase());
  if (start < 0 || start + needle.length > text.length) return TextSpan(text: text);
  return TextSpan(
    children: [
      TextSpan(text: text.substring(0, start)),
      TextSpan(
        text: text.substring(start, start + needle.length),
        style: TextStyle(color: color, fontWeight: FontWeight.bold),
      ),
      TextSpan(text: text.substring(start + needle.length)),
    ],
  );
}

/// Asks for a playlist name; null when cancelled.
Future<String?> askPlaylistName(
  BuildContext context, {
  required String title,
  required String confirm,
  String initial = '',
}) => showDialog<String>(
  context: context,
  builder: (_) => _NameDialog(title: title, confirm: confirm, initial: initial),
);

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.title, required this.confirm, required this.initial});

  final String title;
  final String confirm;
  final String initial;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _name = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    if (name.isNotEmpty) Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _name,
        autofocus: true,
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          labelText: l10n.playlistName,
          border: const OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        ValueListenableBuilder(
          valueListenable: _name,
          builder: (_, value, _) => TextButton(
            onPressed: value.text.trim().isEmpty ? null : _submit,
            child: Text(widget.confirm),
          ),
        ),
      ],
    );
  }
}

/// A yes/no question.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirm,
  String? cancel,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(cancel ?? L10n.of(context).cancel),
          ),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(confirm)),
        ],
      ),
    ) ??
    false;
