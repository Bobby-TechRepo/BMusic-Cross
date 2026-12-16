import 'dart:math';

import 'package:material_ui/material_ui.dart' hide RepeatMode;

import '../../app_services.dart';
import '../../data/models/song.dart';
import '../../l10n/l10n.dart';
import '../../playback/play_queue.dart';
import '../../playback/sleep_timer.dart';
import '../../utils/text.dart';
import '../theme/app_icons.dart';
import '../theme/theme.dart';
import 'design_kit.dart';
import 'seek_bar.dart';
import 'sheets.dart';

/// The record, the round toggles, the song's name, and the transport buttons.
class PlayerControls extends StatelessWidget {
  const PlayerControls({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final services = AppScope.of(context);
    final player = services.player;
    return ListenableBuilder(
      listenable: Listenable.merge([player, services.userData]),
      builder: (context, _) {
        final song = player.current;
        final favourite = services.userData.isFavourite(song?.id);
        final timerOn = player.sleepTimer.mode != SleepTimerMode.off;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (_, constraints) {
                    final size = min(320.0, min(constraints.maxWidth, constraints.maxHeight) - 8);
                    if (size < 72) return const SizedBox.shrink();
                    return Center(
                      child: VinylRecord(song: song, spinning: player.playing, size: size),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _TogglePill([
                      _RoundToggle(
                        icon: switch (player.repeatMode) {
                          RepeatMode.off => AppIcons.fluentArrowRepeatAllOff24Regular,
                          RepeatMode.all => AppIcons.fluentArrowRepeatAll24Regular,
                          RepeatMode.one => AppIcons.fluentArrowRepeat124Regular,
                        },
                        label: switch (player.repeatMode) {
                          RepeatMode.off => l10n.cdRepeatOff,
                          RepeatMode.all => l10n.cdRepeatAll,
                          RepeatMode.one => l10n.cdRepeatOne,
                        },
                        onPressed: player.cycleRepeatMode,
                      ),
                      _RoundToggle(
                        icon: player.shuffle
                            ? AppIcons.fluentArrowShuffle24Regular
                            : AppIcons.fluentArrowShuffleOff24Regular,
                        label: player.shuffle ? l10n.cdShuffleOn : l10n.cdShuffleOff,
                        onPressed: player.toggleShuffle,
                      ),
                    ]),
                    _TogglePill([
                      _RoundToggle(
                        icon: AppIcons.icSpeed,
                        text: player.speed == 1 ? null : speedLabel(player.speed),
                        label: l10n.playbackSpeed,
                        onPressed: () => showPlaybackOptions(context),
                      ),
                      _RoundToggle(
                        icon: AppIcons.icSleepTimer,
                        label: timerOn ? l10n.sleepTimerOn : l10n.sleepTimer,
                        filled: timerOn,
                        onPressed: () => showPlaybackOptions(context),
                      ),
                      _RoundToggle(
                        icon: favourite
                            ? AppIcons.fluentHeart24Filled
                            : AppIcons.fluentHeart24Regular,
                        label: favourite ? l10n.removeFromFavourites : l10n.addToFavourites,
                        onPressed: song == null
                            ? null
                            : () => services.userData.toggleFavourite(song),
                      ),
                    ]),
                  ],
                ),
              ),
              Text(
                song?.title ?? l10n.unknown,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: context.text.bodyLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                song == null ? l10n.unknown : '${displayArtist(l10n, song.artist)}: ${song.album}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.bodySmall?.copyWith(color: Colors.white),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    spacing: 16,
                    children: [
                      _TransportButton(
                        AppIcons.fluentPrevious24Filled,
                        l10n.cdPrevious,
                        player.previous,
                      ),
                      _TransportButton(AppIcons.fluentRewind24Filled, l10n.cdRewind, player.rewind),
                      _PlayButton(playing: player.playing, onPressed: player.togglePlayPause),
                      _TransportButton(
                        AppIcons.fluentFastForward24Filled,
                        l10n.cdForward,
                        player.forward,
                      ),
                      _TransportButton(AppIcons.fluentNext24Filled, l10n.cdNext, player.next),
                    ],
                  ),
                ),
              ),
              SeekBar(player: player),
            ],
          ),
        );
      },
    );
  }
}

