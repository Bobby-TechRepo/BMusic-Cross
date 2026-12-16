import 'dart:convert';

import 'package:bmusic/data/models/smart_playlists.dart';
import 'package:bmusic/data/playlists/m3u.dart';
import 'package:bmusic/data/user_data.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  final songs = [
    song(1, title: 'First', artist: 'Ann', path: r'C:\Music\Ann\First.mp3'),
    song(2, title: 'Second', artist: 'Bob', path: r'C:\Music\Bob\01.mp3'),
    song(3, title: 'Third', artist: 'Cé', path: r'C:\Music\Ce\01.mp3'),
  ];
  late TestApp app;
  UserData data() => app.userData;

  setUp(() async => app = await TestApp.start(songs));
  tearDown(() async {
    await app.quit();
    app.deleteFiles();
  });

  Future<List<int>> contents(int id) async => [
    for (final s in await data().playlistSongs(id)) s.id,
  ];

  test('playlists: create, add, reorder, remove, rename, delete, and reopen', () async {
    final id = await data().createPlaylist('Mix', [songs[0]]);
    await data().addToPlaylist(id, [songs[1], songs[2], songs[0]]);
    expect(await contents(id), [1, 2, 3]);
    await data().reorderPlaylist(id, [3, 1, 2]);
    await data().removeFromPlaylist(id, [1]);
    await data().renamePlaylist(id, 'Better mix');
    await app.quit();

    app = await TestApp.start(songs, directory: app.directory);
    expect(data().playlists.single.name, 'Better mix');
    expect(data().playlists.single.count, 2);
    expect(await contents(id), [3, 2]);
    await data().deletePlaylist(id);
    expect(data().playlists, isEmpty);
  });

  test('favourites and play counts', () async {
    await data().toggleFavourite(songs[1]);
    expect(data().isFavourite(2), true);
    await data().toggleFavourite(songs[1]);
    expect(data().isFavourite(2), false);
    await data().recordListen(songs[0], atMs: 1000);
    await data().recordListen(songs[0], atMs: 2000);
    await data().recordListen(songs[2], atMs: 3000);
    expect(data().mostPlayed.first.song, 1);
    expect(data().lastPlayed.first.song, 3);
  });

  test('M3U: export and import give the same playlist', () async {
    final id = await data().createPlaylist('Mix', [songs[2], songs[0]]);
    final text = await app.services.transfer.exportM3u(id);
    expect(text, startsWith('#EXTM3U\n#EXTINF:200,Cé - Third\n'));
    final result = await app.services.transfer.importM3u(utf8.encode(text), 'Mix');
    expect((result!.playlistName, result.added, result.missing), ('Mix (2)', 2, 0));
    expect(await contents(data().playlists.firstWhere((p) => p.name == 'Mix (2)').id), [3, 1]);
  });

  test('M3U: files from other programs', () async {
    const text =
        '\uFEFF#EXTM3U\r\n#EXTINF:12,Radio\r\nhttp://radio.example/stream\r\n'
        '../Bob/01.mp3\r\nfile:///C:/Music/Ann/First.mp3\r\n'
        '#EXTINF:200,Ce - Third\r\nelsewhere.flac\r\nmissing.mp3\r\n';
    final matcher = M3uMatcher(songs);
    final matches = M3u.parse(text).map((e) => matcher.match(e)?.id);
    expect(matches, [2, 1, 3, null]);
  });

  test('M3U: old files that are not UTF-8', () async {
    final bytes = Uint8List.fromList(latin1.encode('#EXTINF:200,Cé - Third\nx.mp3\n'));
    final result = await app.services.transfer.importM3u(bytes, 'Old');
    expect(result!.added, 1);
    expect(await app.services.transfer.importM3u(Uint8List(0), 'Empty'), null);
  });

  test('Rediscover and Never played', () {
    const day = 86400000;
    PlayCount count(int id, int played, int last) =>
        PlayCount(song: id, played: played, lastPlayed: last);
    final counts = [count(1, 5, day), count(2, 9, 99 * day), count(3, 2, day), count(4, 8, day)];
    expect(SmartPlaylists.rediscover(counts, 100 * day), [4, 1]);
    expect(
      SmartPlaylists.neverPlayed([
        song(1),
        song(8, added: 1),
        song(9, added: 2),
      ], counts).map((s) => s.id),
      [9, 8],
    );
  });
}
