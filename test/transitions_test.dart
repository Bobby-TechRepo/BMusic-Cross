import 'dart:math';

import 'package:bmusic/data/models/song.dart';
import 'package:bmusic/data/tags/audio_tags.dart';
import 'package:bmusic/data/tags/replay_gain.dart';
import 'package:bmusic/playback/audio_engine.dart';
import 'package:bmusic/playback/media_kit_engine.dart';
import 'package:bmusic/playback/play_queue.dart';
import 'package:bmusic/playback/sound_settings.dart';
import 'package:bmusic/playback/transition_engine.dart';
import 'package:bmusic/playback/transitions.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  test('rules: length, albums and curves', () {
    const six = Duration(seconds: 6);
    expect(crossfadeLength(six, const Duration(minutes: 3)), six);
    expect(crossfadeLength(six, const Duration(seconds: 9)), const Duration(seconds: 3));
    expect(crossfadeLength(six, null), Duration.zero);

    bool follows(int track, int next, {int nextAlbum = 1}) =>
        isNextTrackOfAlbum(album: 1, track: track, nextAlbum: nextAlbum, nextTrack: next);
    expect(follows(3, 4), true);
    expect(follows(3, 5), false);
    expect(follows(1012, 2001), true); // First track of disc 2.
    expect(follows(3, 4, nextAlbum: 2), false);
    expect(follows(0, 1), false);

    for (final progress in [0.0, 0.3, 0.5, 1.0]) {
      final power = pow(crossfadeInVolume(progress), 2) + pow(crossfadeOutVolume(progress), 2);
      expect(power, closeTo(1, 1e-9));
    }
  });

  test('fading starts and ends in silence, and never mutes an unknown length', () {
    const length = Duration(minutes: 3);
    const out = Duration(seconds: 6);
    expect(fadeVolume(Duration.zero, length, out), 0);
    expect(fadeVolume(const Duration(seconds: 60), length, out), 1);
    expect(fadeVolume(const Duration(seconds: 177), length, out), closeTo(0.5, 0.01));
    expect(fadeVolume(length, length, out), 0);
    expect(fadeVolume(Duration.zero, Duration.zero, out), 1);
  });

  group('crossfade', () {
    late List<FakeEngine> decks;
    late TransitionEngine engine;
    late List<EngineEvent> events;

    /// Runs [body] with song 1 playing and song 2 to follow with a six-second crossfade.
    void run(void Function(FakeAsync time, void Function(int seconds) playTo) body) =>
        fakeAsync((time) {
          decks = [];
          engine = TransitionEngine(() {
            final deck = FakeEngine();
            decks.add(deck);
            return deck;
          });
          events = [];
          engine.events.listen(events.add);
          engine.load(song(1), play: true);
          decks.first
            ..duration = const Duration(seconds: 100)
            ..emit(const PlayingChanged(true));
          engine.setNext(song(2), crossfade: const Duration(seconds: 6));
          body(time, (seconds) {
            decks.first.position = Duration(seconds: seconds);
            time.elapse(const Duration(milliseconds: 50));
          });
          engine.dispose();
        });

    test('the next song starts under the end of the current one', () {
      run((time, playTo) {
        expect(decks.single.next, null); // Not handed on: that would play it without overlap.
        playTo(50);
        expect(decks, hasLength(1));
        playTo(91);
        expect(decks[1].loaded!.id, 2);
        expect(decks[1].playing, false);
        playTo(94);
        expect(decks[1].playing, true);
        expect(events.whereType<AdvancedToNext>(), hasLength(1));

        time.elapse(const Duration(seconds: 3));
        expect(decks[0].volume, closeTo(sqrt1_2, 0.02));
        expect(decks[1].volume, closeTo(sqrt1_2, 0.02));
        time.elapse(const Duration(seconds: 4));
        expect(decks[0].playing, false);
        expect(decks[1].volume, 1);
      });
    });

    test('pausing or seeking ends the overlap at once', () {
      for (final action in [() => engine.pause(), () => engine.seek(Duration.zero)]) {
        run((time, playTo) {
          playTo(91);
          playTo(94);
          time.elapse(const Duration(seconds: 1));
          expect(decks[0].playing, true);
          action();
          expect(decks[0].playing, false);
          expect(decks[1].volume, 1);
        });
      }
    });

    test('going back before the end cancels it', () {
      run((time, playTo) {
        playTo(91);
        playTo(20);
        expect(decks[1].playing, false);
        playTo(95);
        playTo(95);
        expect(events.whereType<AdvancedToNext>(), hasLength(1));
      });
    });

    test('a next song that will not open is played the normal way, so its error shows', () {
      run((time, playTo) {
        playTo(91);
        decks[1].emit(const PlaybackFailed('broken'));
        playTo(96);
        expect(events.whereType<AdvancedToNext>(), isEmpty);
        decks[0].emit(const Completed());
        expect(events.whereType<AdvancedToNext>(), hasLength(1));
        expect(events.whereType<Completed>(), isEmpty);
        expect(decks[0].loaded!.id, 2);
      });
    });
  });

  group('in the player', () {
    Song track(int id, int album, int number) => Song(
      id: id,
      displayName: '$id',
      title: '$id',
      artist: 'A',
      album: '$album',
      durationMs: 200000,
      albumId: album,
      track: number,
      path: '/$id',
    );
    final songs = [track(1, 1, 1), track(2, 1, 2), track(3, 2, 1)];
    late TestApp app;

    tearDown(() async {
      await app.quit();
      app.deleteFiles();
    });

    test('crossfade leaves albums and repeated songs alone', () async {
      app = await TestApp.start(songs);
      app.services.settings.transitionMode = TransitionMode.crossfade;
      app.player.playSongs(songs);
      expect(app.engine.crossfade, Duration.zero); // Track 1 to 2 of one album.
      app.services.settings.gaplessAlbums = false;
      expect(app.engine.crossfade, const Duration(seconds: 6));
      app.services.settings.gaplessAlbums = true;
      app.player.next();
      expect(app.engine.crossfade, const Duration(seconds: 6));
      app.player.setRepeatMode(RepeatMode.one);
      expect(app.engine.crossfade, Duration.zero);
    });

    test('ReplayGain sets the volume of each song', () async {
      app = await TestApp.start(
        songs,
        tags: {
          '/1': const AudioTags(text: {'REPLAYGAIN_TRACK_GAIN': '-6.02 dB'}),
        },
      );
      app.services.settings.replayGainMode = ReplayGainMode.track;
      app.player.playSongs(songs);
      await pumpEventQueue();
      expect(app.engine.volume, closeTo(0.5, 0.01));
      app.player.next();
      await pumpEventQueue();
      expect(app.engine.volume, 1);
      app.player.previous();
      expect(app.engine.volume, closeTo(0.5, 0.01)); // Remembered: no moment at full volume.
    });

    test('a song whose file is replaced carries on where it was', () async {
      app = await TestApp.start(songs);
      app.player.playSongs(songs);
      app.player.seek(const Duration(seconds: 30));
      await app.player.whileFileClosed(songs[0], () async => expect(app.engine.playing, false));
      expect(app.engine.playing, true);
      expect(app.engine.loaded!.id, 1);
      expect(app.engine.position, const Duration(seconds: 30));
    });

    test('equalizer choices are applied and remembered', () async {
      app = await TestApp.start(songs);
      final sound = app.services.sound;
      expect(app.engine.sound.levels, isEmpty);
      sound
        ..toggle()
        ..choosePreset(9);
      expect(app.engine.sound.levels, [500, 300, -100, 300, 500]);
      sound
        ..setLevel(0, -700)
        ..setEffects(bassBoost: 5000);
      expect(sound.preset, SoundSettings.customPreset);
      expect(app.engine.sound.levels, [-700, 300, -100, 300, 500]);
      expect(app.engine.sound.bassBoost, effectMax);
      await pumpEventQueue(times: 100);
      await app.quit();

      app = await TestApp.start(songs, directory: app.directory);
      expect(app.engine.sound.levels, [-700, 300, -100, 300, 500]);
    });
  });

  test('ReplayGain values', () {
    final gain = ReplayGain.fromTags({
      'REPLAYGAIN_TRACK_GAIN': '+3,00 dB',
      'REPLAYGAIN_ALBUM_GAIN': '-20 dB',
      'REPLAYGAIN_TRACK_PEAK': '2.0',
    });
    expect(gain.volume(ReplayGainMode.off), 1);
    expect(gain.volume(ReplayGainMode.track), 0.5); // Held down by the peak.
    expect(gain.volume(ReplayGainMode.album), closeTo(0.1, 1e-9));
    expect(ReplayGain.fromTags({'R128_TRACK_GAIN': '-2560'}).trackGain, -5);
    expect(ReplayGain.fromTags({'REPLAYGAIN_TRACK_GAIN': 'x'}).volume(ReplayGainMode.track), 1);
  });

  test('desktop filters', () {
    expect(soundFilter(const SoundProfile()), '');
    expect(
      soundFilter(const SoundProfile(levels: [600, 0, 0, 0, -300])),
      'format=format=floatp,lavfi=[equalizer=f=60:t=o:w=2:g=6.00,equalizer=f=14000:t=o:w=2:g=-3.00]',
    );
    expect(soundGainDb(const SoundProfile(levels: [600, 0, 0, 0, -300])), -3);
    expect(soundGainDb(const SoundProfile(loudness: effectMax)), 6);
  });
}
