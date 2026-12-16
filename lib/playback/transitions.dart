import 'dart:math';

/// How one song hands over to the next (Settings > Playback > Song transitions).
enum TransitionMode {
  /// Straight on to the next song, without a gap.
  off('OFF'),

  /// The ending song fades out, then the next one fades in. No overlap.
  fade('FADE'),

  /// The next song starts under the ending one, which fades out while it fades in.
  crossfade('CROSSFADE');

  const TransitionMode(this.id);

  /// The name saved in the settings.
  final String id;

  static TransitionMode fromId(String? id) =>
      values.firstWhere((mode) => mode.id == id, orElse: () => off);
}

const transitionSecondsMin = 1;
const transitionSecondsMax = 12;
const transitionSecondsDefault = 6;

/// Shorter overlaps sound like a glitch rather than a crossfade.
const minCrossfade = Duration(milliseconds: 500);

/// The chosen length, but never more than a third of the song, so short songs are still mostly
/// heard on their own. Zero when the song's length is unknown.
Duration crossfadeLength(Duration setting, Duration? song) => song == null || song <= Duration.zero
    ? Duration.zero
    : (setting < song ~/ 3 ? setting : song ~/ 3);

/// Whether the next song is simply the following track of the same album, including the first
/// track of the next disc. Such tracks often run into each other (live albums, DJ mixes).
/// Tracks are numbered disc * 1000 + track.
bool isNextTrackOfAlbum({
  required int album,
  required int track,
  required int nextAlbum,
  required int nextTrack,
}) {
  if (album == -1 || album != nextAlbum || track <= 0 || nextTrack <= 0) return false;
  return nextTrack == track + 1 || (track >= 1000 && nextTrack == (track ~/ 1000 + 1) * 1000 + 1);
}

/// Equal-power curves: the total loudness stays even through the overlap, where straight lines
/// would dip in the middle. [progress] runs from 0 to 1.
double crossfadeOutVolume(double progress) => cos(progress.clamp(0, 1) * pi / 2);
double crossfadeInVolume(double progress) => sin(progress.clamp(0, 1) * pi / 2);

/// The volume for [TransitionMode.fade]: up over the song's start and down over its last
/// [fadeOut]. 1 when the length is unknown, so nothing is ever silenced by mistake.
double fadeVolume(Duration position, Duration length, Duration fadeOut) {
  final total = length.inMilliseconds;
  if (total <= 0) return 1;
  final at = position.inMilliseconds.clamp(0, total);
  final out = min(fadeOut.inMilliseconds, total ~/ 3);
  // The fade-in is short, so the start of the song isn't lost.
  final fadeIn = min(max(min(1500, fadeOut.inMilliseconds ~/ 2), 300), total ~/ 3);
  return min(1.0, min(at / max(fadeIn, 1), (total - at) / max(out, 1)));
}
