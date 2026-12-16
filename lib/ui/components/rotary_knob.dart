import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/theme.dart';

/// The knob turns through 270°, from bottom left (0) clockwise to bottom right (full).
const _startAngle = 135 * pi / 180;
const _sweep = 270 * pi / 180;

/// Marks around the dial; also how often a "click" is felt while turning.
const _ticks = 20;

/// A round control like the ones on an amplifier. Turn it with a finger or the mouse, use the
/// scroll wheel or the arrow keys; a double click sets it back to zero.
class RotaryKnob extends StatefulWidget {
  const RotaryKnob({
    super.key,
    required this.value,
    required this.max,
    required this.label,
    required this.onChanged,
    required this.onDone,
    this.size = 104,
  });

  final int value;
  final int max;
  final String label;
  final double size;

  /// Called while turning.
  final ValueChanged<int> onChanged;

  /// Called with the final value when it is let go.
  final ValueChanged<int> onDone;

  @override
  State<RotaryKnob> createState() => _RotaryKnobState();
}

class _RotaryKnobState extends State<RotaryKnob> {
  /// Position while turning, unrounded, so slow turns add up.
  double _turned = 0;
  double _lastAngle = 0;
  bool _focused = false;

  double get _fraction => widget.value / widget.max;

  double _angleOf(Offset point) {
    final center = Offset(widget.size / 2, widget.size / 2);
    return (point - center).direction;
  }

  void _turn(DragUpdateDetails details) {
    final angle = _angleOf(details.localPosition);
    _moveBy(knobRotation(_lastAngle, angle) / _sweep);
    _lastAngle = angle;
  }

  void _moveBy(double change) {
    final before = (_turned * _ticks).floor();
    _turned = (_turned + change).clamp(0, 1);
    final value = (_turned * widget.max).round();
    if (value != widget.value) widget.onChanged(value);
    if ((_turned * _ticks).floor() != before) HapticFeedback.selectionClick();
  }

  static String _percent(double fraction) => '${(fraction * 100).round()}%';

