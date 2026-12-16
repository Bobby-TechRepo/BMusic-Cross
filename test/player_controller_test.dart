import 'package:bmusic/data/models/media_source.dart';
import 'package:bmusic/playback/audio_engine.dart';
import 'package:bmusic/playback/play_count_tracker.dart';
import 'package:bmusic/playback/play_queue.dart';
import 'package:bmusic/playback/player_controller.dart';
import 'package:bmusic/playback/sleep_timer.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  final songs = [for (var i = 1; i <= 4; i++) song(i)];
  late TestApp app;
  PlayerController player() => app.player;

  setUp(() async => app = await TestApp.start(songs));
  tearDown(() async {
    await app.quit();
    app.deleteFiles();
  });

  test('plays the chosen song and lines up the next', () {
    player().playSongs(songs, start: 1);
    expect(app.engine.loaded!.id, 2);
    expect(app.engine.next!.id, 3);
    app.engine.finish();
    expect(player().current!.id, 3);
    expect(app.engine.next!.id, 4);
    expect(player().playing, true);
  });

  test('queue edits change what follows without reloading the current song', () {
    player().playSongs(songs);
    app.engine.position = const Duration(seconds: 40);
    player().playNext(songs[3]);
    expect(app.engine.next!.id, 4);
    player().removeFromQueue(1);
    expect(app.engine.next!.id, 2);
    expect(app.engine.position.inSeconds, 40);
  });

  test('stops at the end with repeat off, and Play starts the last song again', () {
    player().setRepeatMode(RepeatMode.off);
    player().playSongs(songs, start: 3);
    expect(app.engine.next, null);
    app.engine.finish();
    expect(player().playing, false);
    player().play();
    expect(app.engine.loaded!.id, 4);
    expect(app.engine.playing, true);
  });

  test('Previous restarts a song that is already under way', () {
    player().playSongs(songs, start: 2);
    player().seek(const Duration(seconds: 30));
    player().previous();
    expect(player().current!.id, 3);
    expect(app.engine.position, Duration.zero);
    player().previous();
    expect(player().current!.id, 2);
  });

  test('skipping while paused stays paused', () {
    player().playSongs(songs);
    player().pause();
    player().next();
    expect(player().current!.id, 2);
    expect(app.engine.playing, false);
  });

  test('skips songs that cannot be played, and gives up when none can', () {
    final failed = <String?>[];
    player().errors.listen(failed.add);
    player().playSongs(songs);
    app.engine.emit(const PlaybackFailed('broken'));
    expect(player().current!.id, 2);
    expect(app.engine.playing, true);
    for (var i = 0; i < 10 && player().playing; i++) {
      app.engine.emit(const PlaybackFailed('broken'));
    }
    expect(player().playing, false);
  });

  test('"End of song" stops there and has the next song ready', () {
    player().playSongs(songs);
    player().sleepTimer.stopAfterCurrentTrack();
    expect(app.engine.next, null);
    app.engine.finish();
    expect(player().playing, false);
    expect(player().current!.id, 2);
    expect(player().sleepTimer.mode, SleepTimerMode.off);
    expect(app.engine.next!.id, 3);
  });

  test('reopens the same queue, song and position, paused', () async {
    player().playSongs(songs, start: 2, source: MediaSource.album(5));
    player().setRepeatMode(RepeatMode.off);
    player().setSpeed(1.5);
    player().seek(const Duration(seconds: 42));
    await app.quit();

    // One song before the current one was deleted in the meantime.
    app = await TestApp.start(songs.sublist(1), directory: app.directory);
    expect(player().current!.id, 3);
    expect(player().queue.length, 3);
    expect(player().position.value.inSeconds, 42);
    expect(player().playing, false);
    expect(app.engine.playing, false);
    expect(app.engine.speed, 1.5);
    expect(player().repeatMode, RepeatMode.off);
    expect(player().queueContext, 'album_5');
  });

  test('shows new tags after a rescan', () async {
    player().playSongs(songs);
    app.source.change([song(1, title: 'Renamed'), ...songs.skip(1)]);
    await pumpEventQueue();
    expect(player().current!.title, 'Renamed');
  });

  test('a song counts as played after half of it or 30 seconds, not by seeking', () {
    final tracker = PlayCountTracker()..start(200000, 0);
    expect(tracker.onProgress(150000), false); // A seek.
    var counted = 0;
    for (var ms = 151000; ms <= 185000; ms += 1000) {
      if (tracker.onProgress(ms)) counted++;
    }
    expect(counted, 1);
    tracker.start(20000, 0);
    expect(tracker.thresholdMs, 10000);
  });

  test('sleep timer counts down, fades and expires', () {
    var now = 0;
    final timer = SleepTimer(clock: () => now)..start(1);
    now = 55000;
    expect(timer.volumeFactor, 0.5);
    timer.extend(1);
    expect(timer.remainingMs, 65000);
    expect(timer.volumeFactor, 1);
    now = 200000;
    expect(timer.isExpired, true);
    timer.cancel();
    expect(timer.remainingMs, null);
    expect(timer.volumeFactor, 1);
  });
}
