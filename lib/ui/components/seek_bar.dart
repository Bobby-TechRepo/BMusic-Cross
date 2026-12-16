import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../playback/player_controller.dart';
import '../../utils/text.dart';
import '../theme/theme.dart';

/// The player's progress: a white line that waves while music plays, with a round handle.
class SeekBar extends StatefulWidget {
  const SeekBar({super.key, required this.player});

  final PlayerController player;

  @override
  State<SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends State<SeekBar> with SingleTickerProviderStateMixin {
  /// One wavelength per second, like Compose's wavy progress indicator.
  late final _wave = AnimationController(vsync: this, duration: const Duration(seconds: 1));

  /// Where the handle is while being dragged, in milliseconds.
  double? _dragged;

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final player = widget.player;
    final moving = player.playing && !MediaQuery.disableAnimationsOf(context);
    if (moving && !_wave.isAnimating) _wave.repeat();
    if (!moving) _wave.stop();
    final total = max(1, player.duration.inMilliseconds).toDouble();

    return ValueListenableBuilder(
      valueListenable: player.position,
      builder: (context, position, _) {
        final value = (_dragged ?? position.inMilliseconds.toDouble()).clamp(0.0, total);
        final style = context.text.bodySmall?.copyWith(
          color: Colors.white,
          fontFeatures: const [FontFeature.tabularFigures()],
        );
        return Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(formatTime(value.round()), style: style),
                Text(formatTime(player.duration.inMilliseconds), style: style),
              ],
            ),
            SizedBox(
              height: 48,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  TweenAnimationBuilder(
                    duration: const Duration(milliseconds: 300),
                    tween: Tween<double>(end: moving && _dragged == null ? 1 : 0),
                    builder: (_, amplitude, _) => RepaintBoundary(
                      child: CustomPaint(painter: _WavePainter(_wave, value / total, amplitude)),
                    ),
                  ),
                  SliderTheme(
                    data: SliderThemeData(
                      trackHeight: 4,
                      activeTrackColor: Colors.transparent,
                      inactiveTrackColor: Colors.transparent,
                      thumbShape: _HandleShape(context.colors.primary),
                      overlayShape: SliderComponentShape.noOverlay,
                    ),
                    child: Slider(
                      max: total,
                      value: value,
                      padding: EdgeInsets.zero,
                      semanticFormatterCallback: (ms) => l10n.seekPosition(
                        formatTime(ms.round()),
                        formatTime(player.duration.inMilliseconds),
                      ),
                      onChanged: player.current == null
                          ? null
                          : (ms) => setState(() => _dragged = ms),
                      onChangeEnd: (ms) {
                        player.seek(Duration(milliseconds: ms.round()));
                        setState(() => _dragged = null);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _WavePainter extends CustomPainter {
  _WavePainter(this.phase, this.progress, this.amplitude) : super(repaint: phase);

  final Animation<double> phase;
  final double progress;
  final double amplitude;

  static const _wavelength = 40.0;
  static const _height = 4.0;

  /// Half the handle: the line starts and ends where the handle's centre can be.
  static const _inset = 10.0;

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.height / 2;
    final end = size.width - _inset;
    final split = _inset + (end - _inset) * progress;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2
      ..color = Colors.white;
    final path = Path();
    for (var x = _inset; x <= split; x += 2) {
      // Flatten the wave near the left end so it starts on the line.
      final ease = min(1.0, (x - _inset) / 12);
      final y = middle + sin((x / _wavelength - phase.value) * 2 * pi) * _height * amplitude * ease;
      x == _inset ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    canvas
      ..drawPath(path, paint)
      ..drawLine(
        Offset(split, middle),
        Offset(end, middle),
        paint..color = Colors.white.withValues(alpha: 0.55),
      );
  }

  @override
  bool shouldRepaint(_WavePainter old) => old.progress != progress || old.amplitude != amplitude;
}

class _HandleShape extends SliderComponentShape {
  const _HandleShape(this.color);

  final Color color;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => const Size.square(20);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final grow = 2 * activationAnimation.value;
    context.canvas
      ..drawCircle(center, 10 + grow, Paint()..color = Colors.white)
      ..drawCircle(center, 8 + grow, Paint()..color = color);
  }
}
