import 'package:flutter/foundation.dart';

import '../data/models/song.dart';
import 'sound_settings.dart';

/// Plays one song at a time and can have the following one ready, so there is no gap.
///
/// The queue itself lives in [PlayQueue]; engines only ever see "this song" and "then this
/// one". That keeps queue edits cheap, and gives every platform the same queue behaviour.
abstract interface class AudioEngine {
  /// Replaces whatever is loaded with [song].
  Future<void> load(Song song, {Duration position = Duration.zero, required bool play});

  /// Sets the song that follows; null stops after the current one. It starts without a gap, or
  /// [crossfade] before the current one ends (only [TransitionEngine] can do that).
  Future<void> setNext(Song? song, {Duration crossfade = Duration.zero});

  Future<void> play();
  Future<void> pause();
  Future<void> seek(Duration position);
  Future<void> stop();

  /// Loudness from 0 to 1, as a share of the full amplitude.
  Future<void> setVolume(double volume);
  Future<void> setSpeed(double speed);

  /// What [setSound] can do; may change once playback starts.
  ValueListenable<SoundSupport> get soundSupport;
  Future<void> setSound(SoundProfile profile);

  Duration get position;

  /// The current song's real length; null until known.
  Duration? get duration;

  Stream<EngineEvent> get events;

  Future<void> dispose();
}

sealed class EngineEvent {
  const EngineEvent();
}

class PlayingChanged extends EngineEvent {
  const PlayingChanged(this.playing);
  final bool playing;
}

class BufferingChanged extends EngineEvent {
  const BufferingChanged(this.buffering);
  final bool buffering;
}

class DurationChanged extends EngineEvent {
  const DurationChanged();
}

/// The current song ended and the one given to [AudioEngine.setNext] started.
class AdvancedToNext extends EngineEvent {
  const AdvancedToNext();
}

/// The current song ended and nothing follows it.
class Completed extends EngineEvent {
  const Completed();
}

/// The current song cannot be played; the engine has stopped.
class PlaybackFailed extends EngineEvent {
  const PlaybackFailed(this.message);
  final String message;
}