class _TogglePill extends StatelessWidget {
  const _TogglePill(this.children);

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.surface,
    elevation: 2,
    shape: const StadiumBorder(),
    child: Padding(
      padding: const EdgeInsets.all(4),
      child: Row(spacing: 18, children: children),
    ),
  );
}

class _RoundToggle extends StatelessWidget {
  const _RoundToggle({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.text,
    this.filled = false,
  });

  final String icon;
  final String label;
  final VoidCallback? onPressed;

  /// Shown in place of the icon.
  final String? text;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final foreground = filled ? c.onPrimary : c.primary;
    return IconButton(
      onPressed: onPressed,
      tooltip: label,
      style: IconButton.styleFrom(
        fixedSize: const Size.square(40),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        backgroundColor: filled ? c.primary : c.surfaceContainer,
        disabledBackgroundColor: c.surfaceContainer,
        padding: EdgeInsets.zero,
      ),
      icon: text == null
          ? AppIcon(icon, color: foreground)
          : Text(
              text!,
              style: context.text.labelMedium?.copyWith(
                color: foreground,
                fontWeight: FontWeight.bold,
              ),
            ),
    );
  }
}

class _TransportButton extends StatelessWidget {
  const _TransportButton(this.icon, this.label, this.onPressed);

  final String icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FloatingActionButton.small(
    onPressed: onPressed,
    tooltip: label,
    heroTag: null,
    child: AppIcon(icon, size: 18),
  );
}

class _PlayButton extends StatelessWidget {
  const _PlayButton({required this.playing, required this.onPressed});

  final bool playing;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    return SizedBox.square(
      dimension: 80,
      child: FloatingActionButton(
        onPressed: onPressed,
        tooltip: playing ? l10n.cdPause : l10n.cdPlay,
        heroTag: null,
        shape: const CircleBorder(),
        child: AppIcon(
          playing ? AppIcons.fluentPause24Filled : AppIcons.fluentPlay24Filled,
          size: 40,
        ),
      ),
    );
  }
}

/// The cover as a record that turns while music plays. Its hole shows what is behind it.
class VinylRecord extends StatefulWidget {
  const VinylRecord({super.key, required this.song, required this.spinning, required this.size});

  final Song? song;
  final bool spinning;
  final double size;

  @override
  State<VinylRecord> createState() => _VinylRecordState();
}

class _VinylRecordState extends State<VinylRecord> with SingleTickerProviderStateMixin {
  late final _turn = AnimationController(vsync: this, duration: const Duration(seconds: 30));

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final spin = widget.spinning && !MediaQuery.disableAnimationsOf(context);
    if (spin && !_turn.isAnimating) _turn.repeat();
    if (!spin) _turn.stop();
    final scale = widget.size / 320;
    return RepaintBoundary(
      child: SizedBox.square(
        dimension: widget.size,
        child: ClipPath(
          clipper: _RecordClipper(30 * scale),
          child: ColoredBox(
            color: const Color(0xFF444444),
            child: Stack(
              alignment: Alignment.center,
              children: [
                RotationTransition(
                  turns: _turn,
                  child: RepaintBoundary(
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: ClipOval(
                        child: SongArtwork(
                          song: widget.song,
                          size: widget.size,
                          placeholder: Image.asset(
                            'assets/images/lady.jpg',
                            fit: BoxFit.cover,
                            width: double.infinity,
                            height: double.infinity,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Container(
                  width: 120 * scale,
                  height: 120 * scale,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFF444444), width: 4 * scale),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RecordClipper extends CustomClipper<Path> {
  const _RecordClipper(this.hole);

  final double hole;

  @override
  Path getClip(Size size) => Path()
    ..fillType = PathFillType.evenOdd
    ..addOval(Offset.zero & size)
    ..addOval(Rect.fromCircle(center: size.center(Offset.zero), radius: hole));

  @override
  bool shouldReclip(_RecordClipper old) => old.hole != hole;
}
