import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app_services.dart';
import '../../l10n/l10n.dart';
import '../../playback/sound_settings.dart';
import '../theme/theme.dart';
import 'rotary_knob.dart';

/// The equalizer with its presets, and the sound effects. Always on a dark background.
class EqualizerView extends StatelessWidget {
  const EqualizerView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final sound = AppScope.of(context).sound;
    return ListenableBuilder(
      listenable: sound,
      builder: (context, _) {
        final support = sound.support;
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 20,
            children: [
              MergeSemantics(
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.equalizer,
                        style: context.text.titleLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Switch(
                      value: sound.enabled && support.bands.isNotEmpty,
                      onChanged: support.bands.isEmpty ? null : (_) => sound.toggle(),
                    ),
                  ],
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOut,
                alignment: Alignment.topCenter,
                child: sound.enabled && support.bands.isNotEmpty
                    ? Column(spacing: 16, children: [_Bands(sound), _Presets(sound)])
                    : const SizedBox(width: double.infinity),
              ),
              _Effects(sound),
            ],
          ),
        );
      },
    );
  }
}

class _Bands extends StatelessWidget {
  const _Bands(this.sound);

  final SoundSettings sound;

  static String _frequency(int hertz) => hertz >= 1000
      ? '${(hertz / 1000).toStringAsFixed(hertz % 1000 == 0 ? 0 : 1)} kHz'
      : '$hertz Hz';

  @override
  Widget build(BuildContext context) {
    final levels = sound.levels;
    return SizedBox(
      height: 270,
      child: Row(
        children: [
          for (final (i, band) in sound.support.bands.indexed)
            Expanded(
              child: Column(
                children: [
                  Text(_decibels(levels[i]), maxLines: 1, style: _small(0.7)),
                  Expanded(
                    child: RotatedBox(
                      quarterTurns: 3,
                      child: SliderTheme(
                        data: SliderThemeData(
                          trackHeight: 6,
                          activeTrackColor: Colors.white,
                          inactiveTrackColor: Colors.white.withValues(alpha: 0.2),
                          thumbColor: Colors.white,
                          overlayColor: Colors.white.withValues(alpha: 0.12),
                          thumbShape: const _FaderThumb(),
                          trackShape: const RoundedRectSliderTrackShape(),
                        ),
                        child: Slider(
                          min: band.min.toDouble(),
                          max: band.max.toDouble(),
                          value: levels[i].toDouble(),
                          semanticFormatterCallback: (value) =>
                              '${_frequency(band.frequency)}, ${_decibels(value.round())}',
                          onChanged: (value) => sound.setLevel(i, value.round(), save: false),
                          onChangeEnd: (value) => sound.setLevel(i, value.round()),
                        ),
                      ),
                    ),
                  ),
                  Text(_frequency(band.frequency), maxLines: 1, style: _small(1)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  static String _decibels(int level) {
    final value = (level / 100).round();
    return '${value > 0 ? '+' : ''}$value dB';
  }

  static TextStyle _small(double alpha) =>
      TextStyle(fontSize: 11, color: Colors.white.withValues(alpha: alpha));
}

/// The grip of a fader on a mixing desk. The slider is turned on its side, so it is drawn
/// taller than wide.
class _FaderThumb extends SliderComponentShape {
  const _FaderThumb();

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => const Size(20, 30);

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
    final shape = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: 20, height: 30),
      const Radius.circular(4),
    );
    final canvas = context.canvas
      ..drawShadow(Path()..addRRect(shape), Colors.black, 3, false)
      ..drawRRect(shape, Paint()..color = Colors.white);
    final grip = Paint()..color = const Color(0x33000000);
    for (var x = -6.0; x <= 6; x += 4) {
      canvas.drawRect(
        Rect.fromCenter(center: center.translate(x, 0), width: 0.8, height: 22),
        grip,
      );
    }
  }
}

class _Presets extends StatelessWidget {
  const _Presets(this.sound);

  final SoundSettings sound;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    spacing: 8,
    runSpacing: 8,
    children: [
      if (sound.hasCustom)
        _chip(context, SoundSettings.customPreset, L10n.of(context).soundPresetCustom),
      for (final (i, preset) in sound.support.presets.indexed) _chip(context, i, preset.name),
    ],
  );

  Widget _chip(BuildContext context, int index, String name) {
    final selected = sound.preset == index;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? Colors.white : Colors.transparent,
        shape: const StadiumBorder(side: BorderSide(color: Colors.white)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => sound.choosePreset(index),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Text(
              name,
              style: context.text.bodyMedium?.copyWith(
                color: selected ? Colors.black : Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Effects extends StatelessWidget {
  const _Effects(this.sound);

  final SoundSettings sound;

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final support = sound.support;
    final knobs = [
      if (support.bassBoost)
        (
          l10n.bassBoost,
          sound.bassBoost,
          (int value, bool save) => sound.setEffects(bassBoost: value, save: save),
        ),
      if (support.virtualizer)
        (
          l10n.virtualizer,
          sound.virtualizer,
          (int value, bool save) => sound.setEffects(virtualizer: value, save: save),
        ),
      if (support.loudness)
        (
          l10n.loudnessBoost,
          sound.loudness,
          (int value, bool save) => sound.setEffects(loudness: value, save: save),
        ),
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 16,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  l10n.soundEffects,
                  style: context.text.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  knobs.isEmpty ? l10n.effectsUnsupported : l10n.effectsKnobHint,
                  style: context.text.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
            if (knobs.isNotEmpty)
              LayoutBuilder(
                builder: (_, constraints) {
                  final size = min(104.0, constraints.maxWidth / knobs.length - 16);
                  return Row(
                    children: [
                      for (final (label, value, change) in knobs)
                        Expanded(
                          child: RotaryKnob(
                            value: value,
                            max: effectMax,
                            label: label,
                            size: size,
                            onChanged: (value) => change(value, false),
                            onDone: (value) => change(value, true),
                          ),
                        ),
                    ],
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