  void _set(int value) {
    final clean = value.clamp(0, widget.max);
    if (clean != widget.value) widget.onDone(clean);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final step = widget.max ~/ _ticks;
    final text = _percent(_fraction);
    String after(int change) => _percent((widget.value + change).clamp(0, widget.max) / widget.max);
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 10,
      children: [
        Semantics(
          slider: true,
          label: widget.label,
          value: text,
          increasedValue: after(step),
          decreasedValue: after(-step),
          onIncrease: () => _set(widget.value + step),
          onDecrease: () => _set(widget.value - step),
          child: FocusableActionDetector(
            mouseCursor: SystemMouseCursors.grab,
            onShowFocusHighlight: (value) => setState(() => _focused = value),
            shortcuts: const {
              SingleActivator(LogicalKeyboardKey.arrowUp): _KnobIntent(1),
              SingleActivator(LogicalKeyboardKey.arrowRight): _KnobIntent(1),
              SingleActivator(LogicalKeyboardKey.arrowDown): _KnobIntent(-1),
              SingleActivator(LogicalKeyboardKey.arrowLeft): _KnobIntent(-1),
            },
            actions: {
              _KnobIntent: CallbackAction<_KnobIntent>(
                onInvoke: (intent) {
                  _set(widget.value + intent.direction * step);
                  return null;
                },
              ),
            },
            child: Listener(
              onPointerSignal: (event) {
                if (event is! PointerScrollEvent) return;
                GestureBinding.instance.pointerSignalResolver.register(
                  event,
                  (_) => _set(widget.value + (event.scrollDelta.dy > 0 ? -step : step)),
                );
              },
              // A plain drag recogniser loses against the scrolling page around the knob.
              child: RawGestureDetector(
                gestures: {
                  _EagerDrag: GestureRecognizerFactoryWithHandlers<_EagerDrag>(
                    _EagerDrag.new,
                    (drag) => drag
                      ..onStart = (details) {
                        _turned = _fraction;
                        _lastAngle = _angleOf(details.localPosition);
                      }
                      ..onUpdate = _turn
                      ..onEnd = ((_) => widget.onDone(widget.value))
                      ..onCancel = (() => widget.onDone(widget.value)),
                  ),
                  DoubleTapGestureRecognizer:
                      GestureRecognizerFactoryWithHandlers<DoubleTapGestureRecognizer>(
                        DoubleTapGestureRecognizer.new,
                        (tap) => tap.onDoubleTap = () => _set(0),
                      ),
                },
                child: CustomPaint(
                  size: Size.square(widget.size),
                  painter: _KnobPainter(_fraction, c.primary, c.tertiary, focused: _focused),
                  child: SizedBox.square(
                    dimension: widget.size,
                    child: Center(
                      child: Text(
                        text,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: widget.size * 0.17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            widget.label,
            maxLines: 1,
            style: context.text.labelLarge?.copyWith(color: Colors.white.withValues(alpha: 0.85)),
          ),
        ),
      ],
    );
  }
}

class _KnobIntent extends Intent {
  const _KnobIntent(this.direction);

  final int direction;
}

class _EagerDrag extends PanGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }

  @override
  String get debugDescription => 'knob';
}

/// How far it was turned between two angles in radians, the short way round. Positive is
/// clockwise.
double knobRotation(double before, double now) {
  var change = now - before;
  if (change > pi) change -= 2 * pi;
  if (change < -pi) change += 2 * pi;
  return change;
}

class _KnobPainter extends CustomPainter {
  _KnobPainter(this.fraction, this.primary, this.tertiary, {required this.focused});

  final double fraction;
  final Color primary;
  final Color tertiary;
  final bool focused;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.shortestSide * 0.07;
    final radius = size.shortestSide / 2 - stroke;
    final center = size.center(Offset.zero);
    final arc = Rect.fromCircle(center: center, radius: radius);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = stroke;
    canvas.drawArc(arc, _startAngle, _sweep, false, line..color = const Color(0x1FFFFFFF));
    if (fraction > 0.001) {
      line
        ..color = Colors.white
        ..shader = SweepGradient(
          colors: [tertiary, primary, primary, tertiary],
          stops: const [0, 0.75, 0.9, 1],
          transform: const GradientRotation(_startAngle),
        ).createShader(arc);
      canvas.drawArc(arc, _startAngle, _sweep * fraction, false, line);
    }

    final outer = radius - stroke * 1.1;
    final inner = outer - stroke * 0.6;
    final mark = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = stroke * 0.18;
    for (var i = 0; i <= _ticks; i++) {
      final direction = Offset.fromDirection(_startAngle + _sweep * i / _ticks);
      final lit = i / _ticks <= fraction;
      mark.color = Colors.white.withValues(alpha: lit ? 0.55 : 0.18);
      canvas.drawLine(center + direction * inner, center + direction * outer, mark);
    }

    // The knob: a soft shadow, then a face like brushed metal.
    final knob = inner - stroke * 0.7;
    canvas.drawCircle(
      center + Offset(0, knob * 0.08),
      knob * 1.15,
      Paint()
        ..shader = const RadialGradient(colors: [Color(0x73000000), Colors.transparent])
            .createShader(Rect.fromCircle(center: center, radius: knob * 1.15)),
    );
    canvas.drawCircle(
      center,
      knob,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF4A4D55), Color(0xFF1E2026)],
        ).createShader(Rect.fromCircle(center: center, radius: knob)),
    );
    canvas
      ..drawCircle(
        center,
        knob,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = focused ? 2 : stroke * 0.15
          ..color = focused ? Colors.white : const Color(0x14FFFFFF),
      )
      ..drawCircle(
        center + Offset.fromDirection(_startAngle + _sweep * fraction, knob * 0.78),
        stroke * 0.32,
        Paint()..color = primary,
      );
  }

  @override
  bool shouldRepaint(_KnobPainter old) =>
      old.fraction != fraction || old.primary != primary || old.focused != focused;
}
