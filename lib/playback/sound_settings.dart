import 'dart:math';

import 'package:flutter/foundation.dart';

import '../data/json_store.dart';
import 'audio_engine.dart';

/// The strongest an effect can be set to.
const effectMax = 1000;

/// One slider of the equalizer. Levels are in millibels (hundredths of a decibel).
class SoundBand {
  const SoundBand(this.frequency, {this.min = -1500, this.max = 1500});

  final int frequency;
  final int min;
  final int max;
}

class SoundPreset {
  const SoundPreset(this.name, this.levels);

  final String name;
  final List<int> levels;
}

/// What the player can do to the sound. Android reports what the phone supports.
class SoundSupport {
  const SoundSupport({
    this.bands = const [],
    this.presets = const [],
    this.bassBoost = false,
    this.virtualizer = false,
    this.loudness = false,
  });

  final List<SoundBand> bands;
  final List<SoundPreset> presets;
  final bool bassBoost;
  final bool virtualizer;
  final bool loudness;

  static const none = SoundSupport();

  /// The desktop equalizer: Android's usual five bands, with the same presets.
  static const desktop = SoundSupport(
    bands: [SoundBand(60), SoundBand(230), SoundBand(910), SoundBand(3600), SoundBand(14000)],
    presets: [
      SoundPreset('Normal', [300, 0, 0, 0, 300]),
      SoundPreset('Classical', [500, 300, -200, 400, 400]),
      SoundPreset('Dance', [600, 0, 200, 400, 100]),
      SoundPreset('Flat', [0, 0, 0, 0, 0]),
      SoundPreset('Folk', [300, 0, 0, 200, -100]),
      SoundPreset('Heavy Metal', [400, 100, 900, 300, 0]),
      SoundPreset('Hip Hop', [500, 300, 0, 100, 300]),
      SoundPreset('Jazz', [400, 200, -200, 200, 500]),
      SoundPreset('Pop', [-100, 200, 500, 100, -200]),
      SoundPreset('Rock', [500, 300, -100, 300, 500]),
    ],
    bassBoost: true,
    loudness: true,
  );
}

/// What an engine should do to the sound right now.
@immutable
class SoundProfile {
  const SoundProfile({
    this.levels = const [],
    this.bassBoost = 0,
    this.virtualizer = 0,
    this.loudness = 0,
  });

  /// One level per band, in millibels; empty when the equalizer is off.
  final List<int> levels;

  /// 0 (off) to [effectMax].
  final int bassBoost;
  final int virtualizer;
  final int loudness;

  @override
  bool operator ==(Object other) =>
      other is SoundProfile &&
      listEquals(other.levels, levels) &&
      other.bassBoost == bassBoost &&
      other.virtualizer == virtualizer &&
      other.loudness == loudness;

  @override
  int get hashCode => Object.hash(Object.hashAll(levels), bassBoost, virtualizer, loudness);
}

/// The user's equalizer and effects, saved under the same names as the Android app's.
class SoundSettings extends ChangeNotifier {
  SoundSettings(this._store, this._engine) {
    _engine.soundSupport.addListener(_supportChanged);
  }

  static const customPreset = -1;

  final JsonStore _store;
  final AudioEngine _engine;

  bool _enabled = false;
  int _preset = 0;
  List<int> _custom = const [];
  int _bassBoost = 0;
  int _virtualizer = 0;
  int _loudness = 0;

  SoundSupport get support => _engine.soundSupport.value;

  /// The equalizer's switch. The effects work without it.
  bool get enabled => _enabled;

  /// Index of the chosen preset, or [customPreset].
  int get preset => _preset;

  bool get hasCustom => _custom.isNotEmpty;
  int get bassBoost => _bassBoost;
  int get virtualizer => _virtualizer;
  int get loudness => _loudness;

  /// The level each slider shows.
  List<int> get levels {
    final source = _preset >= 0 && _preset < support.presets.length
        ? support.presets[_preset].levels
        : _custom;
    return [
      for (final (i, band) in support.bands.indexed)
        (i < source.length ? source[i] : 0).clamp(band.min, band.max),
    ];
  }

  SoundProfile get profile => SoundProfile(
    levels: _enabled ? levels : const [],
    bassBoost: _bassBoost,
    virtualizer: _virtualizer,
    loudness: _loudness,
  );

  Future<void> load() async {
    final json = await _store.read();
    if (json != null) {
      int level(String key) => ((json[key] as num?)?.toInt() ?? 0).clamp(0, effectMax);
      _enabled = json['isEqualizerEnabled'] as bool? ?? false;
      _preset = (json['selected'] as num?)?.toInt() ?? 0;
      _custom = [for (final v in json['values'] as List? ?? const []) (v as num).toInt()];
      _bassBoost = level('bassBoost');
      _virtualizer = level('virtualizer');
      _loudness = level('loudnessGainMb');
    }
    _engine.setSound(profile);
    notifyListeners();
  }

  void toggle() => _change(() => _enabled = !_enabled);

  void choosePreset(int index) => _change(() => _preset = index);

  /// Moves one slider; the result becomes the custom preset.
  void setLevel(int band, int level, {bool save = true}) => _change(() {
    _custom = [...levels]..[band] = level;
    _preset = customPreset;
  }, save: save);

  /// Sets effects while a knob turns; pass [save] when it is let go.
  void setEffects({int? bassBoost, int? virtualizer, int? loudness, bool save = true}) =>
      _change(() {
        int clean(int value) => max(0, min(effectMax, value));
        _bassBoost = clean(bassBoost ?? _bassBoost);
        _virtualizer = clean(virtualizer ?? _virtualizer);
        _loudness = clean(loudness ?? _loudness);
      }, save: save);

  void _change(VoidCallback update, {bool save = true}) {
    update();
    _engine.setSound(profile);
    notifyListeners();
    if (!save) return;
    _store.write({
      'isEqualizerEnabled': _enabled,
      'selected': _preset,
      'values': _custom,
      'bassBoost': _bassBoost,
      'virtualizer': _virtualizer,
      'loudnessGainMb': _loudness,
    });
  }

  void _supportChanged() {
    _engine.setSound(profile);
    notifyListeners();
  }

  @override
  void dispose() {
    _engine.soundSupport.removeListener(_supportChanged);
    super.dispose();
  }
}
