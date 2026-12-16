import 'dart:math';

/// Which ReplayGain value levels the volume.
enum ReplayGainMode {
  off('OFF'),

  /// Every song at the same loudness; best for shuffle.
  track('TRACK'),

  /// Whole albums at the same loudness, keeping an album's quiet and loud songs as mastered.
  album('ALBUM');

  const ReplayGainMode(this.id);

  /// The name saved in the settings.
  final String id;

  static ReplayGainMode fromId(String? id) =>
      values.firstWhere((mode) => mode.id == id, orElse: () => off);
}

/// ReplayGain values from a file's tags: gains in dB, peaks as a share of full scale.
class ReplayGain {
  const ReplayGain({this.trackGain, this.trackPeak, this.albumGain, this.albumPeak});

  /// From tags keyed by upper-case name: `REPLAYGAIN_TRACK_GAIN` ("-6.48 dB") and so on, and
  /// Opus's `R128_TRACK_GAIN`, a whole number of 1/256 dB.
  factory ReplayGain.fromTags(Map<String, String> tags) {
    double? value(String key) {
      final number = _number.firstMatch(tags[key] ?? '')?[0];
      return number == null ? null : double.tryParse(number.replaceAll(',', '.'));
    }

    double? peak(String key) {
      final found = value(key);
      return found != null && found > 0 ? found : null;
    }

    double? r128(String key) {
      final steps = int.tryParse(tags[key]?.trim() ?? '');
      return steps == null ? null : steps / 256 + _r128Offset;
    }

    return ReplayGain(
      trackGain: value('REPLAYGAIN_TRACK_GAIN') ?? r128('R128_TRACK_GAIN'),
      trackPeak: peak('REPLAYGAIN_TRACK_PEAK'),
      albumGain: value('REPLAYGAIN_ALBUM_GAIN') ?? r128('R128_ALBUM_GAIN'),
      albumPeak: peak('REPLAYGAIN_ALBUM_PEAK'),
    );
  }

  /// Opus gains aim at -23 LUFS, ReplayGain 2 at -18 LUFS.
  static const _r128Offset = 5.0;
  static final _number = RegExp(r'[-+]?\d+(?:[.,]\d+)?');

  final double? trackGain;
  final double? trackPeak;
  final double? albumGain;
  final double? albumPeak;

  /// The volume, 0 to 1. A missing album value falls back to the track's and the other way
  /// round. Volume only goes down, so quiet masters play at full volume.
  double volume(ReplayGainMode mode) {
    final track = (trackGain, trackPeak);
    final album = (albumGain, albumPeak);
    final (gain, peak) = switch (mode) {
      ReplayGainMode.off => (null, null),
      ReplayGainMode.track => trackGain != null ? track : album,
      ReplayGainMode.album => albumGain != null ? album : track,
    };
    if (gain == null) return 1;
    final factor = pow(10, gain / 20).toDouble();
    return min(factor, peak == null ? 1.0 : 1 / peak).clamp(0.0, 1.0);
  }
}
