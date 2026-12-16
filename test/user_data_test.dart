import 'dart:convert';
import 'dart:io';

import 'package:bmusic/data/backup/backup.dart';
import 'package:bmusic/data/listening_stats.dart';
import 'package:bmusic/data/models/media_source.dart';
import 'package:bmusic/data/source_songs.dart';
import 'package:bmusic/platform/android_extras.dart';
import 'package:bmusic/platform/crash_reporter.dart';
import 'package:bmusic/data/models/song.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'helpers.dart';

void main() {
  final songs = [
    song(1, title: 'One', artist: 'Ann', path: '/music/a/1.mp3'),
    song(2, title: 'Two', artist: 'Bob', path: '/music/a/2.mp3'),
    song(3, title: 'Café', artist: 'Cé', path: '/music/b/3.mp3'),
  ];
  late TestApp app;
  setUp(() async => app = await TestApp.start(songs));
  tearDown(() async {
    await app.quit();
    app.deleteFiles();
  });

  group('statistics', () {
    final now = DateTime(2026, 3, 10, 15);

    test('totals, rankings and averages of a period', () async {
      Future<void> listen(Song song, DateTime at) =>
          app.userData.recordListen(song, atMs: at.millisecondsSinceEpoch);
      await listen(songs[0], now.subtract(const Duration(days: 60)));
      await listen(songs[1], now.subtract(const Duration(days: 2)));
      await listen(songs[1], now.subtract(const Duration(days: 1)));
      await listen(songs[2], now);

      final week = await app.userData.stats(StatsPeriod.week, now: now);
      expect((week.plays, week.distinctSongs, week.days), (3, 2, 7));
      expect(week.listenedMs, 600000);
      expect(week.topSongs.map((entry) => (entry.title, entry.plays)), [('Two', 2), ('Café', 1)]);
      expect(week.topArtists.first.artist, 'Bob');
      expect(week.activity.map((bucket) => bucket.plays), [0, 0, 0, 0, 1, 1, 1]);

      final all = await app.userData.stats(StatsPeriod.all, now: now);
      expect((all.plays, all.days), (4, 61));
      expect(all.activity, hasLength(12));
      expect(all.activity.last.plays, 3);
      expect((await app.userData.stats(StatsPeriod.week, now: DateTime(2030))).plays, 0);
    });

    test('every day has a bar of its own, also when the clocks change', () {
      final buckets = activityBuckets(StatsPeriod.month, const [], DateTime(2026, 4, 5));
      expect(buckets.map((b) => '${b.start.month}-${b.start.day}').toSet(), hasLength(30));
      expect(buckets.last.start, DateTime(2026, 4, 5));
      final months = activityBuckets(StatsPeriod.all, const [], DateTime(2026, 3, 31));
      expect(months.first.start, DateTime(2025, 4));
    });
  });

  group('backup', () {
    test('comes back on another device, where every ID is different', () async {
      await app.userData.addFavourites([songs[2]]);
      await app.userData.createPlaylist('Mix', [songs[1], songs[0]]);
      await app.userData.recordListen(songs[0], atMs: 5000);
      await app.services.lyrics.import(songs[0], '[00:01.00]La');
      final backup = await app.services.backup.export();
      expect((backup.favourites, backup.playlists), (1, 1));

      final other = await TestApp.start([
        song(91, title: 'One', artist: 'ANN'),
        song(93, title: 'Cafe', artist: 'Ce'),
        song(1, title: 'Something else', artist: 'X'),
      ]);
      final result = await other.services.backup.restore(backup.text);
      expect(result.favourites, 1);
      expect((result.playlists, result.playlistSongs, result.lyrics), (1, 1, 1));
      expect(result.missingSongs, 1); // "Two".
      expect(other.userData.favourites, [93]);
      final playlist = other.userData.playlists.single;
      expect((await other.userData.playlistSongs(playlist.id)).map((s) => s.id), [91]);
      expect(other.userData.playCounts.single.song, 91);

      // A second time changes nothing.
      final again = await other.services.backup.restore(backup.text);
      expect((again.favourites, again.playlists, again.playlistSongs, again.lyrics), (0, 0, 0, 0));
      expect(await other.userData.listenEvents(), hasLength(1));
      await other.quit();
      other.deleteFiles();
    });

    test('reads a file from the original Android app', () async {
      final result = await app.services.backup.restore(
        jsonEncode({
          'version': 1,
          'createdAt': 1700000000000,
          'favourites': [
            {'id': 55, 'title': 'One', 'artist': 'Ann', 'album': 'Album', 'durationMs': 200000},
          ],
          'playlists': [
            {
              'name': 'Old phone',
              'songs': [
                {'id': 56, 'title': 'Two', 'artist': 'Bob', 'album': 'Album', 'durationMs': 1},
              ],
            },
          ],
          'playCounts': [
            {
              'song': {'id': 55, 'title': 'One', 'artist': 'Ann', 'album': '', 'durationMs': 0},
              'played': 7,
              'lastPlayed': 1700000000000,
            },
          ],
          'listens': <Object>[],
        }),
      );
      expect((result.favourites, result.playlists, result.missingSongs), (1, 1, 0));
      expect(app.userData.mostPlayed.single.played, 7);
    });

    test('other files are refused', () async {
      final backup = app.services.backup;
      for (final text in ['hello', '[]', '{"a": 1}']) {
        expect(backup.restore(text), throwsFormatException, reason: text);
      }
      expect(
        BackupManager.suggestedFileName(DateTime(2026, 11, 2)),
        'BMusic-backup-2026-11-02.json',
      );
    });
  });

  test('the songs behind every kind of source', () async {
    final id = await app.userData.createPlaylist('P', [songs[1]]);
    await app.userData.addFavourites([songs[0]]);
    Future<List<int>> of(String source) async => [
      for (final song in await songsOfSource(source, app.services.library, app.userData)) song.id,
    ];
    expect(await of(MediaSource.songs), [1, 2, 3]);
    expect(await of(MediaSource.favourites), [1]);
    expect(await of(MediaSource.playlist(id)), [2]);
    expect(await of(MediaSource.artist(songs[2].artistId)), [3]);
    expect(await of(MediaSource.neverPlayed), hasLength(3));
    expect(await of('nonsense'), isEmpty);
  });

  test('an opened file plays with its folder, or alone when the library does not know it', () {
    Song opened({int id = 0, String path = ''}) => Song(
      id: id,
      displayName: 'x.mp3',
      title: 'X',
      artist: 'Y',
      album: '',
      durationMs: 1,
      path: path,
      uri: 'content://somewhere/7',
    );
    playOpenedFile(app.services, opened(id: 2));
    expect(app.player.queue.map((entry) => entry.song.id), [1, 2]);
    expect(app.player.current!.id, 2);
    playOpenedFile(app.services, opened(path: '/music/b/3.mp3'));
    expect(app.player.current!.id, 3);
    playOpenedFile(app.services, opened());
    expect(app.player.queue, hasLength(1));
    expect(app.player.current!.isExternal, true);
    expect(app.engine.loaded!.uri, 'content://somewhere/7');
  });

  test('crash reports are kept until deleted, and stay a sensible size', () {
    final reporter = CrashReporter(File(p.join(app.directory.path, 'crash.txt')));
    expect(reporter.lastReport, null);
    final text = CrashReporter.format(
      StateError('bad'),
      StackTrace.fromString('#0 x\n' * 20000),
      DateTime.utc(2026),
    );
    expect(text, contains('bad'));
    expect(text.length, lessThan(CrashReporter.maxLength + 50));
    File(p.join(app.directory.path, 'crash.txt')).writeAsStringSync(text);
    expect(reporter.lastReport, text);
    reporter.clear();
    expect(reporter.lastReport, null);
  });
}
