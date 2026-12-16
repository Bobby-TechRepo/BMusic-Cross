import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../data/models/song.dart';
import '../../l10n/l10n.dart';
import '../../utils/text.dart';
import '../theme/app_icons.dart';
import '../theme/theme.dart';
import 'design_kit.dart';

/// Colours of a [SongRow], for normal pages and for the dark artwork backdrops.
class SongRowColors {
  const SongRowColors({
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.icon,
    required this.selected,
    required this.dragging,
    required this.placeholder,
    required this.placeholderIcon,
  });

  factory SongRowColors.of(BuildContext context) {
    final c = context.colors;
    return SongRowColors(
      title: c.onSurface,
      subtitle: c.onSurfaceVariant,
      accent: c.primary,
      icon: c.onSurfaceVariant,
      selected: c.secondaryContainer,
      dragging: c.surfaceContainerHighest,
      placeholder: c.secondaryContainer,
      placeholderIcon: c.onSecondaryContainer,
    );
  }

  factory SongRowColors.onDark(BuildContext context) => SongRowColors(
    title: Colors.white,
    subtitle: Colors.white.withValues(alpha: 0.68),
    accent: onDarkAccent(context),
    icon: Colors.white.withValues(alpha: 0.75),
    selected: Colors.white.withValues(alpha: 0.14),
    dragging: const Color(0xFF2A2C33),
    placeholder: Colors.white.withValues(alpha: 0.10),
    placeholderIcon: Colors.white.withValues(alpha: 0.6),
  );

  final Color title;
  final Color subtitle;
  final Color accent;
  final Color icon;
  final Color selected;
  final Color dragging;
  final Color placeholder;
  final Color placeholderIcon;
}

/// The accent on the player's dark backdrops: light in both themes.
Color onDarkAccent(BuildContext context) {
  final c = context.colors;
  return c.brightness == Brightness.light ? c.primaryContainer : c.primary;
}

/// One song in any list of the app.
class SongRow extends StatelessWidget {
  const SongRow({
    super.key,
    required this.song,
    required this.onTap,
    this.colors,
    this.current = false,
    this.playing = false,
    this.trackNumber,
    this.playCount,
    this.selectionMode = false,
    this.selected = false,
    this.dragging = false,
    this.dimmed = false,
    this.dragIndex,
    this.onMenu,
    this.onRemove,
    this.onLongPress,
  });

  final Song song;
  final VoidCallback onTap;
  final SongRowColors? colors;

  /// The song in the player; it gets moving bars while [playing].
  final bool current;
  final bool playing;

  /// Shown in place of the cover on album pages.
  final int? trackNumber;
  final int? playCount;
  final bool selectionMode;
  final bool selected;
  final bool dragging;
  final bool dimmed;

  /// Shows a drag handle for a reorderable list.
  final int? dragIndex;
  final VoidCallback? onMenu;
  final VoidCallback? onRemove;
  final VoidCallback? onLongPress;

  static double height(BuildContext context) =>
      max(64, 12 + MediaQuery.textScalerOf(context).scale(46));

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final c = colors ?? SongRowColors.of(context);
    final subtitle = StringBuffer(
      l10n.songRowSubtitle(displayArtist(l10n, song.artist), formatTime(song.durationMs)),
    );
    if (playCount != null) subtitle.write(' · ${l10n.playedTimes(playCount!)}');

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Semantics(
        selected: selectionMode ? selected : null,
        value: current ? l10n.cdNowPlaying : null,
        child: Material(
          color: dragging
              ? c.dragging
              : selectionMode && selected
              ? c.selected
              : Colors.transparent,
          elevation: dragging ? 12 : 0,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            onLongPress: onLongPress,
            onSecondaryTap: onMenu,
            child: Opacity(
              opacity: dimmed && !current ? 0.55 : 1,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: height(context)),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 6, 4, 6),
                  child: Row(
                    children: [
                      _leading(context, c),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 2,
                          children: [
                            Text(
                              song.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.text.bodyLarge?.copyWith(
                                fontWeight: current ? FontWeight.w600 : FontWeight.w500,
                                color: current ? c.accent : c.title,
                              ),
                            ),
                            Text(
                              subtitle.toString(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.text.bodyMedium?.copyWith(color: c.subtitle),
                            ),
                          ],
                        ),
                      ),
                      if (selectionMode)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: AppIcon(
                            selected
                                ? AppIcons.msCheckCircleFill1
                                : AppIcons.msRadioButtonUnchecked,
                            color: selected ? c.accent : c.icon,
                          ),
                        )
                      else if (onMenu != null)
                        AppIconButton(
                          icon: AppIcons.msMoreVert,
                          label: l10n.cdSongOptions,
                          color: c.icon,
                          onPressed: onMenu,
                        ),
                      if (onRemove != null)
                        AppIconButton(
                          icon: AppIcons.msClose,
                          label: l10n.cdRemoveFromQueue,
                          color: c.icon,
                          iconSize: 20,
                          onPressed: onRemove,
                        ),
                      if (dragIndex != null)
                        ReorderableDragStartListener(
                          index: dragIndex!,
                          child: MouseRegion(
                            cursor: SystemMouseCursors.grab,
                            child: SizedBox.square(
                              dimension: 48,
                              child: Center(
                                child: AppIcon(
                                  AppIcons.msDragIndicator,
                                  color: c.icon,
                                  label: l10n.cdReorder,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _leading(BuildContext context, SongRowColors c) {
    if (trackNumber != null) {
      return SizedBox(
        width: 32,
        child: Center(
          child: current
              ? PlayingBars(color: c.accent, animate: playing)
              : Text('$trackNumber', style: context.text.titleSmall?.copyWith(color: c.subtitle)),
        ),
      );
    }
    return Stack(
      children: [
        ArtworkThumb(
          song: song,
          size: 52,
          radius: 12,
          background: c.placeholder,
          foreground: c.placeholderIcon,
        ),
        if (current)
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.black45,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: PlayingBars(color: Colors.white, animate: playing, size: 20),
              ),
            ),
          ),
      ],
    );
  }
}

/// Three bars that dance while music plays.
class PlayingBars extends StatefulWidget {
  const PlayingBars({super.key, required this.color, required this.animate, this.size = 18});

  final Color color;
  final bool animate;
  final double size;

  @override
  State<PlayingBars> createState() => _PlayingBarsState();
}

class _PlayingBarsState extends State<PlayingBars> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1040),
  );

  void _sync() {
    final move = widget.animate && !MediaQuery.disableAnimationsOf(context);
    if (move && !_controller.isAnimating) _controller.repeat();
    if (!move) _controller.stop();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(PlayingBars oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      size: Size.square(widget.size),
      painter: _BarsPainter(_controller, widget.color, widget.animate),
    ),
  );
}

class _BarsPainter extends CustomPainter {
  _BarsPainter(this.progress, this.color, this.moving) : super(repaint: progress);

  final Animation<double> progress;
  final Color color;
  final bool moving;

  static const _still = [0.55, 0.9, 0.4];

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final gap = size.width * 0.14;
    final width = (size.width - gap * 2) / 3;
    for (var i = 0; i < 3; i++) {
      final wave = 0.65 + 0.35 * sin(2 * pi * (progress.value - i * 0.17));
      final height = size.height * (moving ? wave : _still[i]);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(i * (width + gap), size.height - height, width, height),
          Radius.circular(width / 2),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_BarsPainter old) => old.color != color || old.moving != moving;
}
